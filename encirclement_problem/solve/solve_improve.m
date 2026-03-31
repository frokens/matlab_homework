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
nodes.id = node_table{:, 1} ;
nodes.x  = node_table{:, 2} ;
nodes.y  = node_table{:, 3} ;
all_nodes_str = string(nodes.id);

nodes.region_raw = node_table{:, 4}; 
    
num_nodes = length(nodes.id);

% 处理区域数据格式 (统一转为字符串)
nodes.region = string(nodes.region_raw);
nodes.region = strtrim(nodes.region); % 去除可能的空格

% 建立 ID -> 索引 的映射
nodeMap = containers.Map(string(nodes.id), 1:num_nodes);
% 建立 ID -> 区域 的映射 (用于快速查询)
nodeRegionMap = containers.Map(string(nodes.id), nodes.region);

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

% 获取各平台所属的区域
plat_regions = strings(num_plats, 1);
for k = 1:num_plats
    pid_str = plat_locs_str(k);
    if isKey(nodeRegionMap, pid_str)
        plat_regions(k) = nodeRegionMap(pid_str);
    else
        plat_regions(k) = "未知区域"; % 防止数据缺失报错
    end
end
disp('已加载平台区域信息。');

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

%% 3. 建立改进的 MILP 模型
disp('正在建立动态阻断 MILP 模型 (含区域限制)...');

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

% === 目标函数 ===
prob.Objective = Z + 0.01 * sum(x_cut);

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
% 3.1 物理不可达约束 (Inf时间)
idx_inf = find(isinf(T_pol));
if ~isempty(idx_inf)
    prob.Constraints.ImpossibleReach = y_assign(idx_inf) == 0;
end

% 3.2 区域限制：平台只能去自己区域的路口
cross_region_idx = [];
for k = 1:num_plats
    p_reg = plat_regions(k);
    % 找到所有区域不匹配的节点索引
    mismatch_nodes = find(nodes.region ~= p_reg);
    
    if ~isempty(mismatch_nodes)
        % 转换为线性索引以便批量添加约束
        % sub2ind(size(y), row_indices, col_indices)
        lin_idx = sub2ind([num_plats, num_nodes], ...
            repmat(k, length(mismatch_nodes), 1), ...
            mismatch_nodes);
        cross_region_idx = [cross_region_idx; lin_idx];
    end
end
% 强制这些 y 为 0
if ~isempty(cross_region_idx)
    prob.Constraints.RegionRestrict = y_assign(cross_region_idx) == 0;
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

%% 4. 求解
disp('开始求解 (IntLinProg)...');
options = optimoptions('intlinprog', 'Display', 'iter', ...
    'MaxTime', 1200, ... 
    'RelativeGapTolerance', 1e-3); 

try
    [sol_struct, fval, exitflag] = solve(prob, 'Options', options);
catch ME
    disp('求解器报错，请检查M值是否过大导致数值问题，或内存不足。');
    rethrow(ME);
end

%% 5. 结果解析
if exitflag > 0
    best_time = sol_struct.Z;
    best_police_count = sum(round(sol_struct.x));
    d_val = sol_struct.d;
    x_val = sol_struct.x;
    controlled_indices = find(d_val > 0.5 & x_val < 0.5);
    num_controlled = length(controlled_indices);
    
    fprintf('\n================ 动态模型(区域限制版) 结果 ================\n');
    fprintf('最优围捕时间 (Min-Max): %.4f 分钟\n', best_time);
    fprintf('所需警力数量: %d 人\n', best_police_count);
    fprintf('实际被嫌疑人控制节点数量: %d 个\n', num_controlled);
    
    % 提取数据
    y_val = round(sol_struct.y);
    t_crim_val = sol_struct.t_crim;
    d_static_val = d_crim_static;
    
    [pid, nid] = find(y_val > 0.9);
    
    % 排序输出
    times = zeros(length(pid), 1);
    for k = 1:length(pid)
        times(k) = T_pol(pid(k), nid(k));
    end
    [~, sort_idx] = sort(times);
    pid = pid(sort_idx); nid = nid(sort_idx);
    
    fprintf('\n%-8s | %-8s | %-10s | %-10s | %-10s | %-6s\n', ...
        '平台', '路口ID', '警到达时间', '罪(动态)时间', '罪(静态)时间', '状态');
    fprintf('%s\n', repmat('-', 1, 80));
    
    for k = 1:length(pid)
        p_idx = pid(k);
        n_idx = nid(k);
        
        p_name = plat_table{p_idx, 1};
        node_id = nodes.id(n_idx);
        
        t_p = T_pol(p_idx, n_idx);
        t_c_dyn = t_crim_val(n_idx);
        t_c_sta = d_static_val(n_idx);
        
        status = 'OK';
        if t_p > t_c_dyn + 1e-4; status = 'FAIL'; end
        
        % 计算延迟增益
        gain = t_c_dyn - t_c_sta;
        node_reg = nodes.region(n_idx);
        
        fprintf('%-10s | %-10s | %6.2f min   | %6.2f min   | %6.2f min   | %s (+%.1f)\n', ...
            string(p_name), string(node_id)+ " (" + string(node_reg) + ")", t_p, t_c_dyn, t_c_sta, status, gain);
    end
    fprintf('(注: 最后一列括号内为封锁导致的罪犯滞后时间)\n');
    
else
    fprintf('求解失败或未找到整数解。ExitFlag: %d\n', exitflag);
end