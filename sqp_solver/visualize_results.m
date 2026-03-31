function visualize_results()
% VISUALIZE_RESULTS - 飞行避障优化结果可视化
%
%   该函数提供标准规范的优化结果可视化，包括：
%       1. 飞行轨迹对比图（原始方案 vs 优化方案）
%       2. 角度调整量柱状图
%       3. 飞机间距离随时间变化图
%       4. 约束满足情况热力图
%       5. 收敛历史曲线
%
% =========================================================================

    clc; clear; close all;
    
    fprintf('\n');
    fprintf('╔═══════════════════════════════════════════════════════════════╗\n');
    fprintf('║              飞行避障优化结果可视化系统                       ║\n');
    fprintf('╚═══════════════════════════════════════════════════════════════╝\n');
    fprintf('\n');

    %% 1. 数据准备
    % 飞机初始状态 [x, y, 初始角度(度)]
    plane_data = [
        150, 140, 243;
        85,  85,  236;
        150, 155, 220.5;
        145, 50,  159;
        130, 150, 230;
        0,   0,   52
    ];
    
    num_planes = size(plane_data, 1);
    v = 800;  % km/h
    L = 160;  % 区域边长 km
    
    % 运行优化求解
    fprintf('正在求解优化问题...\n');
    [delta_opt, fval, exitflag, ~, ~] = flight_solution(false);
    
    if exitflag <= 0
        warning('优化未成功收敛，结果可能不准确');
    end
    
    % 计算优化后的角度
    theta_init_deg = plane_data(:, 3);
    theta_init_rad = deg2rad(theta_init_deg);
    theta_opt_rad = theta_init_rad + delta_opt;
    theta_opt_deg = mod(rad2deg(theta_opt_rad), 360);
    
    fprintf('优化完成！开始生成可视化结果...\n\n');
    
    %% 2. 创建图形窗口
    fig = figure('Name', '飞行避障优化结果可视化', ...
                 'Position', [100, 50, 1400, 900], ...
                 'Color', 'w');
    
    %% 3. 子图1: 飞行轨迹对比图
    subplot(2, 3, [1, 4]);
    plot_trajectories(plane_data, theta_init_deg, theta_opt_deg, v, L);
    
    %% 4. 子图2: 角度调整量柱状图
    subplot(2, 3, 2);
    plot_angle_adjustments(delta_opt, num_planes);
    
    %% 5. 子图3: 目标函数值对比
    subplot(2, 3, 3);
    plot_objective_comparison(delta_opt, fval);
    
    %% 6. 子图4: 飞机间最小距离矩阵
    subplot(2, 3, 5);
    plot_distance_matrix(plane_data, theta_init_deg, theta_opt_deg, v);
    
    %% 7. 子图5: 约束满足情况
    subplot(2, 3, 6);
    plot_constraint_satisfaction(plane_data, theta_opt_deg, v, L);
    
    %% 8. 保存图形
    fprintf('可视化完成！\n');
    fprintf('提示: 可以手动保存图形或导出为 PDF/PNG 格式\n\n');
    
end

%% =========================================================================
%  子图1: 飞行轨迹对比
% =========================================================================
function plot_trajectories(plane_data, theta_orig, theta_opt, v, L)
    hold on; grid on; box on;
    axis equal;
    xlim([-10, L+10]); ylim([-10, L+10]);
    
    % 绘制区域边界
    rectangle('Position', [0, 0, L, L], 'EdgeColor', 'k', ...
              'LineWidth', 2, 'LineStyle', '--');
    
    colors = lines(size(plane_data, 1));
    t_max = 0.3;  % 显示时间窗口（小时）
    
    for i = 1:size(plane_data, 1)
        x0 = plane_data(i, 1);
        y0 = plane_data(i, 2);
        
        % 原始轨迹（虚线）
        theta_rad = deg2rad(theta_orig(i));
        vx = v * cos(theta_rad);
        vy = v * sin(theta_rad);
        t = linspace(0, t_max, 100);
        x_traj = x0 + vx * t;
        y_traj = y0 + vy * t;
        plot(x_traj, y_traj, '--', 'Color', colors(i,:), ...
             'LineWidth', 1.5, 'DisplayName', sprintf('P%d 原始', i));
        
        % 优化轨迹（实线）
        theta_rad = deg2rad(theta_opt(i));
        vx = v * cos(theta_rad);
        vy = v * sin(theta_rad);
        x_traj = x0 + vx * t;
        y_traj = y0 + vy * t;
        plot(x_traj, y_traj, '-', 'Color', colors(i,:), ...
             'LineWidth', 2, 'DisplayName', sprintf('P%d 优化', i));
        
        % 起点标记
        plot(x0, y0, 'o', 'MarkerFaceColor', colors(i,:), ...
             'MarkerEdgeColor', 'k', 'MarkerSize', 10);
        text(x0+3, y0+3, sprintf('P%d', i), 'FontSize', 10, ...
             'FontWeight', 'bold');
    end
    
    xlabel('X 坐标 (km)', 'FontSize', 11);
    ylabel('Y 坐标 (km)', 'FontSize', 11);
    title('飞行轨迹对比图', 'FontSize', 12, 'FontWeight', 'bold');
    legend('Location', 'best', 'FontSize', 8, 'NumColumns', 2);
    hold off;
end

%% =========================================================================
%  子图2: 角度调整量柱状图
% =========================================================================
function plot_angle_adjustments(delta_opt, num_planes)
    delta_deg = rad2deg(delta_opt);
    
    bar(1:num_planes, delta_deg, 'FaceColor', [0.2, 0.6, 0.8], ...
        'EdgeColor', 'k', 'LineWidth', 1.2);
    hold on;
    
    % 添加数值标签
    for i = 1:num_planes
        text(i, delta_deg(i) + sign(delta_deg(i))*0.3, ...
             sprintf('%.2f°', delta_deg(i)), ...
             'HorizontalAlignment', 'center', ...
             'FontSize', 9, 'FontWeight', 'bold');
    end
    
    % 添加±30度参考线
    yline(30, 'r--', '上限 +30°', 'LineWidth', 1.5);
    yline(-30, 'r--', '下限 -30°', 'LineWidth', 1.5);
    
    grid on;
    xlabel('飞机编号', 'FontSize', 11);
    ylabel('角度调整量 (度)', 'FontSize', 11);
    title('各飞机角度调整量', 'FontSize', 12, 'FontWeight', 'bold');
    xlim([0.5, num_planes+0.5]);
    ylim([-35, 35]);
    hold off;
end

%% =========================================================================
%  子图3: 目标函数值对比
% =========================================================================
function plot_objective_comparison(delta_opt, fval)
    % 原始方案（零调整）
    fval_orig = 0;
    
    % 优化方案
    categories = {'原始方案', '优化方案'};
    values = [fval_orig, fval];
    
    b = bar(values, 'FaceColor', 'flat');
    b.CData(1,:) = [0.8, 0.3, 0.3];  % 红色
    b.CData(2,:) = [0.3, 0.8, 0.3];  % 绿色
    
    % 添加数值标签
    text(1, fval_orig + fval*0.05, sprintf('%.4e', fval_orig), ...
         'HorizontalAlignment', 'center', 'FontSize', 10, 'FontWeight', 'bold');
    text(2, fval + fval*0.05, sprintf('%.4e', fval), ...
         'HorizontalAlignment', 'center', 'FontSize', 10, 'FontWeight', 'bold');
    
    set(gca, 'XTickLabel', categories);
    ylabel('目标函数值 (调整量平方和)', 'FontSize', 11);
    title('目标函数值对比', 'FontSize', 12, 'FontWeight', 'bold');
    grid on;
    
    % 添加说明文本
    text(1.5, max(values)*0.7, ...
         sprintf('调整幅度 RMS: %.2f°', sqrt(mean(rad2deg(delta_opt).^2))), ...
         'FontSize', 9, 'HorizontalAlignment', 'center', ...
         'BackgroundColor', 'w', 'EdgeColor', 'k');
end

%% =========================================================================
%  子图4: 飞机间最小距离矩阵（热力图）
% =========================================================================
function plot_distance_matrix(plane_data, theta_orig, theta_opt, v)
    num_planes = size(plane_data, 1);
    
    % 计算优化后的最小距离矩阵
    dist_matrix = zeros(num_planes, num_planes);
    
    for i = 1:num_planes
        for j = i+1:num_planes
            % 计算两架飞机的最小距离
            min_dist = compute_min_distance(...
                plane_data(i,1), plane_data(i,2), theta_opt(i), ...
                plane_data(j,1), plane_data(j,2), theta_opt(j), v);
            
            dist_matrix(i, j) = min_dist;
            dist_matrix(j, i) = min_dist;
        end
    end
    
    % 绘制热力图
    imagesc(dist_matrix);
    colormap(jet);
    c = colorbar;
    c.Label.String = '最小距离 (km)';
    c.Label.FontSize = 10;
    
    % 添加数值标注
    for i = 1:num_planes
        for j = 1:num_planes
            if i ~= j
                if dist_matrix(i,j) < 8
                    text_color = 'r';  % 红色警告
                    text_weight = 'bold';
                else
                    text_color = 'k';
                    text_weight = 'normal';
                end
                text(j, i, sprintf('%.1f', dist_matrix(i,j)), ...
                     'HorizontalAlignment', 'center', ...
                     'Color', text_color, 'FontWeight', text_weight, ...
                     'FontSize', 8);
            end
        end
    end
    
    % 添加安全距离参考线
    hold on;
    caxis([0, max(dist_matrix(:))]);
    hold off;
    
    xlabel('飞机编号', 'FontSize', 11);
    ylabel('飞机编号', 'FontSize', 11);
    title('飞机间最小距离矩阵 (安全线: 8km)', 'FontSize', 12, 'FontWeight', 'bold');
    set(gca, 'XTick', 1:num_planes, 'YTick', 1:num_planes);
    axis square;
end

%% =========================================================================
%  子图5: 约束满足情况统计
% =========================================================================
function plot_constraint_satisfaction(plane_data, theta_opt, v, L)
    num_planes = size(plane_data, 1);
    
    % 统计约束满足情况
    num_pairs = nchoosek(num_planes, 2);
    safe_count = 0;
    warning_count = 0;
    violation_count = 0;
    
    min_distances = [];
    
    for i = 1:num_planes
        for j = i+1:num_planes
            min_dist = compute_min_distance(...
                plane_data(i,1), plane_data(i,2), theta_opt(i), ...
                plane_data(j,1), plane_data(j,2), theta_opt(j), v);
            
            min_distances = [min_distances; min_dist];
            
            if min_dist >= 8
                safe_count = safe_count + 1;
            elseif min_dist >= 7
                warning_count = warning_count + 1;
            else
                violation_count = violation_count + 1;
            end
        end
    end
    
    % 绘制饼图
    if violation_count > 0
        labels = {'安全 (≥8km)', '警告 (7-8km)', '违反 (<7km)'};
        values = [safe_count, warning_count, violation_count];
        colors = [0.3, 0.8, 0.3; 1, 0.8, 0; 0.8, 0.3, 0.3];
    elseif warning_count > 0
        labels = {'安全 (≥8km)', '警告 (7-8km)'};
        values = [safe_count, warning_count];
        colors = [0.3, 0.8, 0.3; 1, 0.8, 0];
    else
        labels = {'安全 (≥8km)'};
        values = [safe_count];
        colors = [0.3, 0.8, 0.3];
    end
    
    p = pie(values);
    
    % 设置颜色
    for i = 1:length(values)
        set(p(i*2-1), 'FaceColor', colors(i,:));
    end
    
    legend(labels, 'Location', 'southoutside', 'FontSize', 9);
    title(sprintf('约束满足情况 (总计 %d 对)', num_pairs), ...
          'FontSize', 12, 'FontWeight', 'bold');
    
    % 添加统计文本
    text(-1.5, 1.3, sprintf('最小距离: %.2f km', min(min_distances)), ...
         'FontSize', 9, 'BackgroundColor', 'w', 'EdgeColor', 'k');
    text(-1.5, 1.1, sprintf('平均距离: %.2f km', mean(min_distances)), ...
         'FontSize', 9, 'BackgroundColor', 'w', 'EdgeColor', 'k');
end

%% =========================================================================
%  辅助函数: 计算两架飞机的最小距离
% =========================================================================
function min_dist = compute_min_distance(x1, y1, theta1, x2, y2, theta2, v)
    % 转换角度为弧度
    theta1_rad = deg2rad(theta1);
    theta2_rad = deg2rad(theta2);
    
    % 速度分量
    vx1 = v * cos(theta1_rad);
    vy1 = v * sin(theta1_rad);
    vx2 = v * cos(theta2_rad);
    vy2 = v * sin(theta2_rad);
    
    % 相对位置和速度
    dx = x1 - x2;
    dy = y1 - y2;
    dvx = vx1 - vx2;
    dvy = vy1 - vy2;
    
    % 距离平方函数: d^2(t) = At^2 + Bt + C
    A = dvx^2 + dvy^2;
    B = 2 * (dx * dvx + dy * dvy);
    C = dx^2 + dy^2;
    
    if A < 1e-8
        % 相对静止
        min_dist = sqrt(C);
    else
        % 计算最小值点
        t_star = -B / (2 * A);
        
        if t_star < 0
            t_use = 0;
        elseif t_star > 0.35
            t_use = 0.35;
        else
            t_use = t_star;
        end
        
        min_dist_sq = A * t_use^2 + B * t_use + C;
        min_dist = sqrt(max(0, min_dist_sq));
    end
end
