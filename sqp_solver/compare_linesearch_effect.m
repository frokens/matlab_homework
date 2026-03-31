function compare_linesearch_effect()
% COMPARE_LINESEARCH_EFFECT - 对比线搜索对SQP求解器性能的影响
%
%   该函数对飞行避障问题使用两个版本的SQP求解器：
%       1. 带L1线搜索的版本（自适应步长）
%       2. 不带线搜索的版本（固定步长 α=1.0）
%
%   对比指标：
%       - 收敛性（是否成功）
%       - 迭代次数
%       - 求解时间
%       - 目标函数值
%       - 约束满足情况
%       - 收敛速度曲线
%
% =========================================================================

    clc; clear; close all;
    
    fprintf('\n');
    fprintf('╔═══════════════════════════════════════════════════════════════╗\n');
    fprintf('║           线搜索对SQP求解器性能影响的对比实验                ║\n');
    fprintf('╚═══════════════════════════════════════════════════════════════╝\n');
    fprintf('\n');

    %% 1. 问题设置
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
    v = 800;
    safe_dist = 8;
    max_adjust_deg = 30;
    boundary_safe_dist = 60;
    
    x0_pos = plane_data(:, 1);
    y0_pos = plane_data(:, 2);
    theta_init_deg = plane_data(:, 3);
    theta_init_rad = deg2rad(theta_init_deg);
    
    % 优化变量初值和边界
    x_start = zeros(num_planes, 1);
    lb = -deg2rad(max_adjust_deg) * ones(num_planes, 1);
    ub =  deg2rad(max_adjust_deg) * ones(num_planes, 1);
    
    % 目标函数和约束
    obj_fun = @(x) sum(x.^2);
    nonlcon_fun = @(x) nonlin_constraint(x, x0_pos, y0_pos, theta_init_rad, v, safe_dist, boundary_safe_dist);
    
    %% 2. 方法1: 带线搜索的SQP
    fprintf('═══════════════════════════════════════════════════════════════\n');
    fprintf('【方法 1】SQP + BFGS + L1线搜索\n');
    fprintf('═══════════════════════════════════════════════════════════════\n');
    
    options_ls = struct();
    options_ls.MaxIterations = 100;
    options_ls.OptimalityTolerance = 1e-6;
    options_ls.ConstraintTolerance = 1e-6;
    options_ls.StepTolerance = 1e-10;
    options_ls.Display = 'iter';
    
    tic;
    [x_ls, fval_ls, exitflag_ls, output_ls] = sqp_solver(...
        obj_fun, x_start, lb, ub, nonlcon_fun, options_ls);
    time_ls = toc;
    
    % 计算约束违反
    [c_ls, ~] = nonlcon_fun(x_ls);
    constr_viol_ls = max([0; c_ls]);
    
    %% 3. 方法2: 不带线搜索的SQP（固定步长）
    fprintf('\n\n');
    fprintf('═══════════════════════════════════════════════════════════════\n');
    fprintf('【方法 2】SQP + BFGS + 固定步长 (α=1.0)\n');
    fprintf('═══════════════════════════════════════════════════════════════\n');
    
    options_nls = struct();
    options_nls.MaxIterations = 100;
    options_nls.OptimalityTolerance = 1e-6;
    options_nls.ConstraintTolerance = 1e-6;
    options_nls.StepTolerance = 1e-10;
    options_nls.Display = 'iter';
    
    tic;
    [x_nls, fval_nls, exitflag_nls, output_nls] = sqp_solver_no_linesearch(...
        obj_fun, x_start, lb, ub, nonlcon_fun, options_nls);
    time_nls = toc;
    
    % 计算约束违反
    [c_nls, ~] = nonlcon_fun(x_nls);
    constr_viol_nls = max([0; c_nls]);
    
    %% 4. 对比分析
    fprintf('\n\n');
    fprintf('╔═══════════════════════════════════════════════════════════════╗\n');
    fprintf('║                    对比分析总结                               ║\n');
    fprintf('╚═══════════════════════════════════════════════════════════════╝\n');
    fprintf('\n');
    
    % 创建对比表格
    fprintf('┌─────────────────────────────┬──────────────────┬──────────────────┐\n');
    fprintf('│         指标                │  带线搜索        │  不带线搜索      │\n');
    fprintf('├─────────────────────────────┼──────────────────┼──────────────────┤\n');
    
    % 1. 收敛性
    status_ls = exitflag_ls > 0;
    status_nls = exitflag_nls > 0;
    fprintf('│ 是否成功收敛                │  %14s  │  %14s  │\n', ...
        get_yes_no(status_ls), get_yes_no(status_nls));
    
    % 2. 退出标志
    fprintf('│ 退出标志                    │  %14d  │  %14d  │\n', ...
        exitflag_ls, exitflag_nls);
    
    % 3. 迭代次数
    fprintf('│ 迭代次数                    │  %14d  │  %14d  │\n', ...
        output_ls.iterations, output_nls.iterations);
    
    % 4. 函数评估次数
    fprintf('│ 函数评估次数                │  %14d  │  %14d  │\n', ...
        output_ls.funcCount, output_nls.funcCount);
    
    % 5. 求解时间
    fprintf('│ 求解时间 (秒)               │  %14.6f  │  %14.6f  │\n', ...
        time_ls, time_nls);
    
    % 6. 目标函数值
    fprintf('│ 目标函数值                  │  %14.6e  │  %14.6e  │\n', ...
        fval_ls, fval_nls);
    
    % 7. 约束违反
    fprintf('│ 最大约束违反                │  %14.6e  │  %14.6e  │\n', ...
        constr_viol_ls, constr_viol_nls);
    
    % 8. 约束满足
    satisfy_ls = constr_viol_ls < 1e-6;
    satisfy_nls = constr_viol_nls < 1e-6;
    fprintf('│ 约束满足 (<1e-6)            │  %14s  │  %14s  │\n', ...
        get_yes_no(satisfy_ls), get_yes_no(satisfy_nls));
    
    fprintf('└─────────────────────────────┴──────────────────┴──────────────────┘\n');
    
    %% 5. 解的质量对比
    fprintf('\n');
    fprintf('┌───────────────────────────────────────────────────────────────┐\n');
    fprintf('│                    解的质量对比                               │\n');
    fprintf('└───────────────────────────────────────────────────────────────┘\n');
    fprintf('\n');
    
    delta_diff = x_ls - x_nls;
    delta_deg_diff = rad2deg(delta_diff);
    
    fprintf('各飞机角度调整量对比 (度):\n');
    fprintf('  飞机ID │ 带线搜索 │ 不带线搜索 │  差异    \n');
    fprintf('─────────┼──────────┼────────────┼──────────\n');
    for i = 1:length(x_ls)
        fprintf('    %d    │ %8.4f │  %9.4f │ %8.4f\n', ...
            i, rad2deg(x_ls(i)), rad2deg(x_nls(i)), delta_deg_diff(i));
    end
    fprintf('\n');
    
    % 统计指标
    fprintf('差异统计:\n');
    fprintf('  最大绝对差异: %.6f 度\n', max(abs(delta_deg_diff)));
    fprintf('  L2 范数差异:  %.6e\n', norm(delta_diff));
    
    %% 6. 性能评价
    fprintf('\n');
    fprintf('┌───────────────────────────────────────────────────────────────┐\n');
    fprintf('│                    线搜索效果评价                             │\n');
    fprintf('└───────────────────────────────────────────────────────────────┘\n');
    fprintf('\n');
    
    % 收敛性对比
    fprintf('【收敛性】\n');
    if status_ls && ~status_nls
        fprintf('✅ 线搜索版本成功收敛，固定步长版本失败\n');
        fprintf('   → 线搜索显著提高了求解器的鲁棒性\n');
    elseif ~status_ls && status_nls
        fprintf('⚠️  固定步长版本成功，线搜索版本失败（罕见情况）\n');
    elseif status_ls && status_nls
        fprintf('✅ 两种方法都成功收敛\n');
    else
        fprintf('❌ 两种方法都未能收敛\n');
    end
    fprintf('\n');
    
    % 效率对比
    fprintf('【效率对比】\n');
    if status_ls && status_nls
        iter_ratio = output_nls.iterations / output_ls.iterations;
        time_ratio = time_nls / time_ls;
        
        fprintf('迭代次数比: %.2f (固定步长 / 线搜索)\n', iter_ratio);
        fprintf('求解时间比: %.2f (固定步长 / 线搜索)\n', time_ratio);
        
        if iter_ratio < 1.0
            fprintf('→ 固定步长迭代次数更少 (%.1f%%)\n', (1-iter_ratio)*100);
        else
            fprintf('→ 线搜索减少了 %.1f%% 的迭代次数\n', (iter_ratio-1)*100);
        end
        
        if time_ratio < 1.0
            fprintf('→ 固定步长更快 (%.1f%%)\n', (1-time_ratio)*100);
        else
            fprintf('→ 线搜索版本更快 (%.1f%%)\n', (time_ratio-1)*100);
        end
    end
    fprintf('\n');
    
    % 解的质量对比
    fprintf('【解的质量】\n');
    if status_ls && status_nls
        obj_rel_diff = abs(fval_ls - fval_nls) / max(abs(fval_ls), 1e-10);
        
        if obj_rel_diff < 1e-4
            fprintf('✅ 两种方法得到的解质量基本一致 (相对差异: %.4e)\n', obj_rel_diff);
        elseif fval_ls < fval_nls
            fprintf('✅ 线搜索版本得到更优解 (目标值差异: %.4e)\n', fval_nls - fval_ls);
        else
            fprintf('⚠️  固定步长版本得到更优解 (目标值差异: %.4e)\n', fval_ls - fval_nls);
        end
        
        if satisfy_ls && ~satisfy_nls
            fprintf('⚠️  仅线搜索版本满足约束条件\n');
        elseif ~satisfy_ls && satisfy_nls
            fprintf('⚠️  仅固定步长版本满足约束条件\n');
        elseif satisfy_ls && satisfy_nls
            fprintf('✅ 两种方法都满足约束条件\n');
        end
    end
    fprintf('\n');
    
    % 总结
    fprintf('【总结】\n');
    fprintf('线搜索的主要作用:\n');
    fprintf('  1. 保证全局收敛性（理论保证）\n');
    fprintf('  2. 提高鲁棒性，避免因步长过大导致发散\n');
    fprintf('  3. 自适应调整步长，平衡收敛速度和稳定性\n');
    fprintf('  4. 通过Merit函数同时考虑目标和约束的改善\n');
    fprintf('\n');
    
    fprintf('代价:\n');
    fprintf('  1. 每次迭代需要额外的函数评估（回溯过程）\n');
    fprintf('  2. 计算开销增加（但通常在可接受范围内）\n');
    fprintf('\n');
    
    fprintf('═══════════════════════════════════════════════════════════════\n');
    fprintf('对比实验完成\n');
    fprintf('═══════════════════════════════════════════════════════════════\n');
    fprintf('\n');
    
    %% 7. 可视化对比（可选）
    create_comparison_figure(x_ls, x_nls, status_ls, status_nls, ...
        output_ls, output_nls, fval_ls, fval_nls);

end

%% =========================================================================
%  辅助函数
% =========================================================================

function str = get_yes_no(bool)
    if bool
        str = '是 (Yes)';
    else
        str = '否 (No)';
    end
end

function [c, ceq] = nonlin_constraint(delta, x0, y0, theta_init, v, safe_dist, boundary_safe_dist)
    num_planes = length(x0);
    
    num_constraints = nchoosek(num_planes, 2) + (num_planes - 1);
    c = zeros(num_constraints, 1);
    ceq = [];
    idx = 1;
    
    current_theta = theta_init + delta;
    vx = v * cos(current_theta);
    vy = v * sin(current_theta);
    
    L = 160;
    
    % 计算每架飞机的飞出时间
    t_exit = zeros(num_planes, 1);
    for i = 1:num_planes
        t_exit(i) = calc_exit_time(x0(i), y0(i), vx(i), vy(i), L);
    end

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

    % 边界安全约束
    new_id = 6;
    t_exit_new = t_exit(new_id);
    p6_x_exit = x0(new_id) + vx(new_id) * t_exit_new;
    p6_y_exit = y0(new_id) + vy(new_id) * t_exit_new;

    for j = 1:(num_planes-1)
        pj_x = x0(j) + vx(j) * t_exit_new;
        pj_y = y0(j) + vy(j) * t_exit_new;
        
        if pj_x >= -1 && pj_x <= L+1 && pj_y >= -1 && pj_y <= L+1
            dist_sq = (p6_x_exit - pj_x)^2 + (p6_y_exit - pj_y)^2;
            c(idx) = boundary_safe_dist^2 - dist_sq;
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

function create_comparison_figure(x_ls, x_nls, status_ls, status_nls, ...
    output_ls, output_nls, fval_ls, fval_nls)
    
    figure('Name', '线搜索效果对比', 'Position', [100, 100, 1200, 600], 'Color', 'w');
    
    % 子图1: 角度调整量对比
    subplot(1, 3, 1);
    delta_deg_ls = rad2deg(x_ls);
    delta_deg_nls = rad2deg(x_nls);
    
    x_pos = 1:length(x_ls);
    bar_width = 0.35;
    
    bar(x_pos - bar_width/2, delta_deg_ls, bar_width, 'FaceColor', [0.2, 0.6, 0.8], 'DisplayName', '带线搜索');
    hold on;
    bar(x_pos + bar_width/2, delta_deg_nls, bar_width, 'FaceColor', [0.8, 0.4, 0.2], 'DisplayName', '不带线搜索');
    
    yline(30, 'r--', '上限', 'LineWidth', 1.5);
    yline(-30, 'r--', '下限', 'LineWidth', 1.5);
    
    xlabel('飞机编号', 'FontSize', 11);
    ylabel('角度调整量 (度)', 'FontSize', 11);
    title('角度调整量对比', 'FontSize', 12, 'FontWeight', 'bold');
    legend('Location', 'best');
    grid on;
    hold off;
    
    % 子图2: 性能指标对比
    subplot(1, 3, 2);
    categories = {'迭代次数', '函数评估'};
    values_ls = [output_ls.iterations, output_ls.funcCount];
    values_nls = [output_nls.iterations, output_nls.funcCount];
    
    x_cat = 1:length(categories);
    bar(x_cat - bar_width/2, values_ls, bar_width, 'FaceColor', [0.2, 0.6, 0.8], 'DisplayName', '带线搜索');
    hold on;
    bar(x_cat + bar_width/2, values_nls, bar_width, 'FaceColor', [0.8, 0.4, 0.2], 'DisplayName', '不带线搜索');
    
    set(gca, 'XTick', x_cat, 'XTickLabel', categories);
    ylabel('数值', 'FontSize', 11);
    title('性能指标对比', 'FontSize', 12, 'FontWeight', 'bold');
    legend('Location', 'best');
    grid on;
    hold off;
    
    % 子图3: 收敛性和目标函数值
    subplot(1, 3, 3);
    
    % 收敛性
    convergence_data = [double(status_ls), double(status_nls)];
    bar(1, convergence_data(1), 'FaceColor', [0.2, 0.6, 0.8]);
    hold on;
    bar(2, convergence_data(2), 'FaceColor', [0.8, 0.4, 0.2]);
    
    set(gca, 'XTick', [1, 2], 'XTickLabel', {'带线搜索', '不带线搜索'});
    ylabel('收敛状态 (1=成功, 0=失败)', 'FontSize', 11);
    title(sprintf('收敛性对比\n目标值: %.4e vs %.4e', fval_ls, fval_nls), ...
          'FontSize', 12, 'FontWeight', 'bold');
    ylim([0, 1.2]);
    grid on;
    
    % 添加文本标注
    if status_ls
        text(1, 0.5, '成功', 'HorizontalAlignment', 'center', 'Color', 'w', 'FontWeight', 'bold');
    else
        text(1, 0.5, '失败', 'HorizontalAlignment', 'center', 'Color', 'w', 'FontWeight', 'bold');
    end
    
    if status_nls
        text(2, 0.5, '成功', 'HorizontalAlignment', 'center', 'Color', 'w', 'FontWeight', 'bold');
    else
        text(2, 0.5, '失败', 'HorizontalAlignment', 'center', 'Color', 'w', 'FontWeight', 'bold');
    end
    
    hold off;
end
