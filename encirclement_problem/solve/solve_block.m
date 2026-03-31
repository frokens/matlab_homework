%% Main Script: Dynamic Police Interception (Final Fixed Version)
clear; clc; warning off;

% === 参数设置 ===
crime_start_node = 32;   % 案发点 ID
filename = 'document//cumcm2011B附件2_全市六区交通网路和平台设置的数据表.xls'; % 请确保路径正确

%% 1. 数据读取
disp('>>> [Step 1] 读取数据...');
scale_mm_to_m = 100; 

try
    % --- 1.1 读取节点 ---
    node_table = readtable(filename, 'Sheet', '全市交通路口节点数据'); 
    nodes.id = node_table{:, 1};       
    nodes.x  = node_table{:, 2};       
    nodes.y  = node_table{:, 3};       
    nodes.region_raw = node_table{:, 4}; 
    num_nodes = length(nodes.id);
    
    nodes.region = string(nodes.region_raw);
    nodes.region = strtrim(nodes.region);
    
    nodeMap = containers.Map(nodes.id, 1:num_nodes);
    unique_regions = unique(nodes.region);
    
    % --- 1.2 读取边并构建图 ---
    edge_table = readtable(filename, 'Sheet', '全市交通路口的路线');
    u_raw = edge_table{:, 1}; v_raw = edge_table{:, 2};
    u_all = [u_raw; v_raw]; v_all = [v_raw; u_raw];
    
    u_idx = zeros(length(u_all), 1); v_idx = zeros(length(v_all), 1);
    weights = zeros(length(u_all), 1); valid_mask = true(length(u_all), 1);
    
    for i = 1:length(u_all)
        if isKey(nodeMap, u_all(i)) && isKey(nodeMap, v_all(i))
            u_idx(i) = nodeMap(u_all(i)); v_idx(i) = nodeMap(v_all(i));
            dist = sqrt((nodes.x(u_idx(i))-nodes.x(v_idx(i)))^2 + ...
                        (nodes.y(u_idx(i))-nodes.y(v_idx(i)))^2);
            weights(i) = dist * scale_mm_to_m;
        else
            valid_mask(i) = false;
        end
    end
    G = digraph(u_idx(valid_mask), v_idx(valid_mask), weights(valid_mask), num_nodes);
    
    % --- 1.3 读取平台 (修正：建立 Axx 编号映射) ---
    plat_table = readtable(filename, 'Sheet', '全市交巡警平台');
    plat_names_raw = plat_table{:, 1}; 
    plat_locs_raw  = plat_table{:, 2};
    
    plat_indices = zeros(length(plat_locs_raw), 1);
    valid_p = true(length(plat_locs_raw), 1);
    PlatNameMap = containers.Map('KeyType','double','ValueType','char');
    
    for i=1:length(plat_locs_raw)
        if isKey(nodeMap, plat_locs_raw(i))
            idx = nodeMap(plat_locs_raw(i));
            plat_indices(i) = idx;
            p_name = char(string(plat_names_raw(i)));
            PlatNameMap(idx) = p_name; 
        else
            valid_p(i) = false; 
        end
    end
    plat_indices = plat_indices(valid_p);
    plat_regions = nodes.region(plat_indices);
    
    % --- 1.4 读取全市出入口 ---
    try
        city_exit_table = readtable(filename, 'Sheet', '全市出入市区的路口'); 
        city_exits_raw = city_exit_table{:, 2}; 
        disp('    成功读取全市出入口数据。');
    catch
        city_exits_raw = [151; 153; 177; 202; 203; 264; 317; 325; 328; 332];
        disp('    警告：未找到出入口Sheet，使用硬编码数据。');
    end
    
    disp('    数据读取完成。');
    
catch ME
    error('读取失败: %s', ME.message);
end

%% 2. 预处理
disp('>>> [Step 2] 预计算区域数据...');
fprintf('--------------------------------------------------\n');
fprintf('%-6s | %-15s | %-20s\n', '区域', '全市出入口', '跨区连接');
fprintf('--------------------------------------------------\n');

RegionData = containers.Map;
v_police = 1000; 

for r_name = unique_regions'
    if r_name == "", continue; end
    r_nodes = find(nodes.region == r_name);
    r_plat_indices = plat_indices(plat_regions == r_name);
    
    exit_nodes = [];
    next_region_map = containers.Map('KeyType','double','ValueType','char'); 
    neighbor_entry_map = containers.Map('KeyType','double','ValueType','double');
    neighbor_info_str = ""; 
    
    for u = r_nodes'
        targets = successors(G, u);
        for v = targets'
            if nodes.region(v) ~= r_name
                exit_nodes = [exit_nodes; u]; %#ok<AGROW>
                next_region_map(u) = char(nodes.region(v));
                neighbor_entry_map(u) = v;
                neighbor_info_str = neighbor_info_str + sprintf("%d->%s ", nodes.id(u), nodes.region(v));
            end
        end
    end
    
    r_city_exits = intersect(nodes.id(r_nodes), city_exits_raw);
    r_city_exits_str = strjoin(string(r_city_exits), ',');
    if isempty(r_city_exits_str), r_city_exits_str = "无"; end
    
    r_city_exits_indices = [];
    for ce = r_city_exits'
        r_city_exits_indices = [r_city_exits_indices; nodeMap(ce)];
    end
    final_exits = unique([exit_nodes; r_city_exits_indices]);
    
    if strlength(neighbor_info_str) > 50
        neighbor_info_str = extractBefore(neighbor_info_str, 47) + "...";
    end
    fprintf('%-6s | %-15s | %s\n', r_name, r_city_exits_str, neighbor_info_str);
    
    RS.nodes = r_nodes;
    RS.plat_indices = r_plat_indices;
    RS.exits = final_exits; 
    RS.city_exits = r_city_exits_indices;
    RS.next_regions = next_region_map;
    RS.neighbor_entries = neighbor_entry_map;
    RegionData(r_name) = RS;
end
fprintf('--------------------------------------------------\n');

%% 3. 动态推演 (集成真实活动范围计算)
disp('>>> [Step 3] 开始动态推演...');

% [关键修正] 必须先定义速度变量，再计算静态基准
SuspectSpeed = 3000; % 罪犯速度 1000m/min

% --- [预计算] 静态基准 ---
d_crim_static = distances(G, nodeMap(crime_start_node), (1:num_nodes))' / SuspectSpeed;

% --- 初始化变量 ---
start_reg = char(nodes.region(nodeMap(crime_start_node)));
Queue = {start_reg};
InvasionInfo = containers.Map;
InvasionInfo(start_reg) = [nodeMap(crime_start_node), 0.0];

GlobalPlan = []; 
GlobalDispatchLog = table([], [], [], [], [], ...
    'VariableNames', {'Region', 'Platform_ID', 'Target_Node', 'Time_Cost', 'Suspect_Time'}); 

FailedCityExits = []; 
processed_regions = containers.Map;
UsedPlatforms = containers.Map('KeyType','double','ValueType','double');

while ~isempty(Queue)
    curr_r = Queue{1}; Queue(1) = [];
    if isKey(processed_regions, curr_r), continue; end
    processed_regions(curr_r) = 1;
    
    RData = RegionData(curr_r);
    inv_data = InvasionInfo(curr_r);
    
    % 过滤警力
    current_plats = RData.plat_indices;
    valid_local_plats = [];
    for p_idx = current_plats'
        if ~isKey(UsedPlatforms, p_idx), valid_local_plats = [valid_local_plats; p_idx]; end
    end
    TempRData = RData;
    TempRData.plat_indices = valid_local_plats;
    
    fprintf('...分析区域: %s\n', curr_r);
    
    % --- 3.1 时间计算 ---
    suspect_time_map = inf(num_nodes, 1);
    for k=1:size(inv_data,1)
        s_node = inv_data(k,1); 
        t_base = inv_data(k,2);
        d = distances(G, s_node, RData.nodes); 
        suspect_time_map(RData.nodes) = min(suspect_time_map(RData.nodes), t_base + d'/SuspectSpeed);
    end
    inv_nodes_local = inv_data(:,1);

    % --- 3.2 调用 ILP 求解器 ---
    [block_nodes, escape_nodes, used_plat_ids, assign_table, ~] = solve_region_milp(TempRData, suspect_time_map, G, nodes, inv_nodes_local, v_police, GlobalPlan);
    
    % --- 3.3 结果处理 ---
    if ~isempty(block_nodes)
        GlobalPlan = [GlobalPlan; nodes.id(block_nodes)];
        for pid = used_plat_ids', UsedPlatforms(pid) = 1; end
        
        Suspect_Time_Col = zeros(height(assign_table), 1);
        for i = 1:height(assign_table)
            t_node_id = assign_table.Target_Node(i);
            idx_global = nodeMap(t_node_id);
            Suspect_Time_Col(i) = suspect_time_map(idx_global);
        end
        
        assign_table.Suspect_Time = Suspect_Time_Col;
        assign_table.Region = repmat(string(curr_r), height(assign_table), 1);
        assign_table = assign_table(:, {'Region', 'Platform_ID', 'Target_Node', 'Time_Cost', 'Suspect_Time'});
        GlobalDispatchLog = [GlobalDispatchLog; assign_table];
    end
    
    if ~isempty(escape_nodes)
        for eid = escape_nodes'
            if ismember(eid, RData.city_exits), FailedCityExits = [FailedCityExits; nodes.id(eid)]; end
            if isKey(RData.next_regions, eid)
                next_reg = RData.next_regions(eid);
                next_node = RData.neighbor_entries(eid);
                cross_time = distances(G, eid, next_node)/SuspectSpeed;
                t_arr = suspect_time_map(eid) + cross_time;
                if ~isKey(InvasionInfo, next_reg)
                    InvasionInfo(next_reg) = [next_node, t_arr];
                    Queue{end+1} = next_reg; %#ok<AGROW>
                else
                    InvasionInfo(next_reg) = [InvasionInfo(next_reg); next_node, t_arr];
                end
                in_queue = false;
                for q=1:length(Queue), if strcmp(Queue{q}, next_reg), in_queue=true; end; end
                if ~in_queue && ~isKey(processed_regions, next_reg), Queue{end+1} = next_reg; end %#ok<AGROW>
            end
        end
    end
end

%% === 4. 最终结果计算与输出 ===
clc;
disp('======================================================');

% --- [修正算法] 计算真实的被压缩活动范围 (BFS Flood Fill) ---
true_controlled_nodes_indices = [];
bfs_queue = [nodeMap(crime_start_node)];
visited_mask = false(num_nodes, 1);
visited_mask(nodeMap(crime_start_node)) = true;

% 将 GlobalPlan (真实ID) 转换为 内部索引 Mask
blocked_mask = false(num_nodes, 1);
for bp_id = GlobalPlan'
    if isKey(nodeMap, bp_id)
        blocked_mask(nodeMap(bp_id)) = true;
    end
end

while ~isempty(bfs_queue)
    u_idx = bfs_queue(1); bfs_queue(1) = [];
    true_controlled_nodes_indices = [true_controlled_nodes_indices; u_idx]; %#ok<AGROW>
    
    neighbors = successors(G, u_idx);
    for v_idx = neighbors'
        if ~visited_mask(v_idx) && ~blocked_mask(v_idx)
            visited_mask(v_idx) = true;
            bfs_queue = [bfs_queue; v_idx];
        end
    end
end

% 统计指标
if isempty(GlobalDispatchLog)
    final_time = 0; final_police = 0;
else
    final_time = max(GlobalDispatchLog.Time_Cost); 
    final_police = height(GlobalDispatchLog);
end

num_controlled = length(true_controlled_nodes_indices);
ratio = (num_controlled / num_nodes) * 100;

% 打印汇总
fprintf('最终指标汇总:\n');
fprintf('  > 围捕总时间: %.2f 分钟\n', final_time);
fprintf('  > 出动警力数: %d 人\n', final_police);
fprintf('  > 嫌疑人活动范围: %d 个路口 (占比 %.2f%%)\n', num_controlled, ratio);

if ~isempty(FailedCityExits)
    fprintf('  > [警告] 围捕失败！嫌疑人从路口 %s 逃出市区。\n', num2str(FailedCityExits'));
else
    fprintf('  > [状态] 围捕成功，嫌疑人已被锁死在市区内。\n');
end

% 生成调度表
if ~isempty(GlobalDispatchLog)
    [~, sort_idx] = sort(GlobalDispatchLog.Time_Cost);
    SortedLog = GlobalDispatchLog(sort_idx, :);
    
    fprintf('\n>>> 警力调度指令表 (按到达时间排序) <<<\n');
    % [修改] 表头增加静态时间和动态时间对比
    fprintf('%-6s | %-8s | %-12s | %-12s | %-12s | %-10s\n', ...
            '平台', '封锁路口', '警到达(min)', '罪动态(min)', '罪静态(min)', '阻断增益');
    fprintf('%s\n', repmat('-', 1, 80));
    
    for k = 1:height(SortedLog)
        row = SortedLog(k, :);
        
        % [修改] 获取平台 Axx 编号
        plat_idx = row.Platform_ID; % 这里的 ID 是内部索引
        if isKey(PlatNameMap, plat_idx)
            p_name = PlatNameMap(plat_idx);
        else
            p_name = sprintf("ID:%d", plat_idx);
        end
        
        node_id = row.Target_Node;
        t_p = row.Time_Cost;
        t_c_dyn = row.Suspect_Time;
        
        % 计算静态时间
        global_idx = nodeMap(node_id);
        t_c_sta = d_crim_static(global_idx);
        
        % 增益
        gain = t_c_dyn - t_c_sta; 
        
        % 输出
        fprintf('%-8s | %-10d | %6.2f       | %6.2f       | %6.2f       | +%.2f\n', ...
                p_name, node_id, t_p, t_c_dyn, t_c_sta, gain);
    end
end

% 打印真实的被压缩节点
real_controlled_ids = nodes.id(true_controlled_nodes_indices);
real_controlled_ids = sort(real_controlled_ids);

fprintf('\n>>> 嫌疑人被压缩后的活动路口ID: \n');
for i = 1:length(real_controlled_ids)
    fprintf('%d ', real_controlled_ids(i));
    if mod(i, 15) == 0, fprintf('\n'); end
end
fprintf('\n');

%% 辅助函数 (保持不变)
function [block_nodes, escape_nodes, used_plat_ids, assign_table, msg] = solve_region_milp(RData, suspect_times_global, G, nodes, invasion_nodes, v_police, GlobalPlan)
    local_nodes = RData.nodes;
    local_plats = RData.plat_indices;
    num_local = length(local_nodes);
    num_plats = length(local_plats);
    map_glob2loc = containers.Map(local_nodes, 1:num_local);
    T_s = suspect_times_global(local_nodes);
    
    IsValid = false(num_plats, num_local);
    T_p_matrix = []; 
    
    if num_plats > 0
        T_p_matrix = inf(num_plats, num_local);
        for p = 1:num_plats
            p_glob_idx = local_plats(p);
            dists = distances(G, p_glob_idx, local_nodes);
            T_p_matrix(p, :) = 3.0 + (dists' / v_police);
        end
        IsValid = T_p_matrix <= (T_s'); 
    end
    
    prob = optimproblem('ObjectiveSense', 'minimize');
    x = optimvar('x', num_local, 'Type', 'integer', 'LowerBound', 0, 'UpperBound', 1);
    d = optimvar('d', num_local, 'Type', 'integer', 'LowerBound', 0, 'UpperBound', 1);
    if num_plats > 0
        y = optimvar('y', num_plats, num_local, 'Type', 'integer', 'LowerBound', 0, 'UpperBound', 1);
    else
        y = [];
    end
    
    penalty_weight = 10000;
    total_escape_loss = 0;
    local_exit_indices = [];
    potential_exits = setdiff(RData.exits, invasion_nodes);
    e = optimvar('e', num_local, 'Type', 'continuous', 'LowerBound', 0); 
    escape_cons = [];
    
    for k = 1:length(potential_exits)
        exit_id = potential_exits(k);
        is_city_exit = ismember(exit_id, RData.city_exits);
        is_safe_loop = false;
        if ~is_city_exit && isKey(RData.neighbor_entries, exit_id)
            neighbor_node = RData.neighbor_entries(exit_id);
            if ismember(nodes.id(neighbor_node), GlobalPlan), is_safe_loop = true; end
        end
        
        if isKey(map_glob2loc, exit_id)
            idx = map_glob2loc(exit_id);
            local_exit_indices = [local_exit_indices; idx];
            if ~is_safe_loop
                escape_cons = [escape_cons; e(idx) >= d(idx) - x(idx)]; %#ok<AGROW>
                total_escape_loss = total_escape_loss + penalty_weight * e(idx);
            end
        end
    end

    prob.Objective = sum(x) + total_escape_loss;
    prob.Constraints.EscapeCalc = escape_cons;

    edges_cons = [];
    for i = 1:num_local
        u_glob = local_nodes(i);
        neighbors_glob = successors(G, u_glob); 
        for v_glob = neighbors_glob'
            if isKey(map_glob2loc, v_glob)
                j = map_glob2loc(v_glob);
                edges_cons = [edges_cons; d(i) - d(j) <= x(i)]; %#ok<AGROW>
            end
        end
    end
    prob.Constraints.Cut = edges_cons;
    
    src_cons = [];
    for k = 1:length(invasion_nodes)
        if isKey(map_glob2loc, invasion_nodes(k))
            idx = map_glob2loc(invasion_nodes(k));
            src_cons = [src_cons; d(idx) == 1]; %#ok<AGROW>
        end
    end
    prob.Constraints.Source = src_cons;
    
    if num_plats > 0
        prob.Constraints.Assign = x == sum(y, 1)';
        prob.Constraints.Capacity = sum(y, 2) <= 1;
        prob.Constraints.TimeLimit = y(~IsValid) == 0;
    else
        prob.Constraints.NoPolice = x == 0;
    end
    
    used_plat_ids = [];
    assign_table = table();
    
    try
        options = optimoptions('intlinprog', 'Display', 'off', 'MaxTime', 10);
        sol = solve(prob, 'Options', options);
        x_val = round(sol.x);
        d_val = round(sol.d);
        
        block_indices = find(x_val > 0.5);
        block_nodes = local_nodes(block_indices);
        
        real_escape_indices = [];
        for idx = local_exit_indices'
             glob_id = local_nodes(idx);
             is_safe = false;
             if ~ismember(glob_id, RData.city_exits) && isKey(RData.neighbor_entries, glob_id)
                 neighbor = RData.neighbor_entries(glob_id);
                 if ismember(nodes.id(neighbor), GlobalPlan), is_safe = true; end
             end
             if ~is_safe && d_val(idx) > 0.5 && x_val(idx) < 0.5
                real_escape_indices = [real_escape_indices; idx];
             end
        end
        escape_nodes = local_nodes(real_escape_indices);
        
        if num_plats > 0
            y_val = round(sol.y);
            [p_rows, node_cols] = find(y_val > 0.5);
            used_local_unique = unique(p_rows);
            used_plat_ids = local_plats(used_local_unique);
            
            Platform_ID = []; Target_Node = []; Time_Cost = [];
            for k = 1:length(p_rows)
                pidx = p_rows(k);
                nidx = node_cols(k);
                Platform_ID = [Platform_ID; local_plats(pidx)]; %#ok<AGROW>
                Target_Node = [Target_Node; local_nodes(nidx)]; %#ok<AGROW>
                Time_Cost   = [Time_Cost; T_p_matrix(pidx, nidx)]; %#ok<AGROW>
            end
            assign_table = table(Platform_ID, Target_Node, Time_Cost);
        end
        msg = sprintf('求解成功. 封锁:%d, 逃逸:%d', length(block_nodes), length(escape_nodes));
    catch ME
        block_nodes = []; escape_nodes = potential_exits; used_plat_ids = []; assign_table = table();
        msg = ['求解异常: ' ME.message];
    end
end