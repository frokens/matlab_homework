%% 2011 CUMCM B - 专业级围堵方案可视化 (High-End Visualization)
clc; clear; close all;

% === 1. 数据加载 ===
filename = 'cumcm2011B附件2_全市六区交通网路和平台设置的数据表.xls';
scale_mm_to_m = 100; 

% 读取节点
node_table = readtable(filename, 'Sheet', '全市交通路口节点数据');
nodes.id = node_table{:, 1}; 
nodes.x  = node_table{:, 2};
nodes.y  = node_table{:, 3};
num_nodes = length(nodes.id);
nodeMap = containers.Map(string(nodes.id), 1:num_nodes);

% 读取路线
edge_table = readtable(filename, 'Sheet', '全市交通路口的路线');
u_raw = edge_table{:, 1}; v_raw = edge_table{:, 2};
u_str = string(u_raw); v_str = string(v_raw); all_nodes = string(nodes.id);
G = graph(u_str, v_str, [], all_nodes); % 基础图结构

% 读取出口
exit_table = readtable(filename, 'Sheet', '全市区出入口的位置');
exit_ids = string(exit_table{:, 2});

% === 2. 方案数据 ===
crime_start_id = "32";
% 最优解得出的17个封锁点及其对应平台和到达时间 (从solve.m输出)
blocked_ids = ["10", "16", "365", "231", "190", "234", ...
               "549", "562", "349", "558", "256", "368", ...
               "488", "273", "230", "267", "260"];

% 平台和时间数据 (与solve.m输出完全对应)
platform_names = ["A10", "A16", "D5", "C6", "C3", "C8", ...
                  "F7", "F6", "D2", "F1", "C17", "D1", ...
                  "F8", "C14", "C7", "C16", "C2"];
arrival_times = [3.00, 3.00, 3.51, 3.72, 4.05, 4.22, ...
                 4.84, 4.94, 4.98, 5.05, 5.32, 5.49, ...
                 5.55, 5.59, 5.66, 5.71, 5.87];

% 罪犯到达封锁点的时间 (从solve.m输出)
criminal_times = [6.19, 3.30, 31.17, 6.91, 11.43, 5.05, ...
                  10.72, 11.40, 22.89, 11.10, 17.23, 23.34, ...
                  8.62, 12.81, 7.81, 20.71, 23.39];

% === 3. 核心计算：划分“红区”与“灰区” ===
% 移除封锁点，计算连通分量
G_cut = rmnode(G, blocked_ids);

% 找到罪犯所在的连通分量 (Trapped Zone)
start_node_idx = findnode(G_cut, crime_start_id);
bins = conncomp(G_cut);
trap_bin = bins(start_node_idx);
temp_names = G_cut.Nodes.Name;
trapped_ids = temp_names(bins == trap_bin);

% 获取 Trapped Zone 的坐标用于生成区域
[trap_x, trap_y] = get_coord(trapped_ids, nodeMap, nodes);

% 获取 Blocked Points 的坐标
[blk_x, blk_y]   = get_coord(blocked_ids, nodeMap, nodes);

% 获取 Exits 坐标
[exit_x, exit_y] = get_coord(exit_ids, nodeMap, nodes);

% 获取 Start 坐标
[start_x, start_y] = get_coord(crime_start_id, nodeMap, nodes);

% === 4. 专业绘图 ===
figure('Name', '最优围堵方案', 'Color', 'w', 'Position', [50, 50, 1200, 1000]);
ax = axes;
hold on; axis equal; axis off; % 隐藏坐标轴，更像地图

% --- 图层 1: 全局背景路网 (淡蓝色，高对比度) ---
% 作用:提供地理环境上下文
plot(G, 'XData', nodes.x, 'YData', nodes.y, ...
    'NodeColor', [0.4 0.6 0.8], 'EdgeColor', [0.2 0.4 0.6], ...
    'NodeLabel', {}, 'LineWidth', 0.5, 'MarkerSize', 2);

% --- 图层 2: 罪犯活动区 (红色路网，高对比度) ---
% 作用:显示罪犯被困的实际路径
H_trap = subgraph(G, [trapped_ids; blocked_ids']); % 包含封锁点以便画出连接线
plot(H_trap, 'XData', nodes.x(findnode(G, H_trap.Nodes.Name)), ...
             'YData', nodes.y(findnode(G, H_trap.Nodes.Name)), ...
             'NodeLabel', {}, ...
             'EdgeColor', [0.8 0.1 0.1], ... % 深红色，高对比度
             'LineWidth', 0.5, ...
             'NodeColor', 'none', 'MarkerSize', 0.1);

% --- 图层 3: 区域填充 (红色背景，淡蓝色外边框) ---
% 作用：视觉上连接所有内部点，形成整体感
% 使用 boundary 函数，参数 0.5 可以较好地贴合边缘，既不完全凸包也不过于破碎
all_x = [trap_x; blk_x];
all_y = [trap_y; blk_y];
b_idx = boundary(all_x, all_y, 0.5); 
fill(all_x(b_idx), all_y(b_idx), ...
     [1 0 0], 'FaceAlpha', 0.15, 'EdgeColor', [0.3 0.6 0.9], 'LineStyle', '-', 'LineWidth', 2);

% --- 图层 4: 关键节点 (高质量图标) ---

% 4.1 出口 (黑色实心方块)
h_exit = plot(exit_x, exit_y, 's', ...
    'MarkerEdgeColor', 'w', 'LineWidth', 1, ... % 白边增加对比度
    'MarkerFaceColor', 'k', 'MarkerSize', 8);

% 4.2 封锁点 (绿色实心五角星) - 无边框
h_block = plot(blk_x, blk_y, 'p', ...
    'MarkerEdgeColor', 'none', ... % 无边框
    'MarkerFaceColor', [0 0.8 0], 'MarkerSize', 10);  % 绿色填充，缩小尺寸

% 4.2.1 标注封锁点的平台、警察到达时间和罪犯到达时间
for i = 1:length(blocked_ids)
    label_text = sprintf('%s\n警:%.1fm\n犯:%.1fm', platform_names(i), arrival_times(i), criminal_times(i));
    text(blk_x(i)+3, blk_y(i)+3, label_text, ...
        'Color', [0 0.5 0], 'FontSize', 7, 'FontWeight', 'bold', ...
        'BackgroundColor', [1 1 1 0.8], 'EdgeColor', [0 0.6 0], ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
end

% 4.3 罪犯起点 (红色实心圆 + 靶心效果)
plot(start_x, start_y, 'o', 'MarkerFaceColor', 'r', 'MarkerEdgeColor', 'none', 'MarkerSize', 6);
h_start = plot(start_x, start_y, 'o', 'MarkerFaceColor', 'none', 'MarkerEdgeColor', 'r', 'LineWidth', 2, 'MarkerSize', 12);

% --- 5. 标注与修饰 ---

% 标题
title({'2011 CUMCM B - 全市交通围堵最优方案'; ...
       '\color[rgb]{0.5,0.5,0.5}\fontsize{10}红色区域：罪犯被困区 | 绿色节点：17个封锁路口 | 黑色方块：安全出口'}, ...
       'Interpreter', 'tex', 'FontSize', 16, 'FontWeight', 'bold');

% 图例 
lgd = legend([h_start, h_block, h_exit], ...
    {'罪犯起始点 (Start)', '警察封锁点 (Police)', '市区出口 (Exit)'}, ...
    'Location', 'northeast', 'FontSize', 12);
lgd.Title.String = '图例说明';

% 标注部分关键 ID (防止过乱，只标封锁点)
% text(blk_x, blk_y+5, " " + blocked_ids', 'Color', [0 0.5 0], 'FontSize', 9, 'FontWeight', 'bold');

% 添加比例尺说明 (手动)
text(min(nodes.x)+20, min(nodes.y)+20, '比例尺: 1mm = 100m', 'FontSize', 10, 'BackgroundColor', 'w', 'EdgeColor', 'k');

hold off;

% --- 辅助函数 ---
function [x, y] = get_coord(id_list, nodeMap, nodes)
    indices = zeros(length(id_list), 1);
    for i = 1:length(id_list)
        key = string(id_list(i));  % 确保转换为 string 类型
        if isKey(nodeMap, key)
            indices(i) = nodeMap(key);
        end
    end
    indices = indices(indices > 0);
    x = nodes.x(indices);
    y = nodes.y(indices);
end