%% main_run.m - 30天全周期时空大图构建与求解
clc; clear; close all;

% =========================================================================
% 1. 数据加载
% =========================================================================
fprintf('正在读取 30 天的物流数据...\n');
[daily_problems_raw, vehicle_info_raw] = load_logistics_data();

% 简单的日期排序
num_days_raw = length(daily_problems_raw);
date_nums = zeros(num_days_raw, 1);
for i = 1:num_days_raw
    tokens = regexp(daily_problems_raw{i}.date, '(\d+)月(\d+)日', 'tokens');
    if ~isempty(tokens), date_nums(i) = datenum(2023, str2double(tokens{1}{1}), str2double(tokens{1}{2})); else, date_nums(i)=i; end
end
[~, sort_idx] = sort(date_nums);
daily_problems = daily_problems_raw(sort_idx);

fprintf('数据加载完成。准备构建时空大图 (Time-Space Graph)...\n');

% =========================================================================
% 2. 构建虚拟节点列表 (Virtual Nodes)
% =========================================================================
% 我们需要将 30 天 x 2 个班次 的所有需求点展平到一个列表中
% 结构: [Depot, Day1_Node1, Day1_Node2, ..., Day2_Node1, ...]

% 初始化虚拟节点列表
% 字段: original_idx, lat, lon, demand_f, demand_c, tw_start, tw_end, shift_id
VirtualNodes = struct('orig_idx', {}, 'name', {}, 'lat', {}, 'lon', {}, ...
                      'dem_f', {}, 'dem_c', {}, 'tw_start', {}, 'tw_end', {}, 'shift_id', {}, 'day_idx', {});

% --- 添加总仓 (作为 Node 1) ---
depot_prob = daily_problems{1}; % 取第一天数据获取仓库坐标
VirtualNodes(1).orig_idx = 1;
VirtualNodes(1).name = "无锡总仓";
VirtualNodes(1).lat = depot_prob.coords(1,1);
VirtualNodes(1).lon = depot_prob.coords(1,2);
VirtualNodes(1).dem_f = 0; VirtualNodes(1).dem_c = 0;
VirtualNodes(1).tw_start = 0; 
VirtualNodes(1).tw_end = 31 * 24 * 60; % 整个月有效
VirtualNodes(1).shift_id = 0;
VirtualNodes(1).day_idx = 0;

global_node_count = 1;
shift_counter = 0; % 用于标记时间段 ID (1=Day1白, 2=Day1夜, 3=Day2白...)

% 遍历每一天，每一个班次
for d = 1:length(daily_problems)
    prob = daily_problems{d};
    
    % 定义当天的两个班次: [Day Shift, Night Shift]
    % 注意：Day Shift 时间窗原始为 480-1200; Night Shift 为 1200-1920
    shifts = {'day', 'night'};
    
    for s = 1:2
        shift_type = shifts{s};
        shift_counter = shift_counter + 1;
        
        % 计算该班次在全局时间轴上的偏移量 (分钟)
        % Day 1 Day: offset = 0
        % Day 1 Night: offset = 0 (原始数据本身包含了夜配时间) 
        % 实际上 load_logistics_data 只有单日分钟。我们需要手动累加天数。
        day_offset = (d - 1) * 1440; 
        
        % 提取该班次下的有需求节点
        % 逻辑: 遍历该天所有节点，看是否有需求且属于该班次
        is_night_node = (prob.time_windows(:,3) == 1);
        
        for i = 2:prob.num_nodes % 跳过仓库
            % 判断该节点是否属于当前班次
            node_is_night = is_night_node(i);
            if (strcmp(shift_type, 'day') && node_is_night) || ...
               (strcmp(shift_type, 'night') && ~node_is_night)
                continue; % 班次不匹配
            end
            
            % 判断是否有需求
            dem_f = prob.demands(i, 1);
            dem_c = prob.demands(i, 2);
            if (dem_f + dem_c) <= 0.001, continue; end
            
            % --- 创建虚拟节点 ---
            global_node_count = global_node_count + 1;
            vn = struct();
            vn.orig_idx = i;
            vn.name = sprintf('%s(%s)', prob.node_names(i), shift_type); % 方便调试
            vn.lat = prob.coords(i, 1);
            vn.lon = prob.coords(i, 2);
            vn.dem_f = dem_f;
            vn.dem_c = dem_c;
            
            % 全局时间窗计算
            % 原始 TW + 天数偏移
            raw_start = prob.time_windows(i, 1);
            raw_end = prob.time_windows(i, 2);
            
            vn.tw_start = raw_start + day_offset;
            vn.tw_end   = raw_end + day_offset;
            
            vn.shift_id = shift_counter; % 记录所属的时间段层级
            vn.day_idx = d;
            
            VirtualNodes(global_node_count) = vn;
        end
    end
end

fprintf('大图构建完毕。共生成 %d 个虚拟节点 (含仓库)。\n', length(VirtualNodes));

% =========================================================================
% 3. 构建连接边 (Edge Construction) - 核心逻辑
% =========================================================================
% 规则: 
% 1. 同 Shift_ID: 双向互通 (距离=物理距离)
% 2. Shift_ID -> Shift_ID + 1: 单向连通 (距离=物理距离)
% 3. 仓库: 连通所有 (进出自由)
% 4. 其他: 不连通 (距离 = Inf)

num_nodes = length(VirtualNodes);
coords = [[VirtualNodes.lat]', [VirtualNodes.lon]'];
full_dist_matrix = zeros(num_nodes, num_nodes);

% 先计算所有物理距离 (基础层)
for i = 1:num_nodes
    for j = 1:num_nodes
        if i ~= j
            full_dist_matrix(i,j) = get_geo_distance(coords(i,1), coords(i,2), coords(j,1), coords(j,2));
        end
    end
end

% 应用连接规则掩码
masked_dist_matrix = full_dist_matrix;
blocked_count = 0;

for i = 2:num_nodes % 跳过仓库
    for j = 2:num_nodes % 跳过仓库
        if i == j, continue; end
        
        s_i = VirtualNodes(i).shift_id;
        s_j = VirtualNodes(j).shift_id;
        
        % 规则判断
        allow_edge = false;
        
        if s_i == s_j
            allow_edge = true; % 同一层：允许双向
        elseif s_j == s_i + 1
            allow_edge = true; % 往下一层：允许单向
        end
        
        if ~allow_edge
            masked_dist_matrix(i, j) = 1e9; % 阻断连接 (设为巨大值)
            blocked_count = blocked_count + 1;
        end
    end
end

% 仓库规则：仓库可以去任意层(i=1 -> j)，任意层可以回仓库(j -> i=1)
% 保持 masked_dist_matrix 的第1行和第1列为物理距离，不做阻断

fprintf('边构建完成。已阻断非逻辑连接 %d 条。\n', blocked_count);

% =========================================================================
% 4. 组装 Graph 数据结构
% =========================================================================
Graph.num_nodes = num_nodes;
Graph.node_names = [VirtualNodes.name]';
Graph.coords = coords;
Graph.dist_matrix = masked_dist_matrix;

% 提取需求向量
Graph.demands_frozen = [VirtualNodes.dem_f]';
Graph.demands_cold   = [VirtualNodes.dem_c]';

% 提取时间窗
Graph.time_windows = [[VirtualNodes.tw_start]', [VirtualNodes.tw_end]'];
Graph.time_windows(1, :) = [0, 99999]; % 仓库无限

% 服务时间 (30min)
Graph.service_times = repmat(30, num_nodes, 1);
Graph.service_times(1) = 0;

% 停靠车辆最大保鲜时间减少惩罚
Graph.stop_time_penalties = repmat(30, Graph.num_nodes, 1); % 停靠一次，会造成车辆的保鲜时间减少，惩罚30分钟
Graph.stop_time_penalties(1) = 0; % 仓库不惩罚

% 停靠成本 (夜配贵)
% 这里我们需要回溯原始数据判断是否夜配，或者根据 shift_id 的奇偶性
% shift_id: 1(Day), 2(Night), 3(Day), 4(Night)... 偶数是夜配
Graph.stop_costs = zeros(num_nodes, 1);
for i = 2:num_nodes
    if mod(VirtualNodes(i).shift_id, 2) == 0
        Graph.stop_costs(i) = 60;
    else
        Graph.stop_costs(i) = 40;
    end
end

% ... (在 Graph.stop_costs 赋值代码之后，第 5 节之前) ...

% =========================================================================
% [新增] 4.1 建立班次索引 (Shift Mapping)
% =========================================================================
fprintf('正在建立班次索引 (Shift -> Nodes)...\n');
ShiftNodeMap = containers.Map('KeyType','double','ValueType','any');
max_shift_id = 0;

for i = 2:num_nodes % 跳过仓库(idx=1)
    sid = VirtualNodes(i).shift_id;
    if sid > max_shift_id
        max_shift_id = sid;
    end
    
    if ~isKey(ShiftNodeMap, sid)
        ShiftNodeMap(sid) = [];
    end
    % 将当前节点索引追加到对应 shift 的列表中
    ShiftNodeMap(sid) = [ShiftNodeMap(sid), i];
end

% 将索引地图和最大班次ID注入到 Graph 中，供求解器使用
Graph.ShiftNodeMap = ShiftNodeMap;
Graph.max_shift_id = max_shift_id;


% =========================================================================
% 5. 车辆参数设置
% =========================================================================
total_task_nodes = length(VirtualNodes) - 1; % 减去仓库节点

fprintf('根据任务总量动态设置车辆资源池: %d 辆\n', total_task_nodes);

Vehicles = struct([]);
for k = 1:length(vehicle_info_raw)
    v_in = vehicle_info_raw(k);
    v_out = v_in; % 复制基础
    
    v_out.id = k;
    v_out.name = v_in.type;
    
    % 关键修改 1: 最大行驶时间设置为 15 小时 (900 分钟)
    v_out.max_duration = 15*60; 
    
    v_out.earliest_start = 0;
    
    % 关键修改 2: 动态设置车辆数量 = 总任务节点数
    % 这样即使所有任务都单独派车（最坏情况），资源池也够用
    v_out.count = total_task_nodes; 
    
    % 补充缺失字段
    v_out.speed_km_min = v_in.speed / 60; % 计算 KM/Min
    v_out.speed = v_out.speed_km_min;     % [关键修复] 显式更新 speed 字段，覆盖原来的 60
    
    v_out.var_cost_frozen = v_in.cost_frozen;
    v_out.var_cost_cold = v_in.cost_chilled;
    v_out.fixed_cost = v_in.fixed_cost + v_in.driver_cost;
    
    Vehicles = [Vehicles, v_out];
end

% =========================================================================
% 6. 一次性求解
% =========================================================================
fprintf('\n======================================================\n');
fprintf('启动一次性全局优化 (Scale: %d Nodes)\n', num_nodes);
fprintf('这可能需要几分钟，请耐心等待...\n');
fprintf('======================================================\n');

[single_sol, single_cost, Routes] = VRP_Solver_CG(Graph, Vehicles);

fprintf('\n全月计划生成完毕。\n');

% =========================================================================
% [新增] 7. 调用保存与绘图模块
% =========================================================================
fprintf('正在生成报表和绘图...\n');
% Month 模式下，Routes 包含全月路径，Graph 是全月大图
save_vrp_results('month', single_sol, Routes, Graph, 'solutions/by_month', vehicle_info_raw);


% --- 辅助函数：距离计算 ---
function d = get_geo_distance(lat1, lon1, lat2, lon2)
    R = 6371; 
    dLat = deg2rad(lat2 - lat1);
    dLon = deg2rad(lon2 - lon1);
    a = sin(dLat/2)^2 + cos(deg2rad(lat1)) * cos(deg2rad(lat2)) * sin(dLon/2)^2;
    c = 2 * atan2(sqrt(a), sqrt(1-a));
    d = R * c * 1.2; 
end