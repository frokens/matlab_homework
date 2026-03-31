if ~exist('crime_start_node', 'var')
    clear; clc; warning off;
else
    clc; warning off;
end

%% 1. 数据读取与预处理
disp('正在读取数据...');
filename = 'document//cumcm2011B附件2_全市六区交通网路和平台设置的数据表.xls';
% filename = '测试.xls';

scale_mm_to_m = 100; 

% --- 读取节点 ---
node_table = readtable(filename, 'Sheet', '全市交通路口节点数据');
nodes.id = node_table{:, 1};
nodes.x  = node_table{:, 2};
nodes.y  = node_table{:, 3};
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
        weights(i) = dist_mm * scale_mm_to_m; % 米
    else
        weights(i) = Inf; 
    end
end

% 速度设置
Speed_Pol = 1000;   % m/min
Speed_Crim = 1000;  % m/min
edge_times = weights / Speed_Crim; % 边的通行时间

% 构建图对象
G = digraph(string(u_all), string(v_all), edge_times, all_nodes_str);

% --- 读取平台与出口 ---
plat_table = readtable(filename, 'Sheet', '全市交巡警平台');
plat_locs_str = string(plat_table{:, 2});
num_plats = length(plat_locs_str);

exit_table = readtable(filename, 'Sheet', '全市区出入口的位置');
exit_nodes_str = string(exit_table{:, 2});
exit_indices = findnode(G, exit_nodes_str); exit_indices = exit_indices(exit_indices > 0);

if ~exist('crime_start_node', 'var')
    crime_start_node = "32"; 
end
src_idx = findnode(G, crime_start_node);

%% 2. 预计算: 警察时间矩阵 & 罪犯静态最短路
disp('正在进行预计算...');

% 2.1 警察到达时间矩阵 (包含3分钟延迟)
T_pol = zeros(num_plats, num_nodes);

% 计算速度比率，用于修正时间
ratio = Speed_Crim / Speed_Pol; 

for k = 1:num_plats
    p_node = plat_locs_str(k);
    if findnode(G, p_node) > 0
        % d_graph 是基于罪犯速度计算出的通行时间
        d_graph = distances(G, p_node); 
        
        % T_pol = Dist / V_pol = (Dist / V_crim) * (V_crim / V_pol)
        actual_travel_time = d_graph * ratio;
        
        T_pol(k, :) = 3 + actual_travel_time(:)'; 
    else
        T_pol(k, :) = Inf;
    end
end

% 2.2 计算罪犯在未封锁情况下的最短时间 (作为变量下界)
d_crim_static = distances(G, crime_start_node);
d_crim_static = d_crim_static(:); % 确保是列向量
d_crim_static(isinf(d_crim_static)) = 99999; 

% 3. 建立改进的 MILP 模型
disp('正在建立动态阻断 MILP 模型...');

prob = optimproblem('ObjectiveSense', 'minimize');

% === 变量定义 ===
% x: 节点是否封锁 (0/1)
x_cut = optimvar('x', num_nodes, 'Type', 'integer', 'LowerBound', 0, 'UpperBound', 1);

% y: 平台p是否去节点i (0/1)
y_assign = optimvar('y', num_plats, num_nodes, 'Type', 'integer', 'LowerBound', 0, 'UpperBound', 1);

% d: 节点势能 (割集用, 0-1 continuous)
d_pot = optimvar('d', num_nodes, 'Type', 'continuous', 'LowerBound', 0, 'UpperBound', 1);

% t_crim: 罪犯到达各节点的时间
% 设置 下界为静态最短时间，确保合理性
t_crim = optimvar('t_crim', num_nodes, 'Type', 'continuous', 'LowerBound', d_crim_static);

% Z: 最晚到达时间
Z = optimvar('Z', 1, 'Type', 'continuous', 'LowerBound', 0);

% w_free: 辅助变量，用于统计纯自由区域 (d=1 且 x=0)
% 这是一个连续变量，范围 [0, 1]，由 d 和 x 约束
w_free = optimvar('w', num_nodes, 'Type', 'continuous', 'LowerBound', 0, 'UpperBound', 1);

% === 约束条件 ===

M_time = 20000; % Big-M

% 1. 罪犯时间传播约束 (Dynamic Propagation)
[s_idx, t_idx] = findedge(G); 
w_edges = G.Edges.Weight;
% t_v <= t_u + w + M*x_u
prob.Constraints.TimeProp = t_crim(t_idx) <= t_crim(s_idx) + w_edges + M_time * x_cut(s_idx);

% 2. 罪犯初始时间
prob.Constraints.StartTime = t_crim(src_idx) == 0;

% 3. 动态拦截可行性 (Dynamic Feasibility) 
idx_inf = find(isinf(T_pol));
if ~isempty(idx_inf)
    prob.Constraints.ImpossibleReach = y_assign(idx_inf) == 0;
end

% --- 处理物理可达的情况 (动态时间约束) ---
% 仅对 T_pol < Inf 的部分建立约束: t_crim(i) >= T_pol(p,i) - M*(1 - y(p,i))
[p_valid, i_valid] = find(~isinf(T_pol));
T_vals = T_pol(sub2ind(size(T_pol), p_valid, i_valid));

% 构建线性不等式
% 变形逻辑: 
% if y=1 -> t_crim >= T_pol (必须比罪犯快)
% if y=0 -> t_crim >= T_pol - M (恒成立，无约束)
lhs = t_crim(i_valid) - M_time * (1 - y_assign(sub2ind(size(y_assign), p_valid, i_valid))); 
rhs = T_vals; % 保持直接比较

% t_crim(i) + M * (1 - y(p,i)) >= T_pol(p,i)
prob.Constraints.DynamicIntercept = ...
    t_crim(i_valid) + M_time * (1 - y_assign(sub2ind(size(y_assign), p_valid, i_valid))) >= T_vals;

% 4. 割集势能约束
prob.Constraints.DirCut = d_pot(s_idx) - d_pot(t_idx) <= x_cut(s_idx);
prob.Constraints.SourcePot = d_pot(src_idx) == 1;
prob.Constraints.ExitPot   = d_pot(exit_indices) == 0;

% 5. 资源匹配与互斥
prob.Constraints.MatchLink = x_cut == sum(y_assign, 1)';
prob.Constraints.OnePolice = sum(y_assign, 2) <= 1;

% 6. Min-Max 目标约束 (仅针对有效路径)
% y(p,i) * T_pol(p,i) <= Z
prob.Constraints.TimeBound = ...
    y_assign(sub2ind(size(y_assign), p_valid, i_valid)) .* T_vals <= Z;


% 7. 自由区域定义约束
% 逻辑: w >= d - x. 
% 当 d=1, x=0 时, w>=1 -> w=1 (因为要最小化 w)
% 当 d=1, x=1 时, w>=0 -> w=0
% 当 d=0, x=1 时, w>=-1 -> w=0 (因为有 LowerBound=0)
prob.Constraints.FreeRangeCalc = w_free >= d_pot - x_cut;


%% 4. 多目标分层序列化求解
% =========================================================================
% 用户设置：在此处定义优化的优先顺序
priority_order = [1, 2, 3]; 
% =========================================================================

obj_names = ["最小化时间(Time)", "最小化警力(Police)", "最小化范围(Range)"];
fprintf('\n>>> 开始多目标分层优化，当前设定优先级顺序: \n');
fprintf('    %s -> %s -> %s\n', obj_names(priority_order(1)), ...
                                  obj_names(priority_order(2)), ...
                                  obj_names(priority_order(3)));

options = optimoptions('intlinprog', 'Display', 'off', 'MaxTime', 120, 'RelativeGapTolerance', 1e-3);

% 循环执行每一层优化
for step = 1:length(priority_order)
    obj_type = priority_order(step);
    fprintf('\n--- 步骤 %d/3: 正在优化目标 [%s] ---\n', step, obj_names(obj_type));
    
    % 1. 设置目标
    switch obj_type
        case 1 % Time (Z)
            prob.Objective = Z;
        case 2 % Police (sum x)
            prob.Objective = sum(x_cut);
        case 3 % Range (控制范围)
            prob.Objective = sum(w_free);
    end
    
    % 2. 求解
    try
        [sol, fval, exitflag] = solve(prob, 'Options', options);
    catch ME
        warning('求解器在第 %d 阶段报错，可能是约束冲突。', step);
        rethrow(ME);
    end
    
    if exitflag <= 0
        error('第 %d 阶段 (%s) 求解失败，无可行解。', step, obj_names(obj_type));
    end
    
    % 3. 锁定最优解 (Constraint Locking)
    switch obj_type
        case 1 % Lock Time
            current_val = sol.Z;
            fprintf('    得到最优时间: %.4f 分钟\n', current_val);
            % 添加约束: Z <= Z* + epsilon
            prob.Constraints.FixTimeLevel = Z <= current_val + 1e-4;
            
        case 2 % Lock Police
            current_val = sum(round(sol.x));
            fprintf('    得到最少警力: %d 人\n', current_val);
            % 添加约束: sum(x) <= N* + 0.5
            prob.Constraints.FixPoliceLevel = sum(x_cut) <= current_val + 0.5;
            
        case 3 % Lock Range
            current_val = sum(sol.w);
            fprintf('    得到最小范围势能和: %.4f\n', current_val);
            prob.Constraints.FixRangeLevel = sum(w_free) <= current_val + 1e-4;
    end
    
    final_sol = sol; % 保存每一步的结果
end

%% 5. 最终结果解析与展示
disp(' ');
disp('================ 最终优化方案详细报告 ================');

% 提取数值
final_time = final_sol.Z;
final_police = sum(round(final_sol.x));
final_d = final_sol.d;

% 统计控制范围 (d > 0.5 表示嫌疑人可达)
num_controlled = sum(final_sol.w > 0.5);
total_nodes = length(nodes.id);
ratio = (num_controlled / total_nodes) * 100;

% 动态输出指标
fprintf('优先级 1 [%s] 结果: %.4f\n', obj_names(priority_order(1)), evaluate_obj(priority_order(1), final_sol));
fprintf('优先级 2 [%s] 结果: %.4f\n', obj_names(priority_order(2)), evaluate_obj(priority_order(2), final_sol));
fprintf('优先级 3 [%s] 结果: %.4f\n', obj_names(priority_order(3)), evaluate_obj(priority_order(3), final_sol));
fprintf('------------------------------------------------------\n');
fprintf('最终指标汇总:\n');
fprintf('  > 围捕总时间: %.2f 分钟\n', final_time);
fprintf('  > 出动警力数: %d 人\n', final_police);
fprintf('  > 嫌疑人活动范围: %d 个路口 (占比 %.2f%%)\n', num_controlled, ratio);

% --- 提取详细调度 ---
y_val = round(final_sol.y);
t_crim_val = final_sol.t_crim;
d_static_val = d_crim_static;

[pid, nid] = find(y_val > 0.9);

% 排序
times_list = zeros(length(pid), 1);
for k = 1:length(pid)
    times_list(k) = T_pol(pid(k), nid(k));
end
[~, sort_idx] = sort(times_list);
pid = pid(sort_idx);
nid = nid(sort_idx);

fprintf('\n>>> 警力调度指令表 (按到达时间排序) <<<\n');
fprintf('%-8s | %-8s | %-8s | %-8s | %-8s | %-6s\n', ...
        '平台', '路口ID', '警到达时间', '罪(动态)时间', '罪(静态)时间', '增益');
fprintf('%s\n', repmat('-', 1, 75));

for k = 1:length(pid)
    p_idx = pid(k);
    n_idx = nid(k);
    
    p_name = plat_table{p_idx, 1};
    node_id = nodes.id(n_idx);
    
    t_p = T_pol(p_idx, n_idx);
    t_c_dyn = t_crim_val(n_idx); % 动态模型计算出的罪犯到达时间（受阻后）
    t_c_sta = d_static_val(n_idx); % 没有任何阻挡时的理论时间
    
    gain = t_c_dyn - t_c_sta; % 正值代表封锁迫使罪犯绕路或等待的时间
    node_reg = nodes.region(n_idx);
    
    fprintf('%-10s | %-10s | %6.2f min  | %6.2f min  | %6.2f min  | +%.1f\n', ...
            string(p_name), string(node_id) + " (" + string(node_reg) + ")", t_p, t_c_dyn, t_c_sta, gain);
end

if num_controlled < 50
    fprintf('\n>>> 嫌疑人被压缩后的活动路口ID: \n');
    fprintf('%d ', nodes.id(controlled_indices));
    fprintf('\n');
end

% 辅助函数
function val = evaluate_obj(type, sol)
    switch type
        case 1, val = sol.Z;
        case 2, val = sum(round(sol.x));
        case 3, val = sum(sol.d);
    end
end