function check_feasibility(result, filename)
% 检查多目标调度结果的可行性
% result: solve_multi_obj_function 或 solve_dynamic_multi_obj_function 的输出结构体
% filename: 数据文件路径

% 1. 读取数据
node_table = readtable(filename, 'Sheet', '全市交通路口节点数据');
nodes.id = node_table{:, 1};
nodes.x  = node_table{:, 2};
nodes.y  = node_table{:, 3};
nodes.region_raw = node_table{:, 4};
nodes.region = string(nodes.region_raw);
nodes.region = strtrim(nodes.region);
num_nodes = length(nodes.id);
nodeMap = containers.Map(nodes.id, 1:num_nodes);

edge_table = readtable(filename, 'Sheet', '全市交通路口的路线');
u_raw = edge_table{:, 1}; v_raw = edge_table{:, 2};
u_all = [u_raw; v_raw]; v_all = [v_raw; u_raw];
weights = zeros(length(u_all), 1);
for i = 1:length(u_all)
    idx1 = nodeMap(u_all(i)); idx2 = nodeMap(v_all(i));
    weights(i) = sqrt((nodes.x(idx1)-nodes.x(idx2))^2 + (nodes.y(idx1)-nodes.y(idx2))^2) * 100;
end
G = digraph(u_all, v_all, weights, string(nodes.id));

plat_table = readtable(filename, 'Sheet', '全市交巡警平台');
plat_names = plat_table{:, 1};
plat_locs = plat_table{:, 2};
num_plats = length(plat_locs);
plat_regions = strings(num_plats, 1);
for i = 1:num_plats
    idx = nodeMap(plat_locs(i));
    plat_regions(i) = nodes.region(idx);
end

try
    exit_table = readtable(filename, 'Sheet', '全市出入市区的路口');
    exit_nodes = exit_table{:, 2};
catch
    exit_nodes = [151; 153; 177; 202; 203; 264; 317; 325; 328; 332];
end
exit_indices = zeros(length(exit_nodes), 1);
for i = 1:length(exit_nodes)
    exit_indices(i) = nodeMap(exit_nodes(i));
end

% 2. 计算警察到达时间矩阵（仅辖区）
Speed_Pol = 1000; % m/min
T_pol = inf(num_plats, num_nodes);
for k = 1:num_plats
    p_idx = nodeMap(plat_locs(k));
    dists = distances(G, string(nodes.id(p_idx)));
    region_mask = nodes.region == plat_regions(k);
    T_pol(k, region_mask) = 3 + dists(region_mask)' / Speed_Pol;
end

% 3. 嫌疑犯静态最短路
src_id = result.src;
src_idx = nodeMap(src_id);
Speed_Crim = result.speed_mmin;
d_crim_static = distances(G, string(nodes.id(src_idx))) / Speed_Crim;

% 4. 检验1：平台只能派警力到自己辖区
assign = result.dispatch_log;
if ismember('平台名称', assign.Properties.VariableNames)
    plat_col = assign.("平台名称");
    node_col = assign.("封锁路口");
else
    error('调度表缺少平台名称或封锁路口');
end
for i = 1:height(assign)
    plat_idx = find(strcmp(plat_names, plat_col{i}));
    node_idx = nodeMap(node_col(i));
    if nodes.region(node_idx) ~= plat_regions(plat_idx)
        error('平台%s调度到非辖区路口%d', plat_col{i}, node_col(i));
    end
end

% 5. 检验2：静态时间=动态时间的调度，警察到达时间<嫌疑犯到达时间
if ismember('罪动态_min', assign.Properties.VariableNames) && ismember('罪静态_min', assign.Properties.VariableNames)
    for i = 1:height(assign)
        if abs(assign.("罪动态_min")(i) - assign.("罪静态_min")(i)) < 1e-4
            plat_idx = find(strcmp(plat_names, plat_col{i}));
            node_idx = nodeMap(node_col(i));
            t_pol = T_pol(plat_idx, node_idx);
            t_crim = d_crim_static(node_idx);
            if t_pol >= t_crim
                error('警力调度到%d时，警察到达时间%.2f >= 嫌疑犯%.2f', node_col(i), t_pol, t_crim);
            end
        end
    end
end

% 6. 检验3：堵住这些路口后，剩余调度警察到达时间<嫌疑犯新最短路
blocked_nodes = node_col(abs(assign.("罪动态_min") - assign.("罪静态_min")) < 1e-4);
G2 = rmnode(G, string(blocked_nodes));
d_crim_new = distances(G2, string(nodes.id(src_idx)));
for i = 1:height(assign)
    if abs(assign.("罪动态_min")(i) - assign.("罪静态_min")(i)) >= 1e-4
        plat_idx = find(strcmp(plat_names, plat_col{i}));
        node_id = node_col(i);
        if ismember(node_id, blocked_nodes)
            continue;
        end
        if ~ismember(string(node_id), G2.Nodes.Name)
            continue;
        end
        node_idx = find(strcmp(G2.Nodes.Name, string(node_id)));
        t_pol = T_pol(plat_idx, nodeMap(node_id));
        t_crim = d_crim_new(node_idx) / Speed_Crim;
        if t_pol >= t_crim
            error('堵住后警力调度到%d时，警察到达时间%.2f >= 嫌疑犯%.2f', node_id, t_pol, t_crim);
        end
    end
end

% 7. 检验4：所有调度后嫌疑犯能否到达市出口
G3 = rmnode(G, string(node_col));
crim_reachable = false;
for i = 1:length(exit_nodes)
    if ismember(string(exit_nodes(i)), G3.Nodes.Name)
        d = distances(G3, string(nodes.id(src_idx)), string(exit_nodes(i)));
        if isfinite(d)
            crim_reachable = true;
            break;
        end
    end
end
if crim_reachable
    error('嫌疑犯仍可到达市出口');
end

disp('所有可行性检验通过！');
end
