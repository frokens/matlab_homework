%% check_travel_times.m - 检验直达配送的时间可行性


% 1. 加载数据
fprintf('正在读取数据...\n');
[daily_problems, vehicle_info_raw] = load_logistics_data();

% 取第一天的数据做测试
problem = daily_problems{1};
[Graph, Vehicles] = adapter_data_local(problem, vehicle_info_raw);

fprintf('\n========== 直达往返时间检验 (Day 1) ==========\n');
fprintf('仓库位置: (%f, %f)\n', Graph.coords(1,1), Graph.coords(1,2));
fprintf('车辆最大行驶限时: %d 分钟 (%.1f 小时)\n', Vehicles(1).max_duration, Vehicles(1).max_duration/60);
fprintf('----------------------------------------------------------------\n');
fprintf('%-6s | %-12s | %-10s | %-10s | %-10s\n', 'ID', '门店', '单程距离(km)', '9.6米车单程(h)', '状态');
fprintf('----------------------------------------------------------------\n');

count_infeasible = 0;
speed_9_6 = Vehicles(2).speed_km_min; % 9.6米车速度 (km/min)

for i = 2:Graph.num_nodes
    dist_out = Graph.dist_matrix(1, i);
    
    % 单程时间 (分钟) + 卸货时间 (30分钟)
    total_time_min = dist_out / speed_9_6 + Graph.service_times(i);
    total_time_hour = total_time_min / 60;
    
    status = 'OK';
    if total_time_min > Vehicles(2).max_duration
        status = '[超时]';
        count_infeasible = count_infeasible + 1;
    end
    
    fprintf('%-6d | %-12s | %-10.1f | %-10.1f | %s\n', ...
        i, Graph.node_names(i), dist_out, total_time_hour, status);
end

fprintf('----------------------------------------------------------------\n');
fprintf('总结: 共 %d 个门店，其中 %d 个门店仅"直达单程"就已超过小时限制。\n', ...
    Graph.num_nodes-1, count_infeasible);
fprintf('==============================================================\n');


%% 复制 main_run.m 中的 adapter 以便独立运行
function [Graph, Vehicles] = adapter_data_local(prob, veh_raw)
    Graph.num_nodes = prob.num_nodes;
    Graph.node_names = prob.node_names;
    Graph.coords = prob.coords;
    Graph.dist_matrix = prob.dist_matrix; 
    Graph.service_times = repmat(30, Graph.num_nodes, 1);
    Graph.service_times(1) = 0; 
    
    num_types = length(veh_raw);
    Vehicles = struct([]);
    for k = 1:num_types
        v_in = veh_raw(k);
        v_out.speed_km_min = v_in.speed / 60; 
        v_out.max_duration = 1000; % 8小时
        Vehicles = [Vehicles, v_out];
    end
end