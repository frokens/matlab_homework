function test_my_sqp()
% 使用自定义SQP求解器求解飞行管理问题
% 对比MATLAB内置fmincon的结果

    clc; clear; close all;
    
    fprintf('================================================================\n');
    fprintf('  飞行管理问题 - 自定义SQP求解器 vs MATLAB fmincon对比\n');
    fprintf('================================================================\n\n');

    %% 1. 问题初始化
    plane_data = [
        150, 140, 243;
        85,  85,  236;
        150, 155, 220.5;
        145, 50,  159;
        130, 150, 230;
        0,   0,   52
    ];

    num_planes = size(plane_data, 1);
    v = 800;
    safe_dist = 8;
    max_adjust_deg = 30;
    
    x0_plane = plane_data(:, 1);
    y0_plane = plane_data(:, 2);
    theta_init_deg = plane_data(:, 3);
    theta_init_rad = deg2rad(theta_init_deg);

    %% 2. 优化问题设置
    x_start = zeros(num_planes, 1);
    lb = -deg2rad(max_adjust_deg) * ones(num_planes, 1);
    ub =  deg2rad(max_adjust_deg) * ones(num_planes, 1);

    % 目标函数
    obj_fun = @(x) sum(x.^2);
    
    % 非线性约束
    nonlin_constr = @(x) nonlin_constraint(x, x0_plane, y0_plane, theta_init_rad, v, safe_dist);

    %% 3. 方法1: 使用自定义SQP求解器
    fprintf('【方法1】使用自定义SQP求解器（BFGS拟牛顿法）\n');
    fprintf('----------------------------------------------------------------\n');
    
    options_my = struct();
    options_my.MaxIterations = 50;
    options_my.OptimalityTolerance = 1e-6;
    options_my.ConstraintTolerance = 1e-6;
    options_my.StepTolerance = 1e-10;
    options_my.Display = 'iter';
    
    tic;
    [delta_my, fval_my, exitflag_my, output_my] = my_sqp_solver(...
        obj_fun, x_start, lb, ub, nonlin_constr, options_my);
    time_my = toc;
    
    % 计算结果
    final_theta_my = theta_init_rad + delta_my;
    final_deg_my = mod(rad2deg(final_theta_my), 360);
    delta_deg_my = rad2deg(delta_my);
    
    %% 4. 方法2: 使用MATLAB内置fmincon (SQP)
    fprintf('\n【方法2】使用MATLAB内置fmincon (SQP算法)\n');
    fprintf('----------------------------------------------------------------\n');
    
    options_matlab = optimoptions('fmincon', ...
        'Algorithm', 'sqp', ...
        'Display', 'iter', ...
        'MaxFunctionEvaluations', 5000, ...
        'StepTolerance', 1e-10, ...
        'ConstraintTolerance', 1e-6);
    
    tic;
    [delta_matlab, fval_matlab, exitflag_matlab, output_matlab] = fmincon(...
        obj_fun, x_start, [], [], [], [], lb, ub, nonlin_constr, options_matlab);
    time_matlab = toc;
    
    % 计算结果
    final_theta_matlab = theta_init_rad + delta_matlab;
    final_deg_matlab = mod(rad2deg(final_theta_matlab), 360);
    delta_deg_matlab = rad2deg(delta_matlab);
    
    %% 5. 结果对比
    fprintf('\n\n================================================================\n');
    fprintf('                        结果对比\n');
    fprintf('================================================================\n\n');
    
    fprintf('【性能指标】\n');
    fprintf('%-25s | %-15s | %-15s\n', '指标', '自定义SQP', 'MATLAB fmincon');
    fprintf('-------------------------------------------------------------\n');
    fprintf('%-25s | %-15.6e | %-15.6e\n', '目标函数值', fval_my, fval_matlab);
    fprintf('%-25s | %-15d | %-15d\n', '迭代次数', output_my.iterations, output_matlab.iterations);
    fprintf('%-25s | %-15d | %-15d\n', '函数评估次数', output_my.funcCount, output_matlab.funcCount);
    fprintf('%-25s | %-15.4f | %-15.4f\n', '求解时间(秒)', time_my, time_matlab);
    fprintf('%-25s | %-15d | %-15d\n', '退出标志', exitflag_my, exitflag_matlab);
    fprintf('\n');
    
    fprintf('【调整角度对比】\n');
    fprintf('飞机ID | 自定义SQP(°) | MATLAB(°) | 误差(°) | 初始方向 | 新方向(自定义)\n');
    fprintf('--------------------------------------------------------------------------------\n');
    for i = 1:num_planes
        err = abs(delta_deg_my(i) - delta_deg_matlab(i));
        fprintf('  %d    | %12.6f | %9.6f | %7.4f | %8.2f | %8.2f\n', ...
            i, delta_deg_my(i), delta_deg_matlab(i), err, ...
            theta_init_deg(i), final_deg_my(i));
    end
    fprintf('--------------------------------------------------------------------------------\n');
    
    % 计算总体误差
    norm_diff = norm(delta_my - delta_matlab);
    fprintf('\n解向量的2-范数误差: %.8e\n', norm_diff);
    
    %% 6. 约束验证
    fprintf('\n【约束验证】\n');
    [c_my, ~] = nonlin_constr(delta_my);
    [c_matlab, ~] = nonlin_constr(delta_matlab);
    
    fprintf('自定义SQP - 最大约束违反: %.8e (应 <= 0)\n', max(c_my));
    fprintf('MATLAB    - 最大约束违反: %.8e (应 <= 0)\n', max(c_matlab));
    
    if max(c_my) <= 1e-5
        fprintf('✓ 自定义SQP满足所有约束\n');
    else
        fprintf('✗ 自定义SQP存在约束违反\n');
    end
    
    %% 7. 可视化对比
    plot_comparison(x0_plane, y0_plane, theta_init_rad, ...
        delta_my, delta_matlab, v, theta_init_deg);
    
    fprintf('\n================================================================\n');
    fprintf('测试完成！\n');
    fprintf('================================================================\n');
end

%% =========================================================================
%  非线性约束函数（与solution.m中相同）
% =========================================================================
function [c, ceq] = nonlin_constraint(delta, x0, y0, theta_init, v, safe_dist)
    num_planes = length(x0);
    num_constraints = nchoosek(num_planes, 2) + (num_planes - 1);
    c = zeros(num_constraints, 1);
    ceq = [];
    idx = 1;
    
    current_theta = theta_init + delta;
    vx = v * cos(current_theta);
    vy = v * sin(current_theta);
    
    L = 160; 
    T_check_limit = 0.35;

    % 两两避障约束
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
                t_use = max(0, min(t_star, T_check_limit));
                min_dist_sq = A * t_use^2 + B * t_use + C;
            end
            
            c(idx) = safe_dist^2 - min_dist_sq; 
            idx = idx + 1;
        end
    end

    % 进入边界约束
    new_id = 6;
    t_exit = calc_exit_time(x0(new_id), y0(new_id), vx(new_id), vy(new_id), L);
    
    p6_x_exit = x0(new_id) + vx(new_id) * t_exit;
    p6_y_exit = y0(new_id) + vy(new_id) * t_exit;
    
    dist_limit_60 = 60;
    
    for j = 1:(num_planes-1)
        pj_x = x0(j) + vx(j) * t_exit;
        pj_y = y0(j) + vy(j) * t_exit;
        
        if pj_x >= -1 && pj_x <= L+1 && pj_y >= -1 && pj_y <= L+1
            dist_sq = (p6_x_exit - pj_x)^2 + (p6_y_exit - pj_y)^2;
            c(idx) = dist_limit_60^2 - dist_sq;
        else
            c(idx) = -1.0;
        end
        idx = idx + 1;
    end
end

function t_out = calc_exit_time(x, y, vx, vy, L)
    t_cands = [];
    if vx < 0, t_cands(end+1) = (0 - x) / vx; end
    if vx > 0, t_cands(end+1) = (L - x) / vx; end
    if vy < 0, t_cands(end+1) = (0 - y) / vy; end
    if vy > 0, t_cands(end+1) = (L - y) / vy; end
    
    t_cands = t_cands(t_cands > 1e-4);
    if isempty(t_cands)
        t_out = 0;
    else
        t_out = min(t_cands);
    end
end

%% =========================================================================
%  可视化对比函数
% =========================================================================
function plot_comparison(x0, y0, theta_init, delta_my, delta_matlab, v, theta_deg)
    figure('Color', 'w', 'Name', '自定义SQP vs MATLAB fmincon', 'Position', [100, 100, 1200, 500]);
    
    T_sim = 0.3;
    colors = lines(6);
    
    % 子图1: 自定义SQP结果
    subplot(1, 2, 1);
    hold on; axis equal; grid on; box on;
    rectangle('Position', [0, 0, 160, 160], 'LineWidth', 2, 'EdgeColor', 'k');
    title('自定义SQP求解器', 'FontSize', 14, 'FontWeight', 'bold');
    xlabel('X (km)'); ylabel('Y (km)');
    
    theta_new_my = theta_init + delta_my;
    for i = 1:6
        plot([x0(i), x0(i)+v*T_sim*cos(theta_init(i))], ...
             [y0(i), y0(i)+v*T_sim*sin(theta_init(i))], '--', 'Color', [0.7 0.7 0.7], 'LineWidth', 1);
        plot([x0(i), x0(i)+v*T_sim*cos(theta_new_my(i))], ...
             [y0(i), y0(i)+v*T_sim*sin(theta_new_my(i))], '-', 'Color', colors(i,:), 'LineWidth', 2);
        plot(x0(i), y0(i), 'o', 'MarkerFaceColor', colors(i,:), 'MarkerSize', 8, 'MarkerEdgeColor', 'k');
        text(x0(i)+3, y0(i)+3, sprintf('P%d', i), 'FontSize', 10, 'FontWeight', 'bold');
    end
    legend('区域边界', '原轨迹', '调整后轨迹', 'Location', 'best');
    
    % 子图2: MATLAB fmincon结果
    subplot(1, 2, 2);
    hold on; axis equal; grid on; box on;
    rectangle('Position', [0, 0, 160, 160], 'LineWidth', 2, 'EdgeColor', 'k');
    title('MATLAB fmincon (SQP)', 'FontSize', 14, 'FontWeight', 'bold');
    xlabel('X (km)'); ylabel('Y (km)');
    
    theta_new_matlab = theta_init + delta_matlab;
    for i = 1:6
        plot([x0(i), x0(i)+v*T_sim*cos(theta_init(i))], ...
             [y0(i), y0(i)+v*T_sim*sin(theta_init(i))], '--', 'Color', [0.7 0.7 0.7], 'LineWidth', 1);
        plot([x0(i), x0(i)+v*T_sim*cos(theta_new_matlab(i))], ...
             [y0(i), y0(i)+v*T_sim*sin(theta_new_matlab(i))], '-', 'Color', colors(i,:), 'LineWidth', 2);
        plot(x0(i), y0(i), 'o', 'MarkerFaceColor', colors(i,:), 'MarkerSize', 8, 'MarkerEdgeColor', 'k');
        text(x0(i)+3, y0(i)+3, sprintf('P%d', i), 'FontSize', 10, 'FontWeight', 'bold');
    end
    
    % 添加角度信息
    figure('Color', 'w', 'Name', '角度调整对比');
    bar_data = [rad2deg(delta_my), rad2deg(delta_matlab)];
    bar(bar_data);
    xlabel('飞机编号');
    ylabel('角度调整量 (度)');
    title('自定义SQP vs MATLAB fmincon - 角度调整对比');
    legend('自定义SQP', 'MATLAB fmincon');
    grid on;
    set(gca, 'XTickLabel', {'P1', 'P2', 'P3', 'P4', 'P5', 'P6'});
end
