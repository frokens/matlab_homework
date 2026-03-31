function [daily_problems, vehicle_info] = load_logistics_data()
    % LOAD_LOGISTICS_DATA 从Excel提取多天、多车型的VRP数据
    % [修复版 V2] 增加对空值、格式错误的兜底处理，防止 0x0 空数组导致的崩溃
    
    %% 1. 读取所有 Sheet 数据
    try
        % 屏蔽表头变量名警告
        opts = detectImportOptions("data/配送门店信息.xlsx", 'Sheet', '配送门店信息');
        opts.VariableNamingRule = 'preserve'; 
        stores_table = readtable("data/配送门店信息.xlsx", opts);
        
        opts_d = detectImportOptions("data/门店需求量信息.xlsx", 'Sheet', '门店需求量信息');
        opts_d.VariableNamingRule = 'preserve';
        demands_table = readtable("data/门店需求量信息.xlsx", opts_d);
        
    catch
        error('无法读取Excel文件，请检查 "data" 目录下文件名和Sheet名称是否正确。');
    end

   %% 2. 处理车辆信息 (硬编码 + 日志)
    % 【修改说明】直接填入参数，跳过 Excel 解析，防止格式错误
    vehicle_info = struct();
    
    % --- 车型 1: 4.2米冷藏车 ---
    vehicle_info(1).type = "4.2米冷藏车";
    % 载重: 2吨 -> 2000 kg
    vehicle_info(1).capacity = 2 * 1000;          
    % 成本: 0.005 元/T/KM -> 0.000005 元/kg/km (保持除以1000的逻辑)
    vehicle_info(1).cost_frozen = 0.005 / 1000;   
    vehicle_info(1).cost_chilled = 0.0035 / 1000; 
    % 固定成本
    vehicle_info(1).fixed_cost = 55;              % 元/日
    vehicle_info(1).driver_cost = 400;            % 元/车
    % 速度
    vehicle_info(1).speed = 60;                   % KM/H
    
    % --- 车型 2: 9.6米冷藏车 ---
    vehicle_info(2).type = "9.6米冷藏车";
    % 载重: 14吨 -> 14000 kg
    vehicle_info(2).capacity = 14 * 1000;         
    % 成本
    vehicle_info(2).cost_frozen = 0.003 / 1000;   
    vehicle_info(2).cost_chilled = 0.002 / 1000;  
    % 固定成本
    vehicle_info(2).fixed_cost = 85;              % 元/日
    vehicle_info(2).driver_cost = 600;            % 元/车
    % 速度
    vehicle_info(2).speed = 50;                   % KM/H

    % --- [LOG] 打印车辆参数 ---
    fprintf('\n========== [LOG] 车辆参数检查 ==========\n');
    for v = 1:length(vehicle_info)
        total_fixed = vehicle_info(v).fixed_cost + vehicle_info(v).driver_cost;
        fprintf('车型 ID: %d | 名称: %s\n', v, vehicle_info(v).type);
        fprintf('  -> 物理属性: 载重 = %.0f kg, 速度 = %.0f km/h\n', ...
            vehicle_info(v).capacity, vehicle_info(v).speed);
        fprintf('  -> 固定成本: %.2f 元 (车辆: %.0f + 司机: %.0f)\n', ...
            total_fixed, vehicle_info(v).fixed_cost, vehicle_info(v).driver_cost);
        fprintf('  -> 变动费率: 冷冻 = %.8f, 冷藏 = %.8f (元/kg/km)\n', ...
            vehicle_info(v).cost_frozen, vehicle_info(v).cost_chilled);
        fprintf('----------------------------------------\n');
    end
    fprintf('\n');

    %% 3. 构建基础图 (Nodes & Graph)
    depot_lat = 31.500049; depot_lon = 120.454213; depot_name = "无锡总仓";

    store_names = table2array(stores_table(:, 2)); 
    lons = table2array(stores_table(:, 3));
    lats = table2array(stores_table(:, 4));
    time_windows_str = table2array(stores_table(:, 5));
    time_attrs = table2array(stores_table(:, 6));

    num_stores = length(store_names);
    num_nodes = num_stores + 1;

    all_lats = [depot_lat; lats];
    all_lons = [depot_lon; lons];
    node_names = [depot_name; string(store_names)];

    % 计算距离矩阵
    dist_matrix = zeros(num_nodes, num_nodes);
    for i = 1:num_nodes
        for j = 1:num_nodes
            if i ~= j
                dist_matrix(i,j) = get_geo_distance(all_lats(i), all_lons(i), all_lats(j), all_lons(j));
            end
        end
    end

    % 解析时间窗口 (分钟制)
    base_time_windows = zeros(num_nodes, 3); 
    base_time_windows(1, :) = [0, 24*60, 0]; % Depot
    
    for i = 1:num_stores
        node_idx = i + 1;
        try
            tw_str = string(time_windows_str{i}); 
            parts = split(tw_str, '-');
            
            s_part = split(parts(1), ':'); s_min = str2double(s_part(1))*60 + str2double(s_part(2));
            e_part = split(parts(2), ':'); e_min = str2double(e_part(1))*60 + str2double(e_part(2));
            
            is_night = contains(string(time_attrs{i}), '夜配');
            
            if is_night
                start_min_val = s_min; 
                end_min_val = e_min + 1440; 
            else
                start_min_val = s_min;
                end_min_val = e_min;
            end
            base_time_windows(node_idx, :) = [start_min_val, end_min_val, is_night];
        catch
            warning('门店 %s 时间窗解析失败，使用默认 08:00-20:00', store_names{i});
            base_time_windows(node_idx, :) = [480, 1200, 0];
        end
    end

    %% 4. 按日期提取需求
    raw_dates = string(table2array(demands_table(:, 1)));
    unique_dates = unique(raw_dates);
    daily_problems = cell(length(unique_dates), 1);
    
    store_to_idx = containers.Map(string(store_names), 2:num_nodes);

    for d = 1:length(unique_dates)
        curr_date = unique_dates(d);
        day_mask = strcmp(raw_dates, curr_date);
        day_data = demands_table(day_mask, :);
        
        current_demands = zeros(num_nodes, 2); 
        
        for k = 1:height(day_data)
            s_name = string(table2array(day_data(k, 2))); 
            if isKey(store_to_idx, s_name)
                idx = store_to_idx(s_name);
                
                % 使用 safe_extract 的简化版逻辑处理需求
                f_val_raw = table2array(day_data(k, 3));
                c_val_raw = table2array(day_data(k, 4));
                
                f_val = parse_num(f_val_raw);
                c_val = parse_num(c_val_raw);
                
                current_demands(idx, 1) = current_demands(idx, 1) + f_val * 1000; 
                current_demands(idx, 2) = current_demands(idx, 2) + c_val * 1000;
            end
        end
        
        problem.date = curr_date;
        problem.num_nodes = num_nodes;
        problem.dist_matrix = dist_matrix;
        problem.demands = current_demands; 
        problem.time_windows = base_time_windows;
        problem.node_names = node_names;
        problem.coords = [all_lats, all_lons];
        
        daily_problems{d} = problem;
    end
    %% 5. [新增] 全局统计日志
    fprintf('========== [LOG] 图与任务数据统计 ==========\n');
    fprintf('1. 基础网络信息:\n');
    fprintf('   - 物理节点总数: %d (含仓库 1 个)\n', num_nodes);
    fprintf('   - 距离矩阵维度: %d x %d\n', size(dist_matrix,1), size(dist_matrix,2));
    fprintf('   - 仓库坐标: (%.6f, %.6f)\n', depot_lat, depot_lon);
    
    fprintf('2. 每日任务概况 (共 %d 天):\n', length(daily_problems));
    for d = 1:length(daily_problems)
        p = daily_problems{d};
        
        % 计算当天的统计数据
        total_f = sum(p.demands(:,1)); % 冷冻总需求
        total_c = sum(p.demands(:,2)); % 冷藏总需求
        active_stores = sum(sum(p.demands, 2) > 0); % 有需求的门店数
        night_orders = sum(p.time_windows(:,3) == 1); % 夜配订单数
        
        fprintf('   [Day %d] %s:\n', d, p.date);
        fprintf('     - 需配送门店数: %d / %d\n', active_stores, p.num_nodes-1);
        fprintf('     - 货物总量: %.2f kg (冷冻: %.2f, 冷藏: %.2f)\n', ...
            total_f + total_c, total_f, total_c);
        fprintf('     - 夜配门店数: %d\n', night_orders);
    end
    fprintf('==============================================\n\n');
end

%% --- 辅助函数：安全提取数值 ---
function val = safe_extract(row, col_idx, field_name, default_val)
    % 尝试从 table row 的指定列提取数值
    % 如果是字符串，尝试正则提取数字
    % 如果提取结果为空或 NaN，返回默认值
    
    try
        raw_val = table2array(row(:, col_idx));
        val = parse_num(raw_val);
    catch
        val = [];
    end
    
    if isempty(val) || isnan(val)
        % 尝试降级：如果 col_idx 超出范围或列名不对，也返回默认值
        warning('无法从第 %d 列提取 %s，使用默认值: %f', col_idx, field_name, default_val);
        val = default_val;
    end
end

function num = parse_num(raw)
    if isnumeric(raw)
        num = raw;
    else
        % 字符串处理：提取第一个数字（支持小数）
        str = string(raw);
        match = regexp(str, '[\d\.]+', 'match', 'once');
        if isempty(match)
            num = [];
        else
            num = str2double(match);
        end
    end
end

function d = get_geo_distance(lat1, lon1, lat2, lon2)
    R = 6371; 
    dLat = deg2rad(lat2 - lat1);
    dLon = deg2rad(lon2 - lon1);
    a = sin(dLat/2)^2 + cos(deg2rad(lat1)) * cos(deg2rad(lat2)) * sin(dLon/2)^2;
    c = 2 * atan2(sqrt(a), sqrt(1-a));
    d = R * c * 1.2; 
end