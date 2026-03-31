function [delta_opt, fval, exitflag, output, elapsed_time] = flight_solution(use_custom_sqp)
% 飞行管理问题 - SQP 非线性规划求解
    % 算法：Sequential Quadratic Programming (SQP)
    % 目标：最小化角度调整幅度的平方和
    % 约束：任意两机最小距离 >= 8km
    %       新进入飞机在飞出边界时与其他飞机距离 > 60km            
    % =========================================================================
    %
    % 输入:
    %   use_custom_sqp - 布尔值，true=使用自定义SQP，false=使用MATLAB官方fmincon
    % 输出:
    %   delta_opt     - 最优角度调整量 (弧度)
    %   fval          - 最优目标函数值
    %   exitflag      - 退出标志
    %   output        - 求解器输出信息
    %   elapsed_time  - 求解耗时(秒)
    % =========================================================================
    
    if nargin < 1
        use_custom_sqp = false; % 默认使用官方求解器
    end


    %% 1. 问题初始化
    % 飞机初始状态 [x, y, 初始角度(度)]
    % 前5行为原有飞机，第6行为新进入飞机
    plane_data = [
        150, 140, 243;
        85,  85,  236;
        150, 155, 220.5;
        145, 50,  159;
        130, 150, 230;
        0,   0,   52
    ];

    num_planes = size(plane_data, 1);
    v = 800;             % 飞行速度 km/h
    safe_dist = 8;       % 安全距离 km
    max_adjust_deg = 30; % 最大调整幅度 (度)
    boundary_safe_dist = 60; % 新进入飞机边界安全距离 (km)
    
    x0 = plane_data(:, 1);
    y0 = plane_data(:, 2);
    theta_init_deg = plane_data(:, 3);
    theta_init_rad = deg2rad(theta_init_deg);

    %% 2. 优化问题设置
    % 决策变量 x: 6架飞机的角度调整量 (弧度)
    % 初始猜测: 所有飞机都不调整 (0向量)
    x_start = zeros(num_planes, 1);

    % 变量上下界 (Bounds): [-30度, +30度] 转弧度
    lb = -deg2rad(max_adjust_deg) * ones(num_planes, 1);
    ub =  deg2rad(max_adjust_deg) * ones(num_planes, 1);

    %% 3. 调用求解器
    fprintf('\n========================================\n');
    if use_custom_sqp
        fprintf('使用自定义 SQP 求解器...\n');
        fprintf('========================================\n');
        
        % 自定义SQP求解器选项
        options_custom = struct();
        options_custom.MaxIterations = 100;
        options_custom.OptimalityTolerance = 1e-6;
        options_custom.ConstraintTolerance = 1e-6;
        options_custom.StepTolerance = 1e-10;
        options_custom.Display = 'iter';
        
        tic;
        [delta_opt, fval, exitflag, output] = sqp_solver(...
            @objective_func, ...
            x_start, ...
            lb, ub, ...
            @(x) nonlin_constraint(x, x0, y0, theta_init_rad, v, safe_dist, boundary_safe_dist), ...
            options_custom);
        elapsed_time = toc;
        
    else
        fprintf('使用 MATLAB 官方 fmincon (SQP)...\n');
        fprintf('========================================\n');
        
        % MATLAB官方fmincon选项
        options_matlab = optimoptions('fmincon', ...
            'Algorithm', 'sqp', ...
            'Display', 'iter', ...
            'MaxFunctionEvaluations', 5000, ...
            'StepTolerance', 1e-10, ...
            'ConstraintTolerance', 1e-6);
        
        tic;
        [delta_opt, fval, exitflag, output] = fmincon(...
            @objective_func, ...
            x_start, ...
            [], [], ...
            [], [], ...
            lb, ub, ...
            @(x) nonlin_constraint(x, x0, y0, theta_init_rad, v, safe_dist, boundary_safe_dist), ...
            options_matlab);
        elapsed_time = toc;
    end

    %% 4. 结果处理与输出
    fprintf('\n========================================\n');
    fprintf('求解完成! 耗时: %.4f 秒\n', elapsed_time);
    fprintf('========================================\n');
    
    if exitflag > 0
        fprintf('[成功] 找到最优解！\n');
    else
        fprintf('[警告] 求解可能未收敛 (ExitFlag: %d)\n', exitflag);
    end
    
    fprintf('目标函数值: %.6e\n', fval);
    if isfield(output, 'iterations')
        fprintf('迭代次数: %d\n', output.iterations);
    end
    if isfield(output, 'funcCount')
        fprintf('函数评估次数: %d\n', output.funcCount);
    end

    % 计算最终角度
    final_theta_rad = theta_init_rad + delta_opt;
    final_theta_deg = mod(rad2deg(final_theta_rad), 360); % 归一化到 0-360
    delta_deg = rad2deg(delta_opt);

    % 打印表格
    fprintf('\n------------------------------------------------------\n');
    fprintf('飞机ID | 初始位置  | 原方向(°) | 调整量(°) | 新方向(°)\n');
    fprintf('------------------------------------------------------\n');
    for i = 1:num_planes
        fprintf('  %d    | (%3d,%3d) | %8.2f  | %8.4f  | %8.2f\n', ...
            i, x0(i), y0(i), theta_init_deg(i), delta_deg(i), final_theta_deg(i));
    end
    fprintf('------------------------------------------------------\n\n');

end

%% =========================================================================
%  目标函数：最小化调整量的平方和 (凸函数)
%  J = sum( delta_theta_i^2 )
% =========================================================================
function f = objective_func(delta)
    f = sum(delta.^2);
end

% =========================================================================
function [c, ceq] = nonlin_constraint(delta, x0, y0, theta_init, v, safe_dist, boundary_safe_dist)
    num_planes = length(x0);
    
    % *** 预分配固定大小的约束向量 ***
    % Part A: C(6,2) = 15 个两两避障约束
    % Part B: 当飞机6离开时 距离其他5个飞机距离 > 60km 约束 
    num_constraints = nchoosek(num_planes, 2) + (num_planes - 1);  % 15 + 5 = 20
    c = zeros(num_constraints, 1);
    ceq = [];
    idx = 1;
    
    % 当前尝试的方向角
    current_theta = theta_init + delta;
    vx = v * cos(current_theta);
    vy = v * sin(current_theta);
    
    % 区域参数
    L = 160; 
    
    % *** 关键改进：计算每架飞机各自的飞出时间 ***
    t_exit = zeros(num_planes, 1);
    for i = 1:num_planes
        t_exit(i) = calc_exit_time(x0(i), y0(i), vx(i), vy(i), L);
    end

    % ---------------------------------------------------------
    % 约束部分 A: 原有的两两避障 (距离 >= 8km)
    % ---------------------------------------------------------
    for i = 1:num_planes
        for j = i+1:num_planes
            dx = x0(i) - x0(j);
            dy = y0(i) - y0(j);
            dvx = vx(i) - vx(j);
            dvy = vy(i) - vy(j);
            
            A = dvx^2 + dvy^2;
            B = 2 * (dx * dvx + dy * dvy);
            C = dx^2 + dy^2;
            
            if A < 1e-8
                min_dist_sq = C;
            else
                t_star = -B / (2 * A);
                
                T_check_limit = min(t_exit(i), t_exit(j));
                
                if t_star < 0
                    t_use = 0;  
                elseif t_star > T_check_limit
                    t_use = T_check_limit;  
                else
                    t_use = t_star;  
                end
                min_dist_sq = A * t_use^2 + B * t_use + C;
            end
            c(idx) = safe_dist^2 - min_dist_sq; 
            idx = idx + 1;
        end
    end

    % ---------------------------------------------------------
    % 约束部分 B: 题目条件4
    % 新进入飞机(No.6)到达边界(飞出)时，与区域内其他飞机距离 > 60km
    % ---------------------------------------------------------
    new_id = 6; 
    
    % 1. 使用之前计算的飞出时间
    t_exit_new = t_exit(new_id);
    
    % 2. 计算 t_exit_new 时刻新飞机的位置
    p6_x_exit = x0(new_id) + vx(new_id) * t_exit_new;
    p6_y_exit = y0(new_id) + vy(new_id) * t_exit_new;

    % 3. 检查此时它与其他飞机的距离
    for j = 1:(num_planes-1) % 遍历原有飞机 1-5
        % 计算飞机 j 在 t_exit_new 时刻的位置
        pj_x = x0(j) + vx(j) * t_exit_new;
        pj_y = y0(j) + vy(j) * t_exit_new;
        
        % *** 无论是否在区域内，都必须增加索引以保持约束向量长度固定 ***
        if pj_x >= -1 && pj_x <= L+1 && pj_y >= -1 && pj_y <= L+1
            % 飞机j在区域内：添加真实约束
            dist_sq = (p6_x_exit - pj_x)^2 + (p6_y_exit - pj_y)^2;
            c(idx) = boundary_safe_dist^2 - dist_sq;  % 60^2 - d^2 <= 0
        else
            % 飞机j已飞出：约束自动满足，设置为负值,约束恒成立
            c(idx) = -1.0; 
        end
        idx = idx + 1;  
    end
end

%% =========================================================================
%  辅助函数：计算飞出边界的时间
% =========================================================================
function t_out = calc_exit_time(x, y, vx, vy, L)
    % 计算撞击四面墙的时间，取最小的正值
    t_cands = [];
    
    % 墙 x = 0
    if vx < 0, t_cands(end+1) = (0 - x) / vx; end
    % 墙 x = 160
    if vx > 0, t_cands(end+1) = (L - x) / vx; end
    % 墙 y = 0
    if vy < 0, t_cands(end+1) = (0 - y) / vy; end
    % 墙 y = 160
    if vy > 0, t_cands(end+1) = (L - y) / vy; end
    
    % 过滤掉极小的负值（浮点误差）和无穷大
    t_cands = t_cands(t_cands > 1e-4);
    
    if isempty(t_cands)
        t_out = 0; % 已经在外面或静止
    else
        t_out = min(t_cands);
    end
end
