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

% --- 1.1 读取节点 ---
try
    node_table = readtable(filename, 'Sheet', '全市交通路口节点数据');
    nodes.id = node_table{:, 1}; 
    nodes.x  = node_table{:, 2};
    nodes.y  = node_table{:, 3};
catch ME
    error('读取节点失败: %s', ME.message);
end

% --- 1.2 读取边并构建双向图 ---
try
    edge_table = readtable(filename, 'Sheet', '全市交通路口的路线');
    u_raw = edge_table{:, 1};
    v_raw = edge_table{:, 2};

    nodes.region_raw = node_table{:, 4}; 
    
    num_nodes = length(nodes.id);
    
    % 处理区域数据格式 (统一转为字符串)
    nodes.region = string(nodes.region_raw);
    nodes.region = strtrim(nodes.region); % 去除可能的空格
    
    % 建立 ID -> 索引 的映射
    nodeMap = containers.Map(string(nodes.id), 1:num_nodes);
    % 建立 ID -> 区域 的映射 (用于快速查询)
    nodeRegionMap = containers.Map(string(nodes.id), nodes.region);
    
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
    edges.u = string(u_all); edges.v = string(v_all); edges.w = weights;
catch ME
    error('读取路线失败: %s', ME.message);
end

% --- 1.3 读取平台与出口 ---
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

Speed_Pol = 1000;   % 1000 m/min (60km/h)
Speed_Crim = 1000;  % 1000 m/min (60km/h)

edge_times = edges.w / Speed_Crim;
all_nodes_str = string(nodes.id);
G = digraph(edges.u, edges.v, edge_times, all_nodes_str);

% 2.1 罪犯时间
if ~exist('crime_start_node', 'var')
    crime_start_node = "32"; 
end
d_crim = distances(G, crime_start_node); 
T_crim = d_crim(:)'; % 1xN

% 2.2 警察时间矩阵 (包含3分钟延迟)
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

% 索引准备
exit_indices = findnode(G, exit_nodes_str); exit_indices = exit_indices(exit_indices > 0);
src_idx = findnode(G, crime_start_node);

%% 3. 建立 MILP 模型一次求解
disp('正在建立并求解 MILP 模型 (最小化最大时间)...');

% 3.1 预处理可行性 (Police must be faster than Criminal)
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

% 3.2 建立问题
prob = optimproblem('ObjectiveSense', 'minimize');

% === 变量定义 ===
% x: 节点是否封锁 (0/1)
x_cut = optimvar('x', num_nodes, 'Type', 'integer', 'LowerBound', 0, 'UpperBound', 1);
% y: 平台p是否去节点i (0/1)
y_assign = optimvar('y', num_plats, num_nodes, 'Type', 'integer', 'LowerBound', 0, 'UpperBound', 1);
% d: 节点势能 (0-1 continuous)
d_pot = optimvar('d', num_nodes, 'Type', 'continuous', 'LowerBound', 0, 'UpperBound', 1);
% Z: 最晚到达时间 (Continuous, >=0) ---【这是新的核心变量】
Z = optimvar('Z', 1, 'Type', 'continuous', 'LowerBound', 0);

% === 目标函数 ===
% 首要目标: 最小化 Z (时间)
% 次要目标: 最小化 x (警力)
% 权重解释: 0.01 * sum(x) 意味着如果能少用 1 个警察，我们愿意牺牲 0.01 分钟的时间。
% 这可以避免求解器为了微不足道的时间优化而动用大量警力。
prob.Objective = Z;

% === 约束条件 ===

% C1. 割集势能约束 (d_u - d_v <= x_u)
A = adjacency(G);
[u_idx, v_idx] = find(A);
prob.Constraints.DirCut = d_pot(u_idx) - d_pot(v_idx) <= x_cut(u_idx);

% C2. 边界条件
prob.Constraints.SourcePot = d_pot(src_idx) == 1;
prob.Constraints.ExitPot   = d_pot(exit_indices) == 0;

% C3. 资源匹配 (x_i == sum(y_pi))
prob.Constraints.MatchLink = x_cut == sum(y_assign, 1)';

% C4. 警力限制 (每个平台最多派1人)
prob.Constraints.OnePolice = sum(y_assign, 2) <= 1;

% C5. 物理可行性 (如果跑不过罪犯，则 y 必须为 0)
% 直接利用索引置 0，减少变量规模的影响
infeasible_idx = find(~IsValid);
prob.Constraints.Feasibility = y_assign(infeasible_idx) == 0;

% C6. 时间定义约束 (Min-Max Link)
% 对于所有有效的分配，耗时必须小于 Z:  y_pi * T_pol(p,i) <= Z
% 为了代码效率，我们只对 IsValid 的元素建立约束
[valid_p, valid_i] = find(IsValid);
% constraint: y(p,i) * T(p,i) - Z <= 0
coeffs = T_pol(IsValid); % 取出有效的时间值
prob.Constraints.TimeBound = y_assign(sub2ind(size(y_assign), valid_p, valid_i)) .* coeffs <= Z;

% 3.3 求解
disp('开始求解 (IntLinProg)...');
options = optimoptions('intlinprog', 'Display', 'iter', 'MaxTime', 60, 'RelativeGapTolerance', 1e-4);
[sol_struct, fval, exitflag] = solve(prob, 'Options', options);

%% 4. 结果解析
fprintf('\n================ 优化结果 ================\n');
if exitflag > 0
    best_time = sol_struct.Z;
    best_police_count = sum(round(sol_struct.x));
    d_val = sol_struct.d;
    x_val = sol_struct.x;
    controlled_indices = find(d_val > 0.5 & x_val < 0.5);
    num_controlled = length(controlled_indices);
    
    
    fprintf('\n================ 静态模型(单目标) 结果 ================\n');
    fprintf('最优围捕时间 (Min-Max): %.4f 分钟\n', best_time);
    fprintf('所需警力数量: %d 人\n', best_police_count);
    fprintf('实际被嫌疑人控制节点数量: %d 个\n', num_controlled);
    
    % 提取调度方案
    y_val = round(sol_struct.y);
    [pid, nid] = find(y_val > 0.9);
    
    % 按到达时间排序输出
    times = zeros(length(pid), 1);
    for k = 1:length(pid)
        times(k) = T_pol(pid(k), nid(k));
    end
    [~, sort_idx] = sort(times);
    pid = pid(sort_idx);
    nid = nid(sort_idx);
    
    fprintf('\n具体的警力调度方案 (按到达时间排序):\n');
    fprintf('%-8s -> %-8s \t %-13s \t %-13s\n', '平台', '路口ID', '警察到达时间', '罪犯到达时间');
    fprintf('----------------------------------------------------------------------\n');
    for k = 1:length(pid)
        p_name = plat_table{pid(k), 1};
        node_id = G.Nodes.Name{nid(k)};
        t_p = T_pol(pid(k), nid(k));
        t_c = T_crim(nid(k));
        node_reg = nodes.region(nid(k));
        fprintf('%-10s -> %-10s \t %.2f min \t\t %.2f min\n', ...
            string(p_name), string(node_id)+" ("+string(node_reg)+")", t_p, t_c);
    end
else
    fprintf('求解失败或不可行。可能是所有出口都无法被拦截。\n');
end