function save_vrp_results(run_mode, AllSolutions, AllRoutes, AllGraphs, output_folder, VehicleInfo)
    % SAVE_VRP_RESULTS (最终增强版 - 物理时间修复 + 路径详情优化) 
    % 1. Summary 增加每日详细统计模块 + 停靠惩罚参数
    % 2. Day Sheet 重新计算物理结束时间和物理时长 (排除虚拟惩罚)
    % 3. Path 字符串优化：增加节点到达时间显示，并在箭头中体现等待时长
    
    if ~exist(output_folder, 'dir')
        mkdir(output_folder);
    end
    pic_folder = fullfile(output_folder, 'picture');
    if ~exist(pic_folder, 'dir')
        mkdir(pic_folder);
    end
    
    excel_filename = fullfile(output_folder, 'scheduling_result.xlsx');
    
    %% 1. 数据统一化 (Data Unification)
    GlobalRoutes = [];
    fprintf('正在统一处理调度数据 (Mode: %s)...\n', run_mode);
    
    if strcmp(run_mode, 'day')
        num_days_run = length(AllRoutes);
        for d = 1:num_days_run
            sol = AllSolutions{d};
            routes_pool = AllRoutes{d};
            if isempty(sol), continue; end
            selected_idx = find(sol > 0.5);
            active_routes = routes_pool(selected_idx);
            
            day_offset = (d - 1) * 1440;
            
            for r = 1:length(active_routes)
                rt = active_routes(r);
                rt.start_time = rt.start_time + day_offset; 
                rt.origin_day = d; 
                GlobalRoutes = [GlobalRoutes; rt];
            end
        end
        
        % 提取惩罚参数 (取第一天的数据作为样本)
        if ~isempty(AllGraphs) && ~isempty(AllGraphs{1})
            penalty_sample = max(AllGraphs{1}.stop_time_penalties);
        else
            penalty_sample = 0;
        end
        
    elseif strcmp(run_mode, 'month')
        sol = AllSolutions;
        routes_pool = AllRoutes;
        if ~isempty(sol)
            selected_idx = find(sol > 0.5);
            GlobalRoutes = routes_pool(selected_idx);
        end
        
        % 提取惩罚参数
        if ~isempty(AllGraphs)
            penalty_sample = max(AllGraphs.stop_time_penalties);
        else
            penalty_sample = 0;
        end
    end
    
    total_routes_count = length(GlobalRoutes);
    fprintf('  -> 共提取有效路径 %d 条。\n', total_routes_count);

    %% 2. 计算最大并发车辆数
    Total_Timeline_Events = [];
    total_cost_all = 0;
    
    for r = 1:total_routes_count
        rt = GlobalRoutes(r);
        total_cost_all = total_cost_all + rt.cost;
        % 注意：这里的 duration 包含惩罚，但在计算并发时，作为保守估计暂时保留
        Total_Timeline_Events = [Total_Timeline_Events; rt.start_time, 1];
        Total_Timeline_Events = [Total_Timeline_Events; (rt.start_time + rt.duration), -1];
    end
    
    max_fleet_size = 0;
    if ~isempty(Total_Timeline_Events)
        [~, sort_idx] = sortrows(Total_Timeline_Events, [1, 2]); 
        sorted_events = Total_Timeline_Events(sort_idx, :);
        current_vehicles = 0;
        for i = 1:size(sorted_events, 1)
            current_vehicles = current_vehicles + sorted_events(i, 2);
            if current_vehicles > max_fleet_size
                max_fleet_size = current_vehicles;
            end
        end
    end
    
    %% 3. 按“天”重组数据
    max_time = 0;
    if ~isempty(GlobalRoutes)
        % 粗略估算天数范围
        max_time = max([GlobalRoutes.start_time] + [GlobalRoutes.duration]);
    end
    total_days_span = ceil(max_time / 1440);
    if total_days_span == 0, total_days_span = 1; end
    
    ParsedData = struct();
    
    for d = 1:total_days_span
        day_start_min = (d - 1) * 1440;
        day_end_min   = d * 1440;
        
        day_routes_idx = find([GlobalRoutes.start_time] >= day_start_min & ...
                              [GlobalRoutes.start_time] < day_end_min);
        day_routes = GlobalRoutes(day_routes_idx);
        
        ParsedData(d).date_name = sprintf('Day_%d', d);
        ParsedData(d).routes = day_routes;
        ParsedData(d).cost = sum([day_routes.cost]);
        
        ParsedData(d).total_hours_physical = 0; 
        ParsedData(d).trip_count = length(day_routes);
        
        if strcmp(run_mode, 'day') && d <= length(AllGraphs)
            ParsedData(d).graph = AllGraphs{d};
        elseif strcmp(run_mode, 'month')
            ParsedData(d).graph = AllGraphs; 
        else
            ParsedData(d).graph = [];
        end
    end

    %% 4. 生成 Summary Sheet
    summary_data = table();
    summary_data.Metric = {
        'Run Mode'; 
        'Total Simulation Days'; 
        'Total Cost (RMB)'; 
        'Min Fleet Size Required';
        '-----------------';
        'Parameter Settings';
        'Vehicle Types';
        'Capacity (kg)';
        'Max Duration (min)';
        'Speed (km/h)';
        'Fixed Cost (RMB)';
        'Stop Time Penalty (min)'
        };
    
    if isempty(VehicleInfo)
         v_types = 'N/A'; v_caps = 'N/A'; v_durs = 'N/A'; v_speeds = 'N/A'; v_fixed = 'N/A';
    else
        v_types = strjoin([VehicleInfo.type], ' | ');
        v_caps  = strjoin(string([VehicleInfo.capacity]), ' | ');
        if isfield(VehicleInfo, 'max_duration')
            v_durs = strjoin(string([VehicleInfo.max_duration]), ' | ');
        else
            v_durs = '900 (Default)';
        end
        v_speeds = strjoin(string([VehicleInfo.speed]), ' | ');
        v_fixed  = strjoin(string([VehicleInfo.fixed_cost] + [VehicleInfo.driver_cost]), ' | ');
    end

    summary_data.Value = {
        run_mode; 
        total_days_span; 
        total_cost_all; 
        max_fleet_size;
        '-----------------';
        '(See Below)';
        v_types;
        v_caps;
        v_durs;
        v_speeds;
        v_fixed;
        penalty_sample
        };
    
    writetable(summary_data, excel_filename, 'Sheet', 'Summary', 'Range', 'A1');
    
    %% 5. 生成每日详情 Sheet 并 绘图
    fprintf('正在生成 Excel 详情页和路线图...\n');
    
    for d = 1:length(ParsedData)
        data = ParsedData(d);
        routes = data.routes;
        G = data.graph;
        
        if isempty(routes)
            continue; 
        end
        
        % --- 5.1 准备 Excel 表格数据 ---
        num_r = length(routes);
        
        col_id = (1:num_r)';
        col_veh = strings(num_r, 1); 
        col_start_str = strings(num_r, 1);
        col_end_str   = strings(num_r, 1); 
        col_dur_hour  = zeros(num_r, 1);   
        col_cost = zeros(num_r, 1);
        col_path = strings(num_r, 1);
        
        total_phys_hours_day = 0;
        
        for r = 1:num_r
            rt = routes(r);
            
            % 车型信息
            v_idx = rt.vehicle_idx;
            v_name = sprintf('Type_%d', v_idx);
            v_speed_min = 1.0; 
            if ~isempty(VehicleInfo) && v_idx <= length(VehicleInfo)
                v_name = VehicleInfo(v_idx).type;
                if isfield(VehicleInfo(v_idx), 'speed')
                    v_speed_min = VehicleInfo(v_idx).speed / 60; 
                elseif isfield(VehicleInfo(v_idx), 'speed_km_min')
                    v_speed_min = VehicleInfo(v_idx).speed_km_min;
                end
            end
            col_veh(r) = v_name;
            
            % Start Time
            col_start_str(r) = format_min_global(rt.start_time); 
            
            % =============================================================
            % [核心逻辑] 物理仿真 & 路径字符串构建 (Simulate & Build String)
            % =============================================================
            
            curr_time = rt.start_time;
            
            % 初始化路径字符串 (起点)
            start_node_idx = rt.path(1);
            if ~isempty(G) && isfield(G, 'node_names')
                path_str = string(G.node_names{start_node_idx});
            else
                path_str = string(start_node_idx);
            end
            
            if ~isempty(G) && isfield(G, 'dist_matrix')
                % 模拟路径
                for k = 1:length(rt.path)-1
                    u = rt.path(k);
                    v = rt.path(k+1);
                    
                    % 1. 行驶
                    dist = G.dist_matrix(u, v);
                    travel = dist / v_speed_min;
                    arrival = curr_time + travel;
                    
                    % 2. 等待 (Wait)
                    win_start = -1e9; 
                    if isfield(G, 'time_windows')
                        win_start = G.time_windows(v, 1);
                    end
                    
                    % 如果到达早于时间窗，则需要等待
                    wait_time = max(0, win_start - arrival);
                    start_service = max(arrival, win_start);
                    
                    % 3. 构建箭头字符串 (含等待信息)
                    arrow_str = " -> ";
                    if wait_time > 1 % 如果等待超过1分钟，显示等待时间
                         wait_h = wait_time / 60;
                         arrow_str = sprintf(" -(等待:%.1fh)> ", wait_h);
                         fprintf('  [Info] Route %d: Node %d to %d has waiting time %.1f min.\n', r, u, v, wait_time);
                    end
                    
                    % 4. 构建节点字符串 (含时间信息)
                    node_name = "";
                    if isfield(G, 'node_names') && v <= length(G.node_names)
                         node_name = G.node_names{v};
                    else
                         node_name = string(v);
                    end
                    
                    % 格式化时间 (HH:MM)
                    time_label = "";
                    if v ~= 1 % 如果不是回仓库，显示到达/服务时间
                        time_str = format_time_simple(start_service);
                        time_label = sprintf("(%s)", time_str);
                    end
                    
                    % 拼接
                    path_str = path_str + arrow_str + node_name + time_label;
                    
                    % 5. 服务 (Update Time)
                    svc_time = 0;
                    if isfield(G, 'service_times')
                        svc_time = G.service_times(v);
                    end
                    curr_time = start_service + svc_time;
                end
                
                physical_end_time = curr_time;
                physical_duration = physical_end_time - rt.start_time;
                
            else
                % 无图数据回退
                physical_end_time = rt.start_time + rt.duration;
                physical_duration = rt.duration;
                path_str = "No Graph Data";
            end
            
            col_end_str(r) = format_min_global(physical_end_time);
            col_dur_hour(r) = round(physical_duration / 60, 2);
            col_cost(r) = round(rt.cost, 2);
            col_path(r) = path_str;
            
            total_phys_hours_day = total_phys_hours_day + col_dur_hour(r);
        end
        
        ParsedData(d).total_hours_physical = total_phys_hours_day;
        
        T_day = table(col_id, col_veh, col_start_str, col_end_str, col_dur_hour, col_cost, col_path, ...
            'VariableNames', {'RouteID', 'Vehicle', 'StartTime', 'EndTime', 'Physical_Duration_Hour', 'Cost', 'Path'});
        
        sheet_name = data.date_name;
        writetable(T_day, excel_filename, 'Sheet', sheet_name);
        
        % --- 5.2 绘图 ---
        f = figure('Visible', 'off'); 
        hold on; axis equal;
        
        all_nodes = [];
        for k = 1:length(routes)
            all_nodes = [all_nodes; double(routes(k).path(:))];
        end
        visited_nodes = unique(all_nodes);
        if ~ismember(1, visited_nodes), visited_nodes = [1; visited_nodes(:)]; end
        
        if ~isempty(G) && isfield(G, 'coords') && ~isempty(G.coords)
            depot_pos = G.coords(1, :);
            plot(depot_pos(2), depot_pos(1), 'ks', 'MarkerSize', 10, 'MarkerFaceColor', 'r');
            cust_nodes = visited_nodes(visited_nodes ~= 1);
            if ~isempty(cust_nodes)
                cust_nodes = cust_nodes(cust_nodes <= size(G.coords, 1));
                if ~isempty(cust_nodes)
                    scatter(G.coords(cust_nodes, 2), G.coords(cust_nodes, 1), 20, 'b', 'filled');
                end
            end
            colors = lines(num_r);
            for r = 1:num_r
                rt = routes(r);
                path_idxs = rt.path;
                path_idxs = path_idxs(path_idxs <= size(G.coords, 1));
                pts = G.coords(path_idxs, :);
                plot(pts(:, 2), pts(:, 1), '-', 'Color', colors(r, :), 'LineWidth', 1.5);
            end
            title(sprintf('%s (Cost: %.2f)', data.date_name, data.cost));
            img_name = fullfile(pic_folder, sprintf('%s_route.png', data.date_name));
            saveas(f, img_name);
        end
        close(f);
    end
    
    % --- 补充写入 Summary Part B ---
    daily_stats_rows = cell(length(ParsedData), 4);
    for d = 1:length(ParsedData)
        daily_stats_rows{d, 1} = ParsedData(d).date_name;
        daily_stats_rows{d, 2} = ParsedData(d).trip_count;
        daily_stats_rows{d, 3} = round(ParsedData(d).cost, 2);
        daily_stats_rows{d, 4} = round(ParsedData(d).total_hours_physical, 2);
    end
    T_DailyStats = cell2table(daily_stats_rows, ...
        'VariableNames', {'Day', 'Trips_Count', 'Total_Cost', 'Total_Physical_Hours'});
    writetable(T_DailyStats, excel_filename, 'Sheet', 'Summary', 'Range', 'D1');
    
    fprintf('结果已保存至: %s\n', output_folder);
end

function s = format_min_global(m)
    d = floor(m / 1440) + 1;
    rem = mod(m, 1440);
    hh = floor(rem / 60);
    mm = round(mod(rem, 60));
    s = sprintf('D%d %02d:%02d', d, hh, mm);
end

function s = format_time_simple(m)
    % 简短格式 HH:MM，用于路径字符串
    rem = mod(m, 1440);
    hh = floor(rem / 60);
    mm = round(mod(rem, 60));
    s = sprintf('%02d:%02d', hh, mm);
end