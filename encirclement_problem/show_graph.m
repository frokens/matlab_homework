clc; clear; close all;

%% 1. 参数设置
% Excel 文件名 (请确保该文件在当前路径下)
filename = 'cumcm2011B附件2_全市六区交通网路和平台设置的数据表.xls';

% 定义各个 Sheet 的名称 (根据题目常规命名)
sheet_nodes     = '全市交通路口节点数据';
sheet_edges     = '全市交通路口的路线';
sheet_platforms = '全市交巡警平台';
sheet_exits     = '全市区出入口的位置';

% 比例尺设置
scale_mm_to_m = 100000; % 1毫米(地图) = 100米(实际)

%% 2. 读取节点数据 (Nodes)
fprintf('正在从表单 [%s] 读取节点数据...\n', sheet_nodes);
try
    % 读取指定 Sheet
    nodeTable = readtable(filename, 'Sheet', sheet_nodes);
    
    % 获取数据列 (假设列顺序: ID, X, Y)
    % 这里的 VariableNames 可能会自动加上前缀，建议直接按列索引读取更稳健
    nodeID = nodeTable{:, 1}; 
    nodeX  = nodeTable{:, 2};
    nodeY  = nodeTable{:, 3};
    
    % 建立 ID -> 索引 的映射，方便查找
    % 关键：将 ID 强制转为 string，避免 graph 函数因数值 ID 报错
    nodeID_str = string(nodeID);
    nodeMap = containers.Map(nodeID_str, 1:length(nodeID));
    
    fprintf('[OK] 节点读取完成，共 %d 个。\n', length(nodeID));
catch ME
    error('读取节点数据失败。请检查 Excel 文件是否存在或 Sheet 名称是否正确。\n错误: %s', ME.message);
end

%% 3. 读取路线数据并计算权重 (Edges)
fprintf('正在从表单 [%s] 读取路线数据...\n', sheet_edges);
try
    edgeTable = readtable(filename, 'Sheet', sheet_edges);
    
    u_raw = edgeTable{:, 1}; % 起点
    v_raw = edgeTable{:, 2}; % 终点
    
    % 初始化权重向量
    num_edges = length(u_raw);
    weights = zeros(num_edges, 1);
    
    % 计算每一条边的实际距离
    for i = 1:num_edges
        id1 = string(u_raw(i));
        id2 = string(v_raw(i));
        
        if isKey(nodeMap, id1) && isKey(nodeMap, id2)
            idx1 = nodeMap(id1);
            idx2 = nodeMap(id2);
            
            % 计算地图上的欧氏距离 (毫米)
            dist_map = sqrt((nodeX(idx1) - nodeX(idx2))^2 + (nodeY(idx1) - nodeY(idx2))^2);
            
            % 转换为实际距离 (米)
            weights(i) = dist_map * scale_mm_to_m;
        else
            weights(i) = Inf; % 异常处理
        end
    end
    
    fprintf('[OK] 路线读取完成，共 %d 条边。\n', num_edges);
catch ME
    error('读取路线数据失败。\n错误: %s', ME.message);
end

%% 4. 读取平台与出口数据
fprintf('正在读取平台和出口数据...\n');
try
    % 读取平台
    platTable = readtable(filename, 'Sheet', sheet_platforms);
    platNames = platTable{:, 1}; % 平台编号 (如 A1)
    platNodes = platTable{:, 2}; % 平台所在节点 ID
    
    % 读取出口
    exitTable = readtable(filename, 'Sheet', sheet_exits);
    % 注意：出口表通常包含"出入市区的路口标号"
    % 假设我们需要的是第2列 (根据常见数据结构)
    exitNodes = exitTable{:, 2};
    
    disp('[OK] 附属数据读取完成。');
catch ME
    warning(ME.identifier, '附属数据读取遇到问题: %s', ME.message);
end

%% 5. 构建图模型
disp('正在构建交通网络图...');

% 准备 graph 函数所需的参数 (必须是字符串数组)
u_str = string(u_raw);
v_str = string(v_raw);
all_nodes_str = nodeID_str;

% 检查边端点是否有效
valid_mask = ismember(u_str, all_nodes_str) & ismember(v_str, all_nodes_str);
if ~all(valid_mask)
    warning('剔除 %d 条包含未知节点的边。', sum(~valid_mask));
    u_str = u_str(valid_mask);
    v_str = v_str(valid_mask);
    weights = weights(valid_mask);
end

% 构建无向图 (Undirected Graph)
G = graph(u_str, v_str, weights, all_nodes_str);

disp('[OK] 图模型构建成功！');
%% 6. 可视化验证 (带实际坐标)
figure('Name', '交通网络可视化', 'Color', 'w');

% === [修复部分开始] ===
% 1. 预先分配坐标数组
plotX = zeros(numnodes(G), 1);
plotY = zeros(numnodes(G), 1);

% 2. 统一将图中的节点名称转为 string 类型
% 这样可以避免 cell 和 string 混用导致的 Key 类型不匹配错误
graphNodeNames = string(G.Nodes.Name); 

% 3. 遍历图节点查找坐标
for i = 1:numnodes(G)
    id = graphNodeNames(i); % 现在取出来的是 string 类型，例如 "153"
    
    if isKey(nodeMap, id)
        idx = nodeMap(id); % 只有类型匹配 (string -> string) 才能成功查找
        plotX(i) = nodeX(idx);
        plotY(i) = nodeY(idx);
    else
        % 如果找不到坐标，打印警告（通常不应该发生）
        fprintf('警告: 找不到节点 %s 的坐标\n', id);
    end
end
% === [修复部分结束] ===

% 绘图
p = plot(G, 'XData', plotX, 'YData', plotY, 'NodeLabel', {});
title('全市交通网络路网图 (比例尺 1mm:100m)');
axis equal; hold on;
xlabel('地图横坐标 (mm)'); ylabel('地图纵坐标 (mm)');

% 高亮关键点 (确保 exitNodes 和 platNodes 也是 string)
if exist('exitNodes', 'var')
    highlight(p, string(exitNodes), 'NodeColor', 'r', 'Marker', 's', 'MarkerSize', 6);
end
if exist('platNodes', 'var')
    highlight(p, string(platNodes), 'NodeColor', 'b', 'Marker', 'p', 'MarkerSize', 8);
end

% 标注罪犯初始位置 (节点32)
crime_start_id = "32";
if ismember(crime_start_id, graphNodeNames)
    highlight(p, crime_start_id, 'NodeColor', [1 0 0], 'Marker', 'o', 'MarkerSize', 10);
    % 添加靶心效果
    crime_idx = find(graphNodeNames == crime_start_id);
    plot(plotX(crime_idx), plotY(crime_idx), 'o', 'MarkerFaceColor', 'none', ...
        'MarkerEdgeColor', 'r', 'LineWidth', 2, 'MarkerSize', 8);
end

% 图例
h_road = plot(NaN,NaN,'Color',[0 0.4470 0.7410]); 
h_exit = plot(NaN,NaN,'rs','MarkerFaceColor','r');
h_plat = plot(NaN,NaN,'bp','MarkerFaceColor','b');
h_crime = plot(NaN,NaN,'ro','MarkerFaceColor','r', 'MarkerSize', 8);
legend([h_road, h_exit, h_plat, h_crime], '道路', '出入口', '交巡警平台', '罪犯起点');

disp('所有步骤完成。');