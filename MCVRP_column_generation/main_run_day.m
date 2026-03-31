%% main_run.m - VRP 优化主程序
clc; clear; close all;

% 1. 设置文件名 (文件在当前目录的 data 子文件夹中)

% 2. 调用数据加载模块
fprintf('正在从 Excel 读取数据...\n');
% 注意：确保 load_logistics_data.m 在路径中
[daily_problems, vehicle_info_raw] = load_logistics_data();

% 3. 遍历每一天的数据进行求解
num_days = length(daily_problems);

AllSolutions = cell(num_days, 1);
AllRoutes = cell(num_days, 1);
AllGraphs = cell(num_days, 1);
final_costs = zeros(num_days, 1);

for d = 1:num_days
    problem = daily_problems{d};
    

    % 筛选有需求或是仓库的节点索引
    total_demands = sum(problem.demands, 2); 
    
    % 生成掩码: 需求>0 或 节点是仓库(索引1)
    valid_mask = (total_demands > 0);
    valid_mask(1) = true; % 强制保留仓库，否则无法构建路径
    
    valid_idx = find(valid_mask);

    % 2. 构建子问题结构体
    sub_problem = problem;
    sub_problem.num_nodes = length(valid_idx);
    
    % 直接使用 valid_idx 提取，无需偏移
    sub_problem.node_names = problem.node_names(valid_idx);
    sub_problem.coords = problem.coords(valid_idx, :);
    sub_problem.dist_matrix = problem.dist_matrix(valid_idx, valid_idx);
    
    % [重要] 需求矩阵直接提取对应行，保持 Nx2 格式 (含仓库)
    % 这样 adapter_data 中的 prob.demands(:, 1) 才能正确生成 Nx1 的向量
    sub_problem.demands = problem.demands(valid_idx, :); 
    
    sub_problem.time_windows = problem.time_windows(valid_idx, :);

    fprintf('\n======================================================\n');
    fprintf('正在优化日期: %s (包含 %d 个节点)\n', problem.date, sub_problem.num_nodes);
    fprintf('======================================================\n');

    % 然后传入 sub_problem 进行求解
    [Graph, Vehicles] = adapter_data(sub_problem, vehicle_info_raw);
    

    % 5. 调用列生成求解器
    % 结果将直接打印并在内部绘图,返回一次的成本
    [single_sol, single_cost, single_routes] = VRP_Solver_CG(Graph, Vehicles);
    
    % [新增] 存入容器
    AllSolutions{d} = single_sol;
    AllRoutes{d} = single_routes; % 需保存列池，否则无法知道路径详情
    AllGraphs{d} = Graph;         % 保存当天的图用于绘图
    final_costs(d) = single_cost;

    fprintf('日期 %s 优化完成。按任意键继续下一天...\n', problem.date);
    pause(1); % 暂停一下以便查看结果
end

fprintf('\n所有日期优化完成！\n');
fprintf('整月最终成本: %.2f\n', sum(final_costs));

fprintf('正在生成报表和绘图...\n');
save_vrp_results('day', AllSolutions, AllRoutes, AllGraphs, 'solutions/by_day', vehicle_info_raw);

%% --- 数据适配器函数 (连接 Loader 和 Solver 的桥梁) ---
function [Graph, Vehicles] = adapter_data(prob, veh_raw)
    % 1. Graph 转换
    Graph.num_nodes = prob.num_nodes;
    Graph.node_names = prob.node_names;
    Graph.coords = prob.coords;
    Graph.dist_matrix = prob.dist_matrix; % 单位: KM
    
    % 需求 (Loader 输出是 Nx2 矩阵: [Frozen, Chilled])
    Graph.demands_frozen = prob.demands(:, 1);
    Graph.demands_cold   = prob.demands(:, 2);
    
    % 时间窗 (Loader 输出: [Start, End, IsNight])
    Graph.time_windows = prob.time_windows(:, 1:2); % 只取起止时间
    Graph.time_windows(1, 2) = 1e9;

    Graph.is_night = prob.time_windows(:, 3);       % 记录是否夜配
    
    % 服务时间 (假设卸货需要 30 分钟，Depot 为 0)
    Graph.service_times = repmat(30, Graph.num_nodes, 1);
    Graph.service_times(1) = 0; 
   
    % 停靠车辆最大保鲜时间减少惩罚
    Graph.stop_time_penalties = repmat(30, Graph.num_nodes, 1); % 停靠一次，会造成车辆的保鲜时间减少，惩罚30分钟
    Graph.stop_time_penalties(1) = 0; % 仓库不惩罚

    % 停靠成本 (根据 Excel: 白天40，夜间60)
    Graph.stop_costs = zeros(Graph.num_nodes, 1);
    for i = 2:Graph.num_nodes
        if Graph.is_night(i) == 1
            Graph.stop_costs(i) = 60;
        else
            Graph.stop_costs(i) = 40;
        end
    end
    
    % 2. Vehicles 转换
    num_types = length(veh_raw);
    Vehicles = struct([]);
    for k = 1:num_types
        v_in = veh_raw(k);
        v_out.id = k;
        v_out.name = v_in.type;
        v_out.capacity = v_in.capacity; % kg
        
        % 成本参数
        v_out.fixed_cost = v_in.fixed_cost + v_in.driver_cost; % 固定 + 司机
        v_out.var_cost_frozen = v_in.cost_frozen; % 元/kg/km (注意Loader里需确保单位)
        v_out.var_cost_cold = v_in.cost_chilled;   % 元/kg/km
        
        % 速度: KM/H -> KM/Min (因为时间窗是分钟)
        v_out.speed_km_min = v_in.speed / 60; 
        
        % 约束
        v_out.max_duration = 15*60; % 最大行驶时间(分钟)
        v_out.earliest_start = 0; % 相对时间
        v_out.count = 50; % 假设每种车有50辆可用
        
        Vehicles = [Vehicles, v_out];
    end
end