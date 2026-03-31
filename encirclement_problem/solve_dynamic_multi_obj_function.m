function result = solve_dynamic_multi_obj_function(crime_start_node, suspect_speed, priority_order, filename, init_sol)
%% 改进的多目标优化函数 - 动态阻断模型
% 输入:
%   crime_start_node - 案发点ID (数字)
%   suspect_speed - 嫌疑人速度 (m/min)
%   priority_order - 优先级顺序 [1,2,3] 其中 1=时间, 2=警力, 3=范围
%   filename - 数据文件路径
% 输出:
%   result - 结构体，包含所有优化结果

%% 1. 数据读取与预处理
scale_mm_to_m = 100; 

% --- 读取节点 ---
node_table = readtable(filename, 'Sheet', '全市交通路口节点数据');
nodes.id = node_table{:, 1};
nodes.x  = node_table{:, 2};
nodes.y  = node_table{:, 3};
% [修复] 读取区域信息并去除空格
nodes.region_raw = node_table{:, 4};
nodes.region = strtrim(string(nodes.region_raw)); 

num_nodes = length(nodes.id);
nodeMap = containers.Map(string(nodes.id), 1:num_nodes);
all_nodes_str = string(nodes.id);

% --- 读取边并构建双向图 ---
edge_table = readtable(filename, 'Sheet', '全市交通路口的路线');
u_raw = edge_table{:, 1};
v_raw = edge_table{:, 2};

% 构建双向边
u_all = [u_raw; v_raw];
v_all = [v_raw; u_raw];
num_edges = length(u_all);
weights = zeros(num_edges, 1);

for i = 1:num_edges
    id1 = string(u_all(i)); id2 = string(v_all(i));
    if isKey(nodeMap, id1) && isKey(nodeMap, id2)
        idx1 = nodeMap(id1); idx2 = nodeMap(id2);
        dist_mm = sqrt((nodes.x(idx1)-nodes.x(idx2))^2 + (nodes.y(idx1)-nodes.y(idx2))^2);
        weights(i) = dist_mm * scale_mm_to_m;
    else
        weights(i) = Inf; 
    end
end

% 速度设置
Speed_Pol = 1000;   % m/min
Speed_Crim = suspect_speed;
edge_times = weights / Speed_Crim;

% 构建图对象
G = digraph(string(u_all), string(v_all), edge_times, all_nodes_str);

% --- 读取平台与出口 ---
plat_table = readtable(filename, 'Sheet', '全市交巡警平台');
plat_names_raw = plat_table{:, 1};
plat_locs_str = string(plat_table{:, 2});
num_plats = length(plat_locs_str);

exit_table = readtable(filename, 'Sheet', '全市区出入口的位置');
exit_nodes_str = string(exit_table{:, 2});
exit_indices = findnode(G, exit_nodes_str); 
exit_indices = exit_indices(exit_indices > 0);

src_idx = findnode(G, string(crime_start_node));

%% 2. 预计算: 警察时间矩阵 & 罪犯静态最短路
T_pol = zeros(num_plats, num_nodes);
ratio = Speed_Crim / Speed_Pol; 

for k = 1:num_plats
    p_node_str = plat_locs_str(k);
    
    % [修复] 获取当前平台所在的区域
    if isKey(nodeMap, p_node_str)
        p_idx = nodeMap(p_node_str);
        plat_region = nodes.region(p_idx);
        
        if findnode(G, p_node_str) > 0
            d_graph = distances(G, p_node_str); 
            actual_travel_time = d_graph * ratio;
            
            % 基础时间计算
            times = 3 + actual_travel_time(:)'; 
            
            % [修复] 辖区限制：如果节点不在平台辖区，时间设为 Inf
            % 注意：d_graph 的顺序与 G.Nodes 的顺序一致，即 1:num_nodes
            is_same_region = (nodes.region == plat_region);
            times(~is_same_region) = Inf;
            
            T_pol(k, :) = times;
        else
            T_pol(k, :) = Inf;
        end
    else
        % 平台位置ID无效
        T_pol(k, :) = Inf;
    end
end

% 计算静态最短时间
d_crim_static = distances(G, string(crime_start_node));
d_crim_static = d_crim_static(:);
d_crim_static(isinf(d_crim_static)) = 99999; 

%% 3. 建立改进的 MILP 模型
prob = optimproblem('ObjectiveSense', 'minimize');

% === 变量定义 ===
x_cut = optimvar('x', num_nodes, 'Type', 'integer', 'LowerBound', 0, 'UpperBound', 1);
y_assign = optimvar('y', num_plats, num_nodes, 'Type', 'integer', 'LowerBound', 0, 'UpperBound', 1);
d_pot = optimvar('d', num_nodes, 'Type', 'continuous', 'LowerBound', 0, 'UpperBound', 1);
t_crim = optimvar('t_crim', num_nodes, 'Type', 'continuous', 'LowerBound', d_crim_static);
Z = optimvar('Z', 1, 'Type', 'continuous', 'LowerBound', 0);
w_free = optimvar('w', num_nodes, 'Type', 'continuous', 'LowerBound', 0, 'UpperBound', 1);

% === 约束条件 ===
M_time = 2000;

% 1. 罪犯时间传播约束
[s_idx, t_idx] = findedge(G); 
w_edges = G.Edges.Weight;
prob.Constraints.TimeProp = t_crim(t_idx) <= t_crim(s_idx) + w_edges + M_time * x_cut(s_idx);

% 2. 罪犯初始时间
prob.Constraints.StartTime = t_crim(src_idx) == 0;

% 3. 动态拦截可行性
% [说明] 这里会自动利用上面设置的Inf，禁止跨区域调度
idx_inf = find(isinf(T_pol));
if ~isempty(idx_inf)
    prob.Constraints.ImpossibleReach = y_assign(idx_inf) == 0;
end

[p_valid, i_valid] = find(~isinf(T_pol));
T_vals = T_pol(sub2ind(size(T_pol), p_valid, i_valid));
prob.Constraints.DynamicIntercept = ...
    t_crim(i_valid) + M_time * (1 - y_assign(sub2ind(size(y_assign), p_valid, i_valid))) >= T_vals;

% 4. 割集势能约束
prob.Constraints.DirCut = d_pot(s_idx) - d_pot(t_idx) <= x_cut(s_idx);
prob.Constraints.SourcePot = d_pot(src_idx) == 1;
prob.Constraints.ExitPot   = d_pot(exit_indices) == 0;

% 5. 资源匹配与互斥
prob.Constraints.MatchLink = x_cut == sum(y_assign, 1)';
prob.Constraints.OnePolice = sum(y_assign, 2) <= 1;

% 6. Min-Max 目标约束
prob.Constraints.TimeBound = ...
    y_assign(sub2ind(size(y_assign), p_valid, i_valid)) .* T_vals <= Z;

% 7. 自由区域定义约束
prob.Constraints.FreeRangeCalc = w_free >= d_pot - x_cut;

%% 4. 多目标分层序列化求解
options = optimoptions('intlinprog', 'Display', 'off', 'MaxTime', 300, 'RelativeGapTolerance', 1e-5);

if nargin < 5
    init_sol = struct();
end

for step = 1:length(priority_order)
    obj_type = priority_order(step);
    switch obj_type
        case 1, prob.Objective = Z;
        case 2, prob.Objective = sum(x_cut);
        case 3, prob.Objective = sum(w_free);
    end
    % 热启动调试信息
    if ~isempty(fieldnames(init_sol))
        % disp('【热启动】已传递初始点');
        try
            [sol, fval, exitflag] = solve(prob, init_sol, 'Options', options);
        catch ME
            disp('【热启动】solve时发生异常，初始点可能不兼容，尝试冷启动。');
            [sol, fval, exitflag] = solve(prob, 'Options', options);
        end
    else
        % disp('【热启动】未传递初始点。');
        [sol, fval, exitflag] = solve(prob, 'Options', options);
    end
    if exitflag <= 0
        error('第 %d 阶段求解失败，无可行解。', step);
    end
    switch obj_type
        case 1
            current_val = sol.Z;
            prob.Constraints.FixTimeLevel = Z <= current_val + 1e-4;
        case 2
            current_val = sum(round(sol.x));
            prob.Constraints.FixPoliceLevel = sum(x_cut) <= current_val + 0.5;
        case 3
            current_val = sum(sol.w);
            prob.Constraints.FixRangeLevel = sum(w_free) <= current_val + 1e-4;
    end
    init_sol = sol; % 用于后续阶段继续热启动
    final_sol = sol;
end

%% 5. 结果解析
final_time = final_sol.Z;
final_police = sum(round(final_sol.x));
final_w = final_sol.w;
t_crim_val = final_sol.t_crim;

% 统计控制范围
num_controlled = sum(final_w > 0.5);
controlled_indices = find(final_w > 0.5);
total_nodes = length(nodes.id);
ratio = (num_controlled / total_nodes) * 100;

% 提取调度方案
y_val = round(final_sol.y);
[pid, nid] = find(y_val > 0.9);

% 排序
times_list = zeros(length(pid), 1);
for k = 1:length(pid)
    times_list(k) = T_pol(pid(k), nid(k));
end
[~, sort_idx] = sort(times_list);
pid = pid(sort_idx);
nid = nid(sort_idx);

% 生成调度表
Platform_Name = cell(length(pid), 1);
Target_Node = zeros(length(pid), 1);
Police_Time = zeros(length(pid), 1);
Suspect_Dynamic_Time = zeros(length(pid), 1);
Suspect_Static_Time = zeros(length(pid), 1);
Time_Gain = zeros(length(pid), 1);

for k = 1:length(pid)
    p_idx = pid(k);
    n_idx = nid(k);
    
    Platform_Name{k} = char(plat_names_raw(p_idx));
    Target_Node(k) = nodes.id(n_idx);
    Police_Time(k) = T_pol(p_idx, n_idx);
    Suspect_Dynamic_Time(k) = t_crim_val(n_idx);  % 动态时间
    Suspect_Static_Time(k) = d_crim_static(n_idx); % 静态时间
    Time_Gain(k) = Suspect_Dynamic_Time(k) - Suspect_Static_Time(k); % 阻断增益
end

dispatch_table = table(Platform_Name, Target_Node, Police_Time, ...
                       Suspect_Dynamic_Time, Suspect_Static_Time, Time_Gain);

% 重命名列
dispatch_table.Properties.VariableNames = {'平台名称', '封锁路口', '警到达_min', ...
                                           '罪动态_min', '罪静态_min', '阻断增益_min'};

% 封装结果
result.speed_kmh = suspect_speed * 60 / 1000;
result.speed_mmin = suspect_speed;
result.priority_order = priority_order;
result.total_time = final_time;
result.num_police = final_police;
result.num_controlled = num_controlled;
result.control_ratio = ratio;
result.dispatch_log = dispatch_table;
result.controlled_nodes = sort(nodes.id(controlled_indices));

result.exitflag = exitflag;
result.final_sol = final_sol;
result.src = crime_start_node;
end