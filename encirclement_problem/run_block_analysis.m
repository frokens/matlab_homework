%% 循环测试不同嫌疑犯速度并保存结果
clear; clc; warning off;

% === 参数设置 ===
crime_start_node = 32;   % 案发点 ID
filename = 'document//cumcm2011B附件2_全市六区交通网路和平台设置的数据表.xls';

% 速度范围设置 (km/h 转换为 m/min)
speed_kmh_range = 60:10:180;  % 60, 70, 80, ..., 180 km/h
speed_mmin_range = speed_kmh_range * 1000 / 60;  % 转换为 m/min

% 结果存储
all_results = cell(length(speed_kmh_range), 1);

%% 数据读取 (只读取一次)
disp('>>> 读取基础数据...');
scale_mm_to_m = 100;

try
    % 读取节点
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
    
    % 读取边并构建图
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
    
    % 读取平台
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
    
    % 读取全市出入口
    try
        city_exit_table = readtable(filename, 'Sheet', '全市出入市区的路口'); 
        city_exits_raw = city_exit_table{:, 2}; 
    catch
        city_exits_raw = [151; 153; 177; 202; 203; 264; 317; 325; 328; 332];
    end
    
    disp('    数据读取完成。');
    
catch ME
    error('读取失败: %s', ME.message);
end

%% 预处理区域数据 (只处理一次)
disp('>>> 预计算区域数据...');
RegionData = containers.Map;
v_police = 1000; 

for r_name = unique_regions'
    if r_name == "", continue; end
    r_nodes = find(nodes.region == r_name);
    r_plat_indices = plat_indices(plat_regions == r_name);
    
    exit_nodes = [];
    next_region_map = containers.Map('KeyType','double','ValueType','char'); 
    neighbor_entry_map = containers.Map('KeyType','double','ValueType','double');
    
    for u = r_nodes'
        targets = successors(G, u);
        for v = targets'
            if nodes.region(v) ~= r_name
                exit_nodes = [exit_nodes; u];
                next_region_map(u) = char(nodes.region(v));
                neighbor_entry_map(u) = v;
            end
        end
    end
    
    r_city_exits = intersect(nodes.id(r_nodes), city_exits_raw);
    r_city_exits_indices = [];
    for ce = r_city_exits'
        r_city_exits_indices = [r_city_exits_indices; nodeMap(ce)];
    end
    final_exits = unique([exit_nodes; r_city_exits_indices]);
    
    RS.nodes = r_nodes;
    RS.plat_indices = r_plat_indices;
    RS.exits = final_exits; 
    RS.city_exits = r_city_exits_indices;
    RS.next_regions = next_region_map;
    RS.neighbor_entries = neighbor_entry_map;
    RegionData(r_name) = RS;
end

%% 循环测试不同速度
fprintf('\n========================================\n');
fprintf('开始循环测试 (速度范围: %d - %d km/h)\n', speed_kmh_range(1), speed_kmh_range(end));
fprintf('========================================\n\n');

for speed_idx = 1:length(speed_kmh_range)
    SuspectSpeed = speed_mmin_range(speed_idx);  % m/min
    current_speed_kmh = speed_kmh_range(speed_idx);
    
    fprintf('\n>>> [测试 %d/%d] 嫌疑犯速度: %d km/h (%.1f m/min)\n', ...
            speed_idx, length(speed_kmh_range), current_speed_kmh, SuspectSpeed);
    
    % 预计算静态基准
    d_crim_static = distances(G, nodeMap(crime_start_node), (1:num_nodes))' / SuspectSpeed;
    
    % 初始化变量
    start_reg = char(nodes.region(nodeMap(crime_start_node)));
    Queue = {start_reg};
    InvasionInfo = containers.Map;
    InvasionInfo(start_reg) = [nodeMap(crime_start_node), 0.0];
    
    GlobalPlan = []; 
    GlobalDispatchLog = table([], [], [], [], [], ...
        'VariableNames', {'Region', 'Platform_ID', 'Target_Node', 'Time_Cost', 'Suspect_Time'}); 
    
    % === 新增：详细逃逸日志 ===
    GlobalEscapeLog = table([], [], [], [], ...
        'VariableNames', {'From_Region', 'Escape_Node_ID', 'To_Region', 'Arrive_Time'});
    
    FailedCityExits = []; 
    processed_regions = containers.Map;
    UsedPlatforms = containers.Map('KeyType','double','ValueType','double');
    
    % 动态推演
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
        
        % 时间计算
        suspect_time_map = inf(num_nodes, 1);
        for k=1:size(inv_data,1)
            s_node = inv_data(k,1); 
            t_base = inv_data(k,2);
            d = distances(G, s_node, RData.nodes); 
            suspect_time_map(RData.nodes) = min(suspect_time_map(RData.nodes), t_base + d'/SuspectSpeed);
        end
        inv_nodes_local = inv_data(:,1);
        
        % 调用 ILP 求解器 (此处内部已改为多目标)
        [block_nodes, escape_nodes, used_plat_ids, assign_table, ~] = ...
            solve_region_milp(TempRData, suspect_time_map, G, nodes, inv_nodes_local, v_police, GlobalPlan);
        
        % 结果处理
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
                % 记录逃逸细节
                curr_escape_node_id = nodes.id(eid);
                
                % 1. 检查是否从该路口直接逃出市区
                if ismember(eid, RData.city_exits)
                    FailedCityExits = [FailedCityExits; curr_escape_node_id];
                    % 记录到逃逸日志
                    new_row = {curr_r, curr_escape_node_id, '逃出市区(失败)', suspect_time_map(eid)};
                    GlobalEscapeLog = [GlobalEscapeLog; new_row];
                end
                
                % 2. 检查是否逃往相邻区域
                if isKey(RData.next_regions, eid)
                    next_reg = RData.next_regions(eid);
                    next_node = RData.neighbor_entries(eid);
                    cross_time = distances(G, eid, next_node)/SuspectSpeed;
                    t_arr = suspect_time_map(eid) + cross_time;
                    
                    % 记录到逃逸日志
                    new_row = {curr_r, curr_escape_node_id, next_reg, t_arr};
                    GlobalEscapeLog = [GlobalEscapeLog; new_row];
                    
                    if ~isKey(InvasionInfo, next_reg)
                        InvasionInfo(next_reg) = [next_node, t_arr];
                        Queue{end+1} = next_reg;
                    else
                        InvasionInfo(next_reg) = [InvasionInfo(next_reg); next_node, t_arr];
                    end
                    in_queue = false;
                    for q=1:length(Queue), if strcmp(Queue{q}, next_reg), in_queue=true; end; end
                    if ~in_queue && ~isKey(processed_regions, next_reg), Queue{end+1} = next_reg; end
                end
            end
        end
    end
    
    % 计算真实活动范围 (BFS)
    true_controlled_nodes_indices = [];
    bfs_queue = [nodeMap(crime_start_node)];
    visited_mask = false(num_nodes, 1);
    visited_mask(nodeMap(crime_start_node)) = true;
    
    blocked_mask = false(num_nodes, 1);
    for bp_id = GlobalPlan'
        if isKey(nodeMap, bp_id)
            blocked_mask(nodeMap(bp_id)) = true;
        end
    end
    
    while ~isempty(bfs_queue)
        u_idx = bfs_queue(1); bfs_queue(1) = [];
        true_controlled_nodes_indices = [true_controlled_nodes_indices; u_idx];
        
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
    
    % 添加平台名称和静态时间对比到调度表
    if ~isempty(GlobalDispatchLog)
        Platform_Name = cell(height(GlobalDispatchLog), 1);
        Static_Time = zeros(height(GlobalDispatchLog), 1);
        Time_Gain = zeros(height(GlobalDispatchLog), 1);
        
        for i = 1:height(GlobalDispatchLog)
            plat_idx = GlobalDispatchLog.Platform_ID(i);
            if isKey(PlatNameMap, plat_idx)
                Platform_Name{i} = PlatNameMap(plat_idx);
            else
                Platform_Name{i} = sprintf('ID:%d', plat_idx);
            end
            
            % 计算静态时间和阻断增益
            node_id = GlobalDispatchLog.Target_Node(i);
            global_idx = nodeMap(node_id);
            Static_Time(i) = d_crim_static(global_idx);
            Time_Gain(i) = GlobalDispatchLog.Suspect_Time(i) - Static_Time(i);
        end
        
        GlobalDispatchLog.Platform_Name = Platform_Name;
        GlobalDispatchLog.Static_Time = Static_Time;
        GlobalDispatchLog.Time_Gain = Time_Gain;
        GlobalDispatchLog = GlobalDispatchLog(:, {'Region', 'Platform_Name', 'Platform_ID', 'Target_Node', ...
                                                   'Time_Cost', 'Suspect_Time', 'Static_Time', 'Time_Gain'});
        
        % 重命名列以符合中文表头
        GlobalDispatchLog.Properties.VariableNames = {'区域', '平台名称', '平台ID', '封锁路口', ...
                                                      '警到达_min', '罪动态_min', '罪静态_min', '阻断增益_min'};
    end
    
    % 保存结果
    result_struct.speed_kmh = current_speed_kmh;
    result_struct.speed_mmin = SuspectSpeed;
    result_struct.total_time = final_time;
    result_struct.num_police = final_police;
    result_struct.num_controlled = num_controlled;
    result_struct.control_ratio = ratio;
    result_struct.dispatch_log = GlobalDispatchLog;
    result_struct.escape_log = GlobalEscapeLog; % 保存逃逸日志
    result_struct.controlled_nodes = sort(nodes.id(true_controlled_nodes_indices));
    result_struct.failed_exits = FailedCityExits;
    result_struct.src = crime_start_node;
    % 可行性分析
    try
        check_feasibility(result_struct, filename);
        result_struct.feasibility_status = '可行';
        result_struct.feasibility_msg = '';
    catch ME
        result_struct.feasibility_status = '不可行';
        result_struct.feasibility_msg = ME.message;
        fprintf('  [可行性分析失败] %s\n', ME.message);
    end
    all_results{speed_idx} = result_struct;
    % 打印简要结果
    fprintf('    围捕时间: %.2f min | 警力: %d 人 | 活动范围: %d 路口 (%.2f%%)\n', ...
            final_time, final_police, num_controlled, ratio);
end

%% 合并相同结果并导出到Excel
fprintf('\n>>> 开始导出结果到Excel...\n');

% 创建汇总表
Speed_kmh = [];
Total_Time = [];
Num_Police = [];
Num_Controlled = [];
Control_Ratio = [];
Speed_Range = {};  % 合并后的速度范围
Speed_Range_Start = [];  % 速度范围起始值
Speed_Range_End = [];    % 速度范围结束值
Controlled_Nodes_Str = {};  % 活动路口ID字符串
Failed_Status = {};  % 是否失败

merged_results = {};
merged_idx = 1;

for i = 1:length(all_results)
    current = all_results{i};
    
    % 检查是否与上一个结果相同
    if i > 1
        previous = all_results{i-1};
        is_same = (current.total_time == previous.total_time) && ...
                  (current.num_police == previous.num_police) && ...
                  (current.num_controlled == previous.num_controlled) && ...
                  isequal(current.controlled_nodes, previous.controlled_nodes);
        
        if is_same
            % 合并速度范围 - 更新结束值
            Speed_Range_End(merged_idx-1) = current.speed_kmh;
            continue;
        end
    end
    
    % 新的不同结果
    Speed_kmh = [Speed_kmh; current.speed_kmh];
    Total_Time = [Total_Time; current.total_time];
    Num_Police = [Num_Police; current.num_police];
    Num_Controlled = [Num_Controlled; current.num_controlled];
    Control_Ratio = [Control_Ratio; current.control_ratio];
    Speed_Range_Start = [Speed_Range_Start; current.speed_kmh];
    Speed_Range_End = [Speed_Range_End; current.speed_kmh];
    
    % 生成活动路口ID字符串（前20个，避免过长）
    node_ids = current.controlled_nodes;
    if length(node_ids) > 20
        nodes_str = sprintf('%d,', node_ids(1:20));
        nodes_str = [nodes_str(1:end-1) sprintf('... (共%d个)', length(node_ids))];
    else
        nodes_str = sprintf('%d,', node_ids);
        nodes_str = nodes_str(1:end-1);
    end
    Controlled_Nodes_Str{merged_idx} = nodes_str;
    
    % 判断是否失败
    if ~isempty(current.failed_exits)
        Failed_Status{merged_idx} = sprintf('失败(逃出路口:%s)', num2str(current.failed_exits'));
    else
        Failed_Status{merged_idx} = '成功';
    end
    
    merged_results{merged_idx} = current;
    merged_idx = merged_idx + 1;
end

% 生成速度范围字符串
for i = 1:length(Speed_Range_Start)
    if Speed_Range_Start(i) == Speed_Range_End(i)
        Speed_Range{i} = sprintf('%d', Speed_Range_Start(i));
    else
        Speed_Range{i} = sprintf('%d-%d', Speed_Range_Start(i), Speed_Range_End(i));
    end
end

summary_table = table(Speed_Range', Speed_kmh, Total_Time, Num_Police, Num_Controlled, Control_Ratio, ...
    Controlled_Nodes_Str', Failed_Status', ...
    'VariableNames', {'速度范围_kmh', '起始速度_kmh', '围捕总时间_min', '出动警力数', '活动路口数', '活动范围占比_%', '活动路口ID_前20个', '围捕状态'});

% 导出到Excel

% 统一导出目录
output_dir = fullfile('results', 'block');
if ~exist(output_dir, 'dir'), mkdir(output_dir); end
output_file = fullfile(output_dir, '区域围堵_速度敏感性分析结果.xlsx');

% 汇总表：优先级顺序、速度范围_kmh、起始速度_kmh、围捕总时间_min、出动警力数、活动路口数、活动范围占比_%

Feasibility_Status = cell(length(merged_results),1);
Feasibility_Msg = cell(length(merged_results),1);
for i = 1:length(merged_results)
    Feasibility_Status{i} = merged_results{i}.feasibility_status;
    Feasibility_Msg{i} = merged_results{i}.feasibility_msg;
end
Priority_Order_Str = repmat({ '[]' }, length(Speed_kmh), 1);
summary_table_export = table(Priority_Order_Str, Speed_Range', Speed_kmh, Total_Time, Num_Police, Num_Controlled, Control_Ratio, Feasibility_Status, Feasibility_Msg, ...
    'VariableNames', {'优先级顺序', '速度范围_kmh', '起始速度_kmh', '围捕总时间_min', '出动警力数', '活动路口数', '活动范围占比_%', '可行性', '可行性说明'});
writetable(summary_table_export, output_file, 'Sheet', '汇总结果');

for i = 1:length(merged_results)
    result = merged_results{i};
    speed_label = strrep(Speed_Range{i}, '-', '_');
    % 调度表
    sheet_name_dispatch = sprintf('%s_kmh_调度详细表', speed_label);
    if ~isempty(result.dispatch_log)
        dispatch_log = result.dispatch_log;
        if ismember('平台名称', dispatch_log.Properties.VariableNames)
            export_dispatch = dispatch_log(:, {'平台名称', '封锁路口', '警到达_min', '罪动态_min', '罪静态_min', '阻断增益_min'});
        else
            export_dispatch = dispatch_log;
        end
        writetable(export_dispatch, output_file, 'Sheet', sheet_name_dispatch);
    else
        fail_table = table({'调度失败'}, {sprintf('嫌疑人从路口 %s 逃出', num2str(result.failed_exits'))}, ...
            'VariableNames', {'状态', '详情'});
        writetable(fail_table, output_file, 'Sheet', sheet_name_dispatch);
    end
    
    % === 新增：导出逃逸细节表 ===
    sheet_name_escape = sprintf('%s_kmh_区域逃逸路径', speed_label);
    if ~isempty(result.escape_log)
        % 对表格列重命名，使其更友好
        escape_log_export = result.escape_log;
        escape_log_export.Properties.VariableNames = {'逃出区域', '逃逸路口ID', '进入目标区域', '逃逸时间_min'};
        writetable(escape_log_export, output_file, 'Sheet', sheet_name_escape);
    else
        % 如果没有发生任何区域间逃逸（例如在第一个区域就被抓了，或者完全无解直接结束）
        no_escape_table = table({'无区域间逃逸'}, 'VariableNames', {'状态'});
        writetable(no_escape_table, output_file, 'Sheet', sheet_name_escape);
    end
    
    % 活动路口表
    sheet_name_nodes = sprintf('%s_kmh_活动路口', speed_label);
    controlled_ids = result.controlled_nodes;
    node_table = table(controlled_ids, 'VariableNames', {'活动路口ID'});
    writetable(node_table, output_file, 'Sheet', sheet_name_nodes);
end

fprintf('>>> 导出完成！文件保存在: %s\n', output_file);
fprintf('>>> 共生成 %d 组不同的结果 (已合并相同结果)\n', length(merged_results));

disp(' ');
disp('========== 汇总结果 ==========');
disp(summary_table_export);

%% 辅助函数：修改后的多目标求解函数 (保持不变)
function [block_nodes, escape_nodes, used_plat_ids, assign_table, msg] = solve_region_milp(RData, suspect_times_global, G, nodes, invasion_nodes, v_police, GlobalPlan)
    local_nodes = RData.nodes;
    local_plats = RData.plat_indices;
    num_local = length(local_nodes);
    num_plats = length(local_plats);
    map_glob2loc = containers.Map(local_nodes, 1:num_local);
    T_s = suspect_times_global(local_nodes);
    
    % 1. 预计算有效性矩阵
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
    
    % 2. 定义变量
    prob = optimproblem('ObjectiveSense', 'minimize');
    x = optimvar('x', num_local, 'Type', 'integer', 'LowerBound', 0, 'UpperBound', 1);
    d = optimvar('d', num_local, 'Type', 'integer', 'LowerBound', 0, 'UpperBound', 1);
    z = optimvar('z', 1, 'Type', 'continuous', 'LowerBound', 0); % 最大时间变量
    
    if num_plats > 0
        y = optimvar('y', num_plats, num_local, 'Type', 'integer', 'LowerBound', 0, 'UpperBound', 1);
    else
        y = [];
    end
    
    % 3. 构建逃逸约束 (Escape Constraints)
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
                escape_cons = [escape_cons; e(idx) >= d(idx) - x(idx)];
                total_escape_loss = total_escape_loss + penalty_weight * e(idx);
            end
        end
    end
    prob.Constraints.EscapeCalc = escape_cons;

    % 4. 构建边阻断约束
    edges_cons = [];
    for i = 1:num_local
        u_glob = local_nodes(i);
        neighbors_glob = successors(G, u_glob); 
        for v_glob = neighbors_glob'
            if isKey(map_glob2loc, v_glob)
                j = map_glob2loc(v_glob);
                edges_cons = [edges_cons; d(i) - d(j) <= x(i)];
            end
        end
    end
    prob.Constraints.Cut = edges_cons;
    
    % 5. 构建时间约束 (Max Time Constraints)
    if num_plats > 0
        time_expr = y .* T_p_matrix; 
        prob.Constraints.MaxTime = time_expr(:) <= z;
    end
    
    % 6. 其他基础约束
    src_cons = [];
    for k = 1:length(invasion_nodes)
        if isKey(map_glob2loc, invasion_nodes(k))
            idx = map_glob2loc(invasion_nodes(k));
            src_cons = [src_cons; d(idx) == 1];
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
    
    % ==========================================================
    % 核心修改：多目标分阶段求解
    % ==========================================================
    used_plat_ids = [];
    assign_table = table();
    options = optimoptions('intlinprog', 'Display', 'off', 'MaxTime', 300, 'RelativeGapTolerance', 1e-5);
    
    try
        % --- 阶段 1：优先最小化“逃逸”和“警力资源” ---
        % 目标：(逃逸数 * 10000) + 警力数
        % 此阶段不关心时间 Z，只关心能不能封住，用多少人
        prob.Objective = sum(x) + total_escape_loss; 
        
        sol1 = solve(prob, 'Options', options);
        
        % 获取第一阶段的最优值
        min_police_count = sum(round(sol1.x));
        % 计算当前的逃逸损失值 (evaluate 计算表达式的值)
        current_escape_val = evaluate(total_escape_loss, sol1);
        
        % --- 阶段 2：在上述约束下，最小化最大时间 Z ---
        % 1. 固定警力数量 (允许微小误差)
        prob.Constraints.FixPolice = sum(x) <= min_police_count + 0.5;
        % 2. 固定逃逸状态 (确保不会因为追求速度而放跑犯人)
        prob.Constraints.FixEscape = total_escape_loss <= current_escape_val + 1e-3;
        
        % 3. 修改目标函数为最小化时间 Z
        prob.Objective = z;
        
        % 再次求解
        sol = solve(prob, 'Options', options);
        
        % --- 结果解析 (基于最终解 sol) ---
        x_val = round(sol.x);
        d_val = round(sol.d);
        
        block_indices = find(x_val > 0.5);
        block_nodes = local_nodes(block_indices);
        
        real_escape_indices = [];
        for idx = local_exit_indices'
             if d_val(idx) > 0.5 && x_val(idx) < 0.5
                glob_id = local_nodes(idx);
                is_safe = false;
                if ~ismember(glob_id, RData.city_exits) && isKey(RData.neighbor_entries, glob_id)
                    neighbor = RData.neighbor_entries(glob_id);
                    if ismember(nodes.id(neighbor), GlobalPlan), is_safe = true; end
                end
                if ~is_safe
                    real_escape_indices = [real_escape_indices; idx];
                end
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
                Platform_ID = [Platform_ID; local_plats(pidx)];
                Target_Node = [Target_Node; local_nodes(nidx)];
                Time_Cost   = [Time_Cost; T_p_matrix(pidx, nidx)];
            end
            assign_table = table(Platform_ID, Target_Node, Time_Cost);
        end
        msg = sprintf('求解成功. 封锁:%d, 逃逸:%d', length(block_nodes), length(escape_nodes));
    catch ME
        block_nodes = []; escape_nodes = potential_exits; used_plat_ids = []; assign_table = table();
        msg = ['求解异常: ' ME.message];
    end
end