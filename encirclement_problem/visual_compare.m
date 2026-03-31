%% 2011 CUMCM B - 静态 vs 动态模型对比可视化
% 核心主题: 展示封锁如何迫使罪犯绕路，动态模型如何利用这一效应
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
G = graph(u_str, v_str, [], all_nodes);

% 读取出口
exit_table = readtable(filename, 'Sheet', '全市区出入口的位置');
exit_ids = string(exit_table{:, 2});

% === 2. 方案数据 ===
crime_start_id = "1";  % 起始节点

% --- 静态模型结果 (20人, 19.65分钟) ---
static_blocked_ids = ["11", "12", "167", "178", "182", "196", "22", "184", ...
                      "274", "276", "568", "511", "211", "457", "571", ...
                      "349", "369", "378", "540", "261"];
static_platforms = ["A11", "A12", "C2", "C13", "C17", "C10", "A13", "C11", ...
                    "C14", "C5", "F6", "F9", "C9", "E1", "F11", ...
                    "D7", "D2", "E8", "F4", "C1"];
static_arrival_times = [10.00, 10.00, 10.00, 10.00, 10.00, 11.17, 11.81, 12.82, ...
                        12.97, 13.32, 13.86, 14.20, 14.74, 15.69, 15.91, ...
                        17.14, 18.37, 18.56, 19.09, 19.65];
static_criminal_times = [10.63, 13.77, 20.52, 17.38, 14.91, 16.84, 13.90, 19.37, ...
                         13.91, 13.48, 15.27, 24.94, 15.18, 17.45, 17.14, ...
                         22.89, 20.95, 20.53, 21.17, 24.09];

% --- 动态模型结果 (23人, 18.32分钟) ---
dynamic_blocked_ids = ["11", "12", "170", "178", "182", "378", "480", "349", ...
                       "22", "366", "565", "274", "198", "511", "539", ...
                       "211", "581", "267", "457", "260", "478", "368", "256"];
dynamic_platforms = ["A11", "A12", "C5", "C13", "C17", "E7", "F6", "D1", ...
                     "A13", "D5", "F1", "C14", "C10", "F9", "F4", ...
                     "C9", "F5", "C16", "E1", "C2", "F2", "D3", "C15"];
dynamic_arrival_times = [10.00, 10.00, 10.00, 10.00, 10.00, 10.00, 10.00, 10.72, ...
                         11.81, 12.02, 12.77, 12.97, 13.77, 14.20, 14.35, ...
                         14.74, 14.82, 15.41, 15.69, 15.73, 16.26, 18.11, 18.32];
dynamic_criminal_times = [10.63, 13.77, 11.82, 17.38, 14.91, 20.53, 13.34, 22.89, ...
                          15.11, 30.67, 14.53, 13.91, 18.15, 24.94, 18.80, ...
                          15.18, 22.65, 20.71, 17.45, 23.39, 16.87, 23.34, 18.32];
% 罪犯的静态最短路时间 (无封锁情况下)
dynamic_static_times = [10.63, 13.77, 11.82, 17.38, 14.91, 20.53, 13.34, 22.89, ...
                        13.90, 30.67, 14.53, 13.91, 18.15, 24.94, 18.80, ...
                        15.18, 22.65, 20.71, 17.45, 23.39, 16.87, 23.34, 17.23];

% 动态增益 = 罪犯被迫绕路增加的时间
dynamic_gains = dynamic_criminal_times - dynamic_static_times;

% 找出两个模型的差异点
only_static = setdiff(static_blocked_ids, dynamic_blocked_ids);
only_dynamic = setdiff(dynamic_blocked_ids, static_blocked_ids);
common_blocked = intersect(static_blocked_ids, dynamic_blocked_ids);

% 找出绕路效应显著的点 (gain > 0.5)
gain_threshold = 0.5;
significant_gain_idx = find(dynamic_gains > gain_threshold);
significant_gain_nodes = dynamic_blocked_ids(significant_gain_idx);

% === 3. 坐标获取 ===
[exit_x, exit_y] = get_coord(exit_ids, nodeMap, nodes);
[start_x, start_y] = get_coord(crime_start_id, nodeMap, nodes);

[static_blk_x, static_blk_y] = get_coord(static_blocked_ids, nodeMap, nodes);
[dynamic_blk_x, dynamic_blk_y] = get_coord(dynamic_blocked_ids, nodeMap, nodes);

[only_static_x, only_static_y] = get_coord(only_static, nodeMap, nodes);
[only_dynamic_x, only_dynamic_y] = get_coord(only_dynamic, nodeMap, nodes);
[common_x, common_y] = get_coord(common_blocked, nodeMap, nodes);

% === 4. 计算被困区域 ===
% 静态模型被困区
G_static_cut = rmnode(G, static_blocked_ids);
start_node_idx_s = findnode(G_static_cut, crime_start_id);
if start_node_idx_s > 0
    bins_s = conncomp(G_static_cut);
    trap_bin_s = bins_s(start_node_idx_s);
    temp_names_s = G_static_cut.Nodes.Name;
    trapped_ids_s = temp_names_s(bins_s == trap_bin_s);
    [trap_x_s, trap_y_s] = get_coord(trapped_ids_s, nodeMap, nodes);
else
    trap_x_s = start_x; trap_y_s = start_y;
end

% 动态模型被困区
G_dynamic_cut = rmnode(G, dynamic_blocked_ids);
start_node_idx_d = findnode(G_dynamic_cut, crime_start_id);
if start_node_idx_d > 0
    bins_d = conncomp(G_dynamic_cut);
    trap_bin_d = bins_d(start_node_idx_d);
    temp_names_d = G_dynamic_cut.Nodes.Name;
    trapped_ids_d = temp_names_d(bins_d == trap_bin_d);
    [trap_x_d, trap_y_d] = get_coord(trapped_ids_d, nodeMap, nodes);
else
    trap_x_d = start_x; trap_y_d = start_y;
end

% ========================================================================
%                         图1: 并排对比图 (重点突出绕路效应)
% ========================================================================
figure('Name', '静态 vs 动态模型对比', 'Color', 'w', 'Position', [30, 30, 1600, 700]);

% --- 左图: 静态模型 ---
subplot(1, 2, 1);
hold on; axis equal; axis off;
title({'\fontsize{14}\bf静态模型 (假设罪犯走最短路)', ...
       sprintf('\\fontsize{11}\\color[rgb]{0.4,0.4,0.4}围堵完成时间: %.2f 分钟 | 警力: %d 人', ...
       max(static_arrival_times), length(static_blocked_ids))}, 'Interpreter', 'tex');

% 背景路网 (灰色)
plot(G, 'XData', nodes.x, 'YData', nodes.y, ...
    'NodeColor', [0.7 0.7 0.7], 'EdgeColor', [0.85 0.85 0.85], ...
    'NodeLabel', {}, 'LineWidth', 0.3, 'MarkerSize', 1);

% 被困区域填充 (淡红)
if length(trap_x_s) >= 3
    all_x_s = [trap_x_s; static_blk_x];
    all_y_s = [trap_y_s; static_blk_y];
    try
        b_idx_s = boundary(all_x_s, all_y_s, 0.6);
        fill(all_x_s(b_idx_s), all_y_s(b_idx_s), [0.9 0.5 0.5], ...
            'FaceAlpha', 0.2, 'EdgeColor', [0.8 0.3 0.3], 'LineWidth', 1.5);
    catch
    end
end

% 被困区路网 (红色线条)
if exist('trapped_ids_s', 'var') && ~isempty(trapped_ids_s)
    H_trap_s = subgraph(G, [trapped_ids_s; static_blocked_ids']);
    trap_node_idx = findnode(G, H_trap_s.Nodes.Name);
    plot(H_trap_s, 'XData', nodes.x(trap_node_idx), 'YData', nodes.y(trap_node_idx), ...
        'NodeLabel', {}, 'EdgeColor', [0.85 0.4 0.4], 'LineWidth', 0.8, ...
        'NodeColor', 'none', 'MarkerSize', 0.1);
end

% 出口 (黑色方块)
h_exit = plot(exit_x, exit_y, 's', 'MarkerEdgeColor', 'k', 'MarkerFaceColor', 'k', 'MarkerSize', 7);

% 封锁点 (绿色五角星)
h_block = plot(static_blk_x, static_blk_y, 'p', 'MarkerEdgeColor', 'none', ...
    'MarkerFaceColor', [0 0.7 0], 'MarkerSize', 12);

% 标注封锁点: 平台名 + 警察/罪犯时间
for i = 1:length(static_blocked_ids)
    [px, py] = get_coord(static_blocked_ids(i), nodeMap, nodes);
    label_text = sprintf('%s\n警:%.1f 犯:%.1f', static_platforms(i), ...
        static_arrival_times(i), static_criminal_times(i));
    text(px+2, py+2, label_text, 'Color', [0 0.4 0], 'FontSize', 6, 'FontWeight', 'bold', ...
        'BackgroundColor', [0.95 1 0.95], 'EdgeColor', [0 0.6 0], 'Margin', 1);
end

% 起点 (红色圆点)
h_start = plot(start_x, start_y, 'o', 'MarkerFaceColor', 'r', 'MarkerEdgeColor', 'w', ...
    'MarkerSize', 12, 'LineWidth', 2);
text(start_x+3, start_y+3, sprintf('罪犯起点 %s', crime_start_id), ...
    'FontSize', 10, 'FontWeight', 'bold', 'Color', 'r');

% 瓶颈标注 (决定整体时间的封锁点)
[~, bottleneck_idx] = max(static_arrival_times);
[bnx, bny] = get_coord(static_blocked_ids(bottleneck_idx), nodeMap, nodes);
plot(bnx, bny, 'o', 'MarkerEdgeColor', [0.8 0 0], 'MarkerFaceColor', 'none', ...
    'MarkerSize', 22, 'LineWidth', 3);
text(bnx+5, bny-8, sprintf('瓶颈点\n警察需 %.2f min 才能到达', static_arrival_times(bottleneck_idx)), ...
    'Color', [0.7 0 0], 'FontSize', 9, 'FontWeight', 'bold', ...
    'BackgroundColor', [1 0.9 0.9], 'EdgeColor', [0.8 0 0]);

% 图例
legend([h_start, h_block, h_exit], {'罪犯起点', '封锁点', '出口'}, ...
    'Location', 'southwest', 'FontSize', 9);

hold off;

% --- 右图: 动态模型 ---
subplot(1, 2, 2);
hold on; axis equal; axis off;
title({'\fontsize{14}\bf动态模型 (考虑封锁导致的绕路)', ...
       sprintf('\\fontsize{11}\\color[rgb]{0.4,0.4,0.4}围堵完成时间: %.2f 分钟 | 警力: %d 人', ...
       max(dynamic_arrival_times), length(dynamic_blocked_ids))}, 'Interpreter', 'tex');

% 背景路网
plot(G, 'XData', nodes.x, 'YData', nodes.y, ...
    'NodeColor', [0.7 0.7 0.7], 'EdgeColor', [0.85 0.85 0.85], ...
    'NodeLabel', {}, 'LineWidth', 0.3, 'MarkerSize', 1);

% 被困区域填充 (淡绿)
if length(trap_x_d) >= 3
    all_x_d = [trap_x_d; dynamic_blk_x];
    all_y_d = [trap_y_d; dynamic_blk_y];
    try
        b_idx_d = boundary(all_x_d, all_y_d, 0.6);
        fill(all_x_d(b_idx_d), all_y_d(b_idx_d), [0.4 0.8 0.4], ...
            'FaceAlpha', 0.2, 'EdgeColor', [0.2 0.7 0.2], 'LineWidth', 1.5);
    catch
    end
end

% 被困区路网 (绿色线条)
if exist('trapped_ids_d', 'var') && ~isempty(trapped_ids_d)
    H_trap_d = subgraph(G, [trapped_ids_d; dynamic_blocked_ids']);
    trap_node_idx_d = findnode(G, H_trap_d.Nodes.Name);
    plot(H_trap_d, 'XData', nodes.x(trap_node_idx_d), 'YData', nodes.y(trap_node_idx_d), ...
        'NodeLabel', {}, 'EdgeColor', [0.3 0.7 0.3], 'LineWidth', 0.8, ...
        'NodeColor', 'none', 'MarkerSize', 0.1);
end

% 出口
plot(exit_x, exit_y, 's', 'MarkerEdgeColor', 'k', 'MarkerFaceColor', 'k', 'MarkerSize', 7);

% 封锁点 (普通封锁用绿色，产生绕路效应的用橙色)
for i = 1:length(dynamic_blocked_ids)
    [px, py] = get_coord(dynamic_blocked_ids(i), nodeMap, nodes);
    gain = dynamic_gains(i);
    
    if gain > gain_threshold
        % 产生绕路效应的关键封锁点 (橙色)
        plot(px, py, 'p', 'MarkerEdgeColor', 'none', 'MarkerFaceColor', [1 0.5 0], 'MarkerSize', 14);
        % 绕路效应标注
        label_text = sprintf('%s\n静态:%.1f→动态:%.1f\n绕路+%.1fmin', ...
            dynamic_platforms(i), dynamic_static_times(i), dynamic_criminal_times(i), gain);
        text(px+2, py+2, label_text, 'Color', [0.8 0.3 0], 'FontSize', 7, 'FontWeight', 'bold', ...
            'BackgroundColor', [1 0.95 0.85], 'EdgeColor', [0.9 0.5 0], 'Margin', 1);
    else
        % 普通封锁点 (绿色)
        plot(px, py, 'p', 'MarkerEdgeColor', 'none', 'MarkerFaceColor', [0 0.7 0], 'MarkerSize', 11);
        label_text = sprintf('%s\n警:%.1f 犯:%.1f', dynamic_platforms(i), ...
            dynamic_arrival_times(i), dynamic_criminal_times(i));
        text(px+2, py+2, label_text, 'Color', [0 0.4 0], 'FontSize', 6, 'FontWeight', 'bold', ...
            'BackgroundColor', [0.95 1 0.95], 'EdgeColor', [0 0.6 0], 'Margin', 1);
    end
end

% 起点
plot(start_x, start_y, 'o', 'MarkerFaceColor', 'r', 'MarkerEdgeColor', 'w', ...
    'MarkerSize', 12, 'LineWidth', 2);
text(start_x+3, start_y+3, sprintf('罪犯起点 %s', crime_start_id), ...
    'FontSize', 10, 'FontWeight', 'bold', 'Color', 'r');

% 瓶颈标注
[~, bottleneck_idx_d] = max(dynamic_arrival_times);
[bnx_d, bny_d] = get_coord(dynamic_blocked_ids(bottleneck_idx_d), nodeMap, nodes);
plot(bnx_d, bny_d, 'o', 'MarkerEdgeColor', [0 0.6 0], 'MarkerFaceColor', 'none', ...
    'MarkerSize', 22, 'LineWidth', 3);

% 判断瓶颈点是否有绕路增益
bn_gain = dynamic_gains(bottleneck_idx_d);
if bn_gain > 0.1
    bn_text = sprintf('瓶颈点 (有绕路增益)\n警察: %.2f min\n罪犯原本: %.2f min\n绕路后: %.2f min (+%.1f)', ...
        dynamic_arrival_times(bottleneck_idx_d), dynamic_static_times(bottleneck_idx_d), ...
        dynamic_criminal_times(bottleneck_idx_d), bn_gain);
else
    bn_text = sprintf('瓶颈点\n警察需 %.2f min', dynamic_arrival_times(bottleneck_idx_d));
end
text(bnx_d+5, bny_d-8, bn_text, 'Color', [0 0.5 0], 'FontSize', 9, 'FontWeight', 'bold', ...
    'BackgroundColor', [0.9 1 0.9], 'EdgeColor', [0 0.6 0]);

hold off;

% ========================================================================
%                    图2: 绕路效应原理图解 (核心图)
% ========================================================================
figure('Name', '封锁产生绕路效应原理', 'Color', 'w', 'Position', [50, 50, 1400, 650]);

% --- 左图: 绕路效应对比柱状图 ---
subplot(1, 2, 1);
hold on;

% 筛选有绕路效应的节点
gain_nodes_idx = find(dynamic_gains > 0.1);
if isempty(gain_nodes_idx)
    gain_nodes_idx = 1:min(5, length(dynamic_blocked_ids));
end

num_show = length(gain_nodes_idx);
y_pos = 1:num_show;

% 绘制: 静态时间 vs 动态时间
static_times_show = dynamic_static_times(gain_nodes_idx);
dynamic_times_show = dynamic_criminal_times(gain_nodes_idx);
gains_show = dynamic_gains(gain_nodes_idx);
node_labels = dynamic_blocked_ids(gain_nodes_idx) + " (" + dynamic_platforms(gain_nodes_idx) + ")";

% 横向柱状图
barh(y_pos - 0.15, static_times_show, 0.3, 'FaceColor', [0.6 0.6 0.9], 'EdgeColor', 'none');
barh(y_pos + 0.15, dynamic_times_show, 0.3, 'FaceColor', [0.9 0.6 0.3], 'EdgeColor', 'none');

% 标注增益
for i = 1:num_show
    if gains_show(i) > 0.1
        text(dynamic_times_show(i) + 0.3, y_pos(i), sprintf('+%.1f min', gains_show(i)), ...
            'FontSize', 10, 'FontWeight', 'bold', 'Color', [0.8 0.3 0]);
    end
end

set(gca, 'YTick', y_pos, 'YTickLabel', node_labels);
xlabel('罪犯到达时间 (分钟)', 'FontSize', 11);
title({'\bf封锁导致罪犯绕路的时间增益', ...
       '\color[rgb]{0.4,0.4,0.4}蓝色=静态最短路时间, 橙色=封锁后实际时间'}, 'FontSize', 12);
legend({'静态最短路时间', '封锁后实际时间'}, 'Location', 'southeast');
grid on; box on;
xlim([0 max(dynamic_times_show) + 3]);

hold off;

% --- 右图: 原理图解 ---
subplot(1, 2, 2);
hold on; axis off;

% 标题
text(0.5, 0.95, '\bf为什么封锁能延迟罪犯到达时间?', ...
    'FontSize', 14, 'HorizontalAlignment', 'center', 'Units', 'normalized');

% === 绘制原理示意图 ===
% 简化的路网示意
% 节点位置
pos_A = [0.15, 0.65];  % 起点
pos_B = [0.35, 0.75];  % 中间点1
pos_C = [0.35, 0.55];  % 中间点2 (被封锁)
pos_D = [0.55, 0.65];  % 目标点

% 画节点
plot(pos_A(1), pos_A(2), 'o', 'MarkerSize', 20, 'MarkerFaceColor', 'r', ...
    'MarkerEdgeColor', 'w', 'LineWidth', 2);
text(pos_A(1), pos_A(2)-0.06, '起点', 'HorizontalAlignment', 'center', 'FontSize', 10);

plot(pos_B(1), pos_B(2), 'o', 'MarkerSize', 15, 'MarkerFaceColor', [0.5 0.5 0.5], ...
    'MarkerEdgeColor', 'none');
text(pos_B(1), pos_B(2)+0.05, '绕路点', 'HorizontalAlignment', 'center', 'FontSize', 9);

plot(pos_C(1), pos_C(2), 'p', 'MarkerSize', 18, 'MarkerFaceColor', [0 0.7 0], ...
    'MarkerEdgeColor', 'none');
text(pos_C(1), pos_C(2)-0.06, '封锁点', 'HorizontalAlignment', 'center', 'FontSize', 10, 'Color', [0 0.5 0]);

plot(pos_D(1), pos_D(2), 's', 'MarkerSize', 15, 'MarkerFaceColor', 'k', ...
    'MarkerEdgeColor', 'none');
text(pos_D(1), pos_D(2)-0.06, '目标', 'HorizontalAlignment', 'center', 'FontSize', 10);

% 画路径
% 最短路 (被封锁) - 虚线
line([pos_A(1), pos_C(1)], [pos_A(2), pos_C(2)], 'Color', [0.8 0.2 0.2], ...
    'LineWidth', 2, 'LineStyle', '--');
line([pos_C(1), pos_D(1)], [pos_C(2), pos_D(2)], 'Color', [0.8 0.2 0.2], ...
    'LineWidth', 2, 'LineStyle', '--');
text(0.25, 0.58, '最短路 (被封锁)', 'FontSize', 9, 'Color', [0.6 0 0], 'Rotation', -15);

% 绕路 - 实线
line([pos_A(1), pos_B(1)], [pos_A(2), pos_B(2)], 'Color', [0.2 0.6 0.2], ...
    'LineWidth', 3);
line([pos_B(1), pos_D(1)], [pos_B(2), pos_D(2)], 'Color', [0.2 0.6 0.2], ...
    'LineWidth', 3);
text(0.25, 0.73, '绕路 (实际路径)', 'FontSize', 9, 'Color', [0 0.5 0], 'Rotation', 15);

% 封锁符号 (X)
text(pos_C(1), pos_C(2), '×', 'FontSize', 24, 'Color', 'r', 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');

% === 文字解释框 ===
box_y_positions = [0.38, 0.22, 0.06];
box_colors = {[0.9 0.95 1], [1 0.95 0.9], [0.9 1 0.9]};
box_titles = {'静态模型的局限', '动态模型的优势', '实际效果'};
box_contents = {
    {'假设罪犯永远走"理论最短路"', ...
     '忽略了封锁对罪犯路径的影响', ...
     '导致对某些封锁点的时间估计过于保守'}, ...
    {'考虑封锁后罪犯必须绕路', ...
     '罪犯到达某些点的时间会被延长', ...
     '原本"来不及"的封锁点变得可行'}, ...
    {sprintf('节点22: 静态13.9min → 动态15.1min (+1.2min)'), ...
     sprintf('节点256: 静态17.2min → 动态18.3min (+1.1min)'), ...
     sprintf('整体时间: 19.65min → 18.32min (节省6.8%%)')}
};

for i = 1:3
    rectangle('Position', [0.62, box_y_positions(i), 0.36, 0.12], 'Curvature', 0.15, ...
        'FaceColor', box_colors{i}, 'EdgeColor', [0.4 0.4 0.4], 'LineWidth', 1);
    text(0.64, box_y_positions(i) + 0.10, box_titles{i}, ...
        'FontSize', 10, 'FontWeight', 'bold', 'Units', 'normalized');
    for j = 1:length(box_contents{i})
        text(0.65, box_y_positions(i) + 0.08 - j*0.025, ['• ' box_contents{i}{j}], ...
            'FontSize', 8, 'Units', 'normalized');
    end
end

hold off;

% ========================================================================
%                         图3: 关键指标对比
% ========================================================================
figure('Name', '模型效果对比', 'Color', 'w', 'Position', [80, 80, 1000, 450]);

% --- 时间轴对比 ---
subplot(1, 2, 1);
hold on;

% 画时间轴
line([0, 22], [2, 2], 'Color', 'k', 'LineWidth', 2);
line([0, 22], [1, 1], 'Color', 'k', 'LineWidth', 2);

% 静态模型时间点
for i = 1:length(static_arrival_times)
    plot(static_arrival_times(i), 2, 'v', 'MarkerSize', 6, ...
        'MarkerFaceColor', [0.3 0.5 0.8], 'MarkerEdgeColor', 'none');
end
% 静态瓶颈
plot(max(static_arrival_times), 2, 'v', 'MarkerSize', 12, ...
    'MarkerFaceColor', [0.8 0.2 0.2], 'MarkerEdgeColor', 'k', 'LineWidth', 1);

% 动态模型时间点
for i = 1:length(dynamic_arrival_times)
    plot(dynamic_arrival_times(i), 1, '^', 'MarkerSize', 6, ...
        'MarkerFaceColor', [0.2 0.7 0.3], 'MarkerEdgeColor', 'none');
end
% 动态瓶颈
plot(max(dynamic_arrival_times), 1, '^', 'MarkerSize', 12, ...
    'MarkerFaceColor', [0 0.5 0], 'MarkerEdgeColor', 'k', 'LineWidth', 1);

% 瓶颈连线
line([max(static_arrival_times), max(static_arrival_times)], [1.8, 2.2], ...
    'Color', [0.8 0.2 0.2], 'LineWidth', 2, 'LineStyle', '--');
line([max(dynamic_arrival_times), max(dynamic_arrival_times)], [0.8, 1.2], ...
    'Color', [0 0.5 0], 'LineWidth', 2, 'LineStyle', '--');

% 时间差标注
mid_time = (max(static_arrival_times) + max(dynamic_arrival_times)) / 2;
text(mid_time, 1.5, sprintf('节省 %.2f min', max(static_arrival_times) - max(dynamic_arrival_times)), ...
    'FontSize', 11, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', ...
    'BackgroundColor', [1 1 0.8]);

% 标签
text(-1, 2, '静态', 'FontSize', 11, 'FontWeight', 'bold', 'HorizontalAlignment', 'right');
text(-1, 1, '动态', 'FontSize', 11, 'FontWeight', 'bold', 'HorizontalAlignment', 'right');
text(max(static_arrival_times), 2.4, sprintf('%.2f min', max(static_arrival_times)), ...
    'FontSize', 10, 'HorizontalAlignment', 'center', 'Color', [0.7 0 0]);
text(max(dynamic_arrival_times), 0.6, sprintf('%.2f min', max(dynamic_arrival_times)), ...
    'FontSize', 10, 'HorizontalAlignment', 'center', 'Color', [0 0.5 0]);

xlabel('时间 (分钟)', 'FontSize', 11);
title('\bf围堵完成时间对比', 'FontSize', 12);
xlim([-2, 22]); ylim([0.3, 2.7]);
set(gca, 'YTick', []);
box on;

hold off;

% --- 核心数据表格 ---
subplot(1, 2, 2);
axis off;

% 表格数据
data = {
    '指标', '静态模型', '动态模型', '差异';
    '围堵完成时间', sprintf('%.2f min', max(static_arrival_times)), ...
        sprintf('%.2f min', max(dynamic_arrival_times)), ...
        sprintf('-%.2f min (↓%.1f%%)', max(static_arrival_times) - max(dynamic_arrival_times), ...
        (max(static_arrival_times) - max(dynamic_arrival_times)) / max(static_arrival_times) * 100);
    '警力数量', sprintf('%d 人', length(static_blocked_ids)), ...
        sprintf('%d 人', length(dynamic_blocked_ids)), ...
        sprintf('+%d 人', length(dynamic_blocked_ids) - length(static_blocked_ids));
    '绕路增益节点', '0 个', sprintf('%d 个', sum(dynamic_gains > 0.5)), '动态模型独有';
    '最大绕路增益', '-', sprintf('+%.1f min', max(dynamic_gains)), '关键优势'
};

% 绘制表格
table_x = [0.05, 0.28, 0.52, 0.76];
table_y_start = 0.85;
row_height = 0.15;

for row = 1:size(data, 1)
    y = table_y_start - (row-1) * row_height;
    
    % 行背景
    if row == 1
        bg_color = [0.2 0.4 0.6];
        txt_color = 'w';
    elseif mod(row, 2) == 0
        bg_color = [0.95 0.95 0.95];
        txt_color = 'k';
    else
        bg_color = [1 1 1];
        txt_color = 'k';
    end
    
    rectangle('Position', [0, y-row_height+0.02, 1, row_height-0.02], ...
        'FaceColor', bg_color, 'EdgeColor', [0.5 0.5 0.5]);
    
    for col = 1:4
        if row == 1
            text(table_x(col), y-row_height/2+0.01, data{row, col}, ...
                'FontSize', 10, 'FontWeight', 'bold', 'Color', txt_color);
        else
            text(table_x(col), y-row_height/2+0.01, data{row, col}, ...
                'FontSize', 9, 'Color', txt_color);
        end
    end
end

title('\bf核心指标汇总', 'FontSize', 12);

% ========================================================================
%                         输出总结
% ========================================================================
fprintf('\n====== 可视化完成 ======\n');
fprintf('图1: 静态 vs 动态模型的封锁方案对比\n');
fprintf('图2: 封锁产生绕路效应的原理图解\n');
fprintf('图3: 关键指标对比\n');
fprintf('\n====== 核心结论 ======\n');
fprintf('静态模型瓶颈: %.2f min (平台 %s → 节点 %s)\n', max(static_arrival_times), ...
    static_platforms(bottleneck_idx), static_blocked_ids(bottleneck_idx));
fprintf('动态模型瓶颈: %.2f min (平台 %s → 节点 %s)\n', max(dynamic_arrival_times), ...
    dynamic_platforms(bottleneck_idx_d), dynamic_blocked_ids(bottleneck_idx_d));
fprintf('时间节省: %.2f min (%.1f%%)\n', ...
    max(static_arrival_times) - max(dynamic_arrival_times), ...
    (max(static_arrival_times) - max(dynamic_arrival_times)) / max(static_arrival_times) * 100);
fprintf('\n关键发现 - 绕路增益显著的节点:\n');
for i = 1:length(significant_gain_idx)
    idx = significant_gain_idx(i);
    fprintf('  节点 %s: 静态 %.2f min → 动态 %.2f min (+%.2f min 绕路时间)\n', ...
        dynamic_blocked_ids(idx), dynamic_static_times(idx), ...
        dynamic_criminal_times(idx), dynamic_gains(idx));
end

% === 辅助函数 ===
function [x, y] = get_coord(id_list, nodeMap, nodes)
    id_list = string(id_list);
    indices = zeros(length(id_list), 1);
    for i = 1:length(id_list)
        key = id_list(i);
        if isKey(nodeMap, key)
            indices(i) = nodeMap(key);
        end
    end
    valid = indices > 0;
    x = nodes.x(indices(valid));
    y = nodes.y(indices(valid));
end
