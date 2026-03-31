if ~exist('crime_start_node', 'var')
    clear; clc; warning off;
else
    clc; warning off;
end

%% 1. 数据读取与预处理
disp('正在读取数据...');
filename = 'document//cumcm2011B附件2_全市六区交通网路和平台设置的数据表.xls';

% 比例尺修正: 1mm(图) = 100m(实)
scale_mm_to_m = 100; 

% --- 读取节点 ---
try
    node_table = readtable(filename, 'Sheet', '全市交通路口节点数据');
    nodes.id = node_table{:, 1}; 
    nodes.x  = node_table{:, 2};
    nodes.y  = node_table{:, 3};
    num_nodes = length(nodes.id);
    nodeMap = containers.Map(string(nodes.id), 1:num_nodes);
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
    edges.u = string(u_all); edges.v = string(v_all); edges.w = weights;
catch ME
    error('读取路线失败: %s', ME.message);
end

% --- 读取平台与出口 ---
plat_table = readtable(filename, 'Sheet', '全市交巡警平台');
plat_locs_str = string(plat_table{:, 2});
num_plats = length(plat_locs_str);

plat_regions = strings(num_plats, 1);
for k = 1:num_plats
    if isKey(nodeRegionMap, plat_locs_str(k))
        plat_regions(k) = nodeRegionMap(plat_locs_str(k));
    else
        plat_regions(k) = "Unknown"; % 防御性编程
    end
end

exit_table = readtable(filename, 'Sheet', '全市区出入口的位置');
exit_nodes_str = string(exit_table{:, 2});

%% 2. 图构建与时间矩阵计算
disp('构建网络及计算最短路...');

Speed_Pol = 1000;   % m/min
Speed_Crim = 1000;  % m/min (保持和你原代码一致，可自行修改)

edge_times = edges.w / Speed_Crim;
all_nodes_str = string(nodes.id);
G = digraph(edges.u, edges.v, edge_times, all_nodes_str);

% 2.1 罪犯时间
if ~exist('crime_start_node', 'var')
    crime_start_node = "32"; 
end
d_crim = distances(G, crime_start_node); 
T_crim = d_crim(:)'; % 1xN

% 2.2 警察时间矩阵
T_pol = zeros(num_plats, num_nodes);
ratio = Speed_Crim / Speed_Pol; 

for k = 1:num_plats
    p_node = plat_locs_str(k);
    if findnode(G, p_node) > 0
        d_graph = distances(G, p_node); 
        actual_travel_time = d_graph * ratio;
        T_pol(k, :) = 3 + actual_travel_time(:)'; 
    else
        T_pol(k, :) = Inf;
    end
end

exit_indices = findnode(G, exit_nodes_str); exit_indices = exit_indices(exit_indices > 0);
src_idx = findnode(G, crime_start_node);

%% 3. 建立基础 MILP 模型
disp('正在建立基础约束...');

% 预处理可行性
T_crim_mat = repmat(T_crim, num_plats, 1);
TimeFeasible = (T_pol <= T_crim_mat) & (~isinf(T_pol));

RegionFeasible = false(num_plats, num_nodes);
for k = 1:num_plats
    p_reg = plat_regions(k);
    % 找到所有属于该区域的节点索引
    % nodes.region 是一个 string 数组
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
[u_idx, v_idx] = find(A);
prob.Constraints.DirCut = d_pot(u_idx) - d_pot(v_idx) <= x_cut(u_idx);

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

% [新增] C7. 自由区域定义约束
% 逻辑: w >= d - x. 
% 当 d=1, x=0 时, w>=1 -> w=1 (因为要最小化)
% 当 d=1, x=1 时, w>=0 -> w=0
% 当 d=0, x=1 时, w>=-1 -> w=0 (因为有 LowerBound=0)
prob.Constraints.FreeRangeCalc = w_free >= d_pot - x_cut;

%% 4. 【核心修改】通用分层序列化求解 (Generic Lexicographic Optimization)
% =========================================================================
% 用户设置：在此处定义优化的优先顺序
% 1 = 最小化时间 (Time)
% 2 = 最小化警力数量 (Police Count)
% 3 = 最小化嫌疑人活动范围 (Control Range)
% 例如: [1, 2, 3] 是原题顺序; [2, 1, 3] 先最少人，再最快时间...
priority_order = [3, 2, 1]; 
% =========================================================================

obj_names = ["最小化时间(Time)", "最小化警力(Police)", "最小化范围(Range)"];
fprintf('\n>>> 开始多目标分层优化，当前设定优先级顺序: \n');
fprintf('    %s -> %s -> %s\n', obj_names(priority_order(1)), ...
                                  obj_names(priority_order(2)), ...
                                  obj_names(priority_order(3)));

options = optimoptions('intlinprog', 'Display', 'off', 'MaxTime', 30, 'RelativeGapTolerance', 1e-4);

% 循环执行每一层优化
for step = 1:length(priority_order)
    obj_type = priority_order(step);
    fprintf('\n--- 步骤 %d/3: 正在优化目标 [%s] ---\n', step, obj_names(obj_type));
    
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
    
    % 3. 锁定当前层最优解 (添加约束)，供下一层使用
    switch obj_type
        case 1 % Time -> 锁定 Z
            current_val = sol.Z;
            fprintf('    得到最优时间: %.4f 分钟\n', current_val);
            % 允许 1e-4 的浮点误差
            prob.Constraints.FixTime = Z <= current_val + 1e-4;
            
        case 2 % Police -> 锁定 sum(x)
            current_val = sum(round(sol.x));
            fprintf('    得到最少警力: %d 人\n', current_val);
            % 整数约束，允许 0.5 的余量防止数值误差
            prob.Constraints.FixPolice = sum(x_cut) <= current_val + 0.5;
            
        case 3 % Range -> 锁定 sum(d)
            current_val = sum(sol.w);
            fprintf('    得到最小范围势能和: %.4f\n', current_val);
            % 锁定范围
            prob.Constraints.FixRange = sum(w_free) <= current_val + 1e-4;
    end
    
    % 保存每一轮的解，防止最后一步求解不稳定时无结果可用
    final_sol = sol;
end

%% 5. 最终结果解析与展示
disp(' ');
disp('================ 最终优化方案详细报告 ================');

% 提取数值结果
final_time = final_sol.Z;
final_police = sum(round(final_sol.x));
final_d = final_sol.d;

% 统计控制范围
num_controlled = sum(final_sol.w > 0.5);
total_nodes = length(nodes.id);
ratio = (num_controlled / total_nodes) * 100;

% 动态输出结果（根据优先级顺序）
fprintf('优先级 1 [%s] 结果: %.4f\n', obj_names(priority_order(1)), evaluate_obj(priority_order(1), final_sol));
fprintf('优先级 2 [%s] 结果: %.4f\n', obj_names(priority_order(2)), evaluate_obj(priority_order(2), final_sol));
fprintf('优先级 3 [%s] 结果: %.4f\n', obj_names(priority_order(3)), evaluate_obj(priority_order(3), final_sol));
fprintf('------------------------------------------------------\n');
fprintf('最终指标汇总:\n');
fprintf('  > 围捕总时间: %.2f 分钟\n', final_time);
fprintf('  > 出动警力数: %d 人\n', final_police);
fprintf('  > 嫌疑人活动路口数: %d (占比 %.2f%%)\n', num_controlled, ratio);

% --- 提取具体调度方案 ---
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

fprintf('\n>>> 警力调度指令表 (按到达时间排序) <<<\n');
fprintf('%-12s | %-10s | %-12s | %-12s\n', '出发平台', '封锁路口ID', '警到达时间', '罪到达时间');
fprintf('%s\n', repmat('-', 1, 60));

for k = 1:length(pid)
    p_name = plat_table{pid(k), 1};
    node_id = nodes.id(nid(k));
    t_p = T_pol(pid(k), nid(k));
    t_c = T_crim(nid(k));
    
    % 检查拦截是否有效 (警时间 <= 罪时间)
    status_mark = '';
    if t_p > t_c + 1e-4
         % 理论上约束限制了这种情况，但为了Debug显示出来
         status_mark = '(超时!)';
    end
    node_reg = nodes.region(nid(k));
    
    fprintf('%-12s | %-10s | %6.2f min | %6.2f min %s\n', ...
        string(p_name), string(node_id) + " (" + string(node_reg) + ")", t_p, t_c, status_mark);
end

% 如果范围很小，打印具体被包围的路口
if num_controlled < 100 && num_controlled > 0
    fprintf('\n>>> 嫌疑人当前被压缩的活动路口ID: \n');
    disp(nodes.id(controlled_indices)');
elseif num_controlled == 0
    fprintf('\n>>> 异常：嫌疑人活动范围为 0 (完全被封锁在起点或数据异常)\n');
end

% -------------------------------------------------------------------------
% 辅助函数: 用于提取不同目标的值
function val = evaluate_obj(type, sol)
    switch type
        case 1, val = sol.Z;
        case 2, val = sum(round(sol.x));
        case 3, val = sum(sol.d);
    end
end