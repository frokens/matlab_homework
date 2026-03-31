function result = solve_multi_obj_function(crime_start_node, suspect_speed, priority_order, filename)
%% 多目标优化函数 - 警力调度问题
% 输入:
%   crime_start_node - 案发点ID (字符串或数字)
%   suspect_speed - 嫌疑人速度 (m/min)
%   priority_order - 优先级顺序 [1,2,3] 其中 1=时间, 2=警力, 3=范围
%   filename - 数据文件路径
% 输出:
%   result - 结构体，包含所有优化结果

%% 1. 数据读取与预处理
% 比例尺修正: 1mm(图) = 100m(实)
scale_mm_to_m = 100; 

% --- 读取节点 ---
try
    node_table = readtable(filename, 'Sheet', '全市交通路口节点数据');
    nodes.id = node_table{:, 1}; 
    nodes.x  = node_table{:, 2};
    nodes.y  = node_table{:, 3};
    nodes.region_raw = node_table{:, 4};
    num_nodes = length(nodes.id);
    
    % 处理区域信息
    nodes.region = string(nodes.region_raw);
    nodes.region = strtrim(nodes.region);
    
    nodeMap = containers.Map(nodes.id, 1:num_nodes);
catch ME
    error('读取节点失败: %s', ME.message);
end

% --- 读取边并构建双向图 ---
try
    edge_table = readtable(filename, 'Sheet', '全市交通路口的路线');
    u_raw = edge_table{:, 1};
    v_raw = edge_table{:, 2};
    
    u_all = [u_raw; v_raw];
    v_all = [v_raw; u_raw];
    
    u_idx = zeros(length(u_all), 1);
    v_idx = zeros(length(v_all), 1);
    weights = zeros(length(u_all), 1);
    valid_mask = true(length(u_all), 1);
    
    for i = 1:length(u_all)
        if isKey(nodeMap, u_all(i)) && isKey(nodeMap, v_all(i))
            u_idx(i) = nodeMap(u_all(i));
            v_idx(i) = nodeMap(v_all(i));
            dist = sqrt((nodes.x(u_idx(i))-nodes.x(v_idx(i)))^2 + ...
                        (nodes.y(u_idx(i))-nodes.y(v_idx(i)))^2);
            weights(i) = dist * scale_mm_to_m;
        else
            valid_mask(i) = false;
        end
    end
    
    G = digraph(u_idx(valid_mask), v_idx(valid_mask), weights(valid_mask), num_nodes);
catch ME
    error('读取路线失败: %s', ME.message);
end

% --- 读取平台 ---
plat_table = readtable(filename, 'Sheet', '全市交巡警平台');
plat_names_raw = plat_table{:, 1};
plat_locs_raw = plat_table{:, 2};
num_plats = length(plat_locs_raw);

plat_indices = zeros(num_plats, 1);
valid_p = true(num_plats, 1);
PlatNameMap = containers.Map('KeyType','double','ValueType','char');

for i = 1:num_plats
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

% --- 读取出口 ---
try
    exit_table = readtable(filename, 'Sheet', '全市出入市区的路口');
    exit_nodes_raw = exit_table{:, 2};
catch
    exit_nodes_raw = [151; 153; 177; 202; 203; 264; 317; 325; 328; 332];
end

exit_indices = [];
for e = exit_nodes_raw'
    if isKey(nodeMap, e)
        exit_indices = [exit_indices; nodeMap(e)];
    end
end

%% 2. 图构建与时间矩阵计算
Speed_Pol = 1000;   % m/min
Speed_Crim = suspect_speed;  % 使用输入的嫌疑人速度

% 2.1 罪犯时间
src_idx = nodeMap(crime_start_node);
d_crim = distances(G, src_idx) / Speed_Crim;
T_crim = d_crim(:)'; % 1xN

% 2.2 警察时间矩阵
T_pol = inf(num_plats, num_nodes);

for k = 1:num_plats
    p_idx = plat_indices(k);
    d_graph = distances(G, p_idx);
    actual_travel_time = d_graph / Speed_Pol;
    T_pol(k, :) = 3 + actual_travel_time(:)';
end

%% 3. 建立基础 MILP 模型
% 预处理可行性
T_crim_mat = repmat(T_crim, num_plats, 1);
TimeFeasible = (T_pol <= T_crim_mat) & (~isinf(T_pol));

RegionFeasible = false(num_plats, num_nodes);
for k = 1:num_plats
    p_reg = plat_regions(k);
    target_indices = find(nodes.region == p_reg);
    RegionFeasible(k, target_indices) = true;
end
IsValid = TimeFeasible & RegionFeasible;

prob = optimproblem('ObjectiveSense', 'minimize');

% === 变量定义 ===
x_cut = optimvar('x', num_nodes, 'Type', 'integer', 'LowerBound', 0, 'UpperBound', 1);
y_assign = optimvar('y', num_plats, num_nodes, 'Type', 'integer', 'LowerBound', 0, 'UpperBound', 1);
d_pot = optimvar('d', num_nodes, 'Type', 'continuous', 'LowerBound', 0, 'UpperBound', 1);
Z = optimvar('Z', 1, 'Type', 'continuous', 'LowerBound', 0);
w_free = optimvar('w', num_nodes, 'Type', 'continuous', 'LowerBound', 0, 'UpperBound', 1);

% === 通用约束 ===
% C1. 割集势能约束
A = adjacency(G);
[u_idx_edge, v_idx_edge] = find(A);
prob.Constraints.DirCut = d_pot(u_idx_edge) - d_pot(v_idx_edge) <= x_cut(u_idx_edge);

% C2. 边界条件
prob.Constraints.SourcePot = d_pot(src_idx) == 1;
prob.Constraints.ExitPot   = d_pot(exit_indices) == 0;

% C3. 资源匹配
prob.Constraints.MatchLink = x_cut == sum(y_assign, 1)';

% C4. 警力限制
prob.Constraints.OnePolice = sum(y_assign, 2) <= 1;

% C5. 物理可行性
infeasible_idx = find(~IsValid);
prob.Constraints.Feasibility = y_assign(infeasible_idx) == 0;

% C6. 时间定义约束
[valid_p, valid_i] = find(IsValid);
coeffs = T_pol(IsValid);
prob.Constraints.TimeBound = y_assign(sub2ind(size(y_assign), valid_p, valid_i)) .* coeffs <= Z;

% C7. 自由区域定义约束
prob.Constraints.FreeRangeCalc = w_free >= d_pot - x_cut;

%% 4. 分层序列化求解
obj_names = ["时间", "警力", "范围"];

options = optimoptions('intlinprog', 'Display', 'off', 'MaxTime', 300, 'RelativeGapTolerance', 1e-5);

% 循环执行每一层优化
for step = 1:length(priority_order)
    obj_type = priority_order(step);
    
    % 1. 设置当前层目标函数
    switch obj_type
        case 1 % Time
            prob.Objective = Z;
        case 2 % Police Count
            prob.Objective = sum(x_cut);
        case 3 % Range (sum of w_free)
            prob.Objective = sum(w_free);
    end
    
    % 2. 求解
    [sol, fval, exitflag] = solve(prob, 'Options', options);
    
    if exitflag <= 0
        error('第 %d 阶段 (%s) 求解失败，可能是约束冲突或无解。', step, obj_names(obj_type));
    end
    
    % 3. 锁定当前层最优解
    switch obj_type
        case 1 % Time
            current_val = sol.Z;
            prob.Constraints.FixTime = Z <= current_val + 1e-4;
            
        case 2 % Police
            current_val = sum(round(sol.x));
            prob.Constraints.FixPolice = sum(x_cut) <= current_val + 0.5;
            
        case 3 % Range
            current_val = sum(sol.w);
            prob.Constraints.FixRange = sum(w_free) <= current_val + 1e-4;
    end
    
    final_sol = sol;
end

%% 5. 结果解析
final_time = final_sol.Z;
final_police = sum(round(final_sol.x));
final_w = final_sol.w;
final_d = final_sol.d;

% 计算真实控制范围 (BFS)
controlled_indices = find(final_w > 0.5);
num_controlled = length(controlled_indices);
total_nodes = length(nodes.id);
ratio = (num_controlled / total_nodes) * 100;

% 提取调度方案
y_val = round(final_sol.y);
[pid, nid] = find(y_val > 0.9);

% 按照警力到达时间排序
times_list = zeros(length(pid), 1);
for k = 1:length(pid)
    times_list(k) = T_pol(pid(k), nid(k));
end
[~, sort_idx] = sort(times_list);
pid = pid(sort_idx);
nid = nid(sort_idx);


% 生成调度表并统一字段名
Platform_Name = cell(length(pid), 1);
Platform_ID = zeros(length(pid), 1);
Target_Node = zeros(length(pid), 1);
Police_Time = zeros(length(pid), 1);
Suspect_Time_Dyn = zeros(length(pid), 1);
Suspect_Time_Static = zeros(length(pid), 1);
Time_Gain = zeros(length(pid), 1);

for k = 1:length(pid)
    p_idx = plat_indices(pid(k));
    if isKey(PlatNameMap, p_idx)
        Platform_Name{k} = PlatNameMap(p_idx);
    else
        Platform_Name{k} = sprintf('ID:%d', p_idx);
    end
    Platform_ID(k) = p_idx;
    Target_Node(k) = nodes.id(nid(k));
    Police_Time(k) = T_pol(pid(k), nid(k));
    Suspect_Time_Dyn(k) = T_crim(nid(k));
    % 静态时间重新计算（嫌疑犯不受阻拦时的最短路）
    src_idx_for_static = nodeMap(crime_start_node);
    d_crim_static = distances(G, src_idx_for_static) / Speed_Crim;
    Suspect_Time_Static(k) = d_crim_static(nid(k));
    Time_Gain(k) = Suspect_Time_Dyn(k) - Suspect_Time_Static(k);
end

dispatch_table = table(Platform_Name, Target_Node, Police_Time, Suspect_Time_Dyn, Suspect_Time_Static, Time_Gain, ...
    'VariableNames', {'平台名称', '封锁路口', '警到达_min', '罪动态_min', '罪静态_min', '阻断增益_min'});

% 封装结果
result.speed_kmh = suspect_speed * 60 / 1000;  % 转换为 km/h
result.speed_mmin = suspect_speed;
result.priority_order = priority_order;
result.total_time = final_time;
result.num_police = final_police;
result.num_controlled = num_controlled;
result.control_ratio = ratio;
result.dispatch_log = dispatch_table;
result.controlled_nodes = sort(nodes.id(controlled_indices));
result.exitflag = exitflag;
result.src = crime_start_node;
end
