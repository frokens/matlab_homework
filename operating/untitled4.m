% =========================================================================
% 运筹学项目：投资收益与风险优化模型 (Matlab实现)
% 功能：
% 1. 求解静态线性规划问题 (Minimax准则) - 针对 n=4 和 n=15
% 2. 自动输出推荐的投资组合方案 (解决"未给出具体方案"的问题)
% 3. 求解基于历史数据的 Markowitz 均值-方差模型 - 针对 n=8
% =========================================================================

clear; clc; close all;

%% 第一部分：静态投资组合优化 (Minimax Risk) - n=4 情况
fprintf('==========================================================\n');
fprintf('第一部分：静态投资组合优化 (Minimax Risk) - n=4\n');
fprintf('==========================================================\n');

% 1.1 数据定义 (n=4)
% 资产: S1, S2, S3, S4
ri = [28, 21, 23, 25];    % 平均收益率 (%)
qi = [2.5, 1.5, 5.5, 2.6];% 风险损失率 (%)
pi = [1, 2, 4.5, 6.5];    % 交易费率 (%)
M = 10000;                % 总资金 (元)
r0 = 0.05;                % 银行利率 5%

% 调用求解函数
[results_4, best_sol_4] = solve_minimax_risk(ri, qi, pi, M, r0, 0:50:1000);

% 输出推荐方案
print_recommendation(best_sol_4, 4);

%% 第一部分：静态投资组合优化 (Minimax Risk) - n=15 情况
fprintf('\n==========================================================\n');
fprintf('第一部分：静态投资组合优化 (Minimax Risk) - n=15\n');
fprintf('==========================================================\n');

% 1.2 数据定义 (n=15)
% 格式：[收益率ri, 风险qi, 费率pi]
% 注意：这里已将百分数转换为数值录入，或保持百分数在函数内统一处理
data_15 = [
    9.6, 42, 2.1;   18.5, 54, 3.2;
    49.4, 60, 6.0;  23.9, 42, 1.5;
    8.1, 1.2, 7.6;  14, 39, 3.4;
    40.7, 68, 5.6;  31.2, 33.43, 3.1;
    33.6, 53.5, 2.7;  36.8, 40, 2.9;
    11.8, 31, 5.1;    9, 5.5, 5.7;
    35, 46, 2.7;  9.4, 5.3, 4.5;
    15, 23, 7.6
];

ri_15 = data_15(:, 1)';
qi_15 = data_15(:, 2)';
pi_15 = data_15(:, 3)';

% 扫描更广的风险范围
risk_range_15 = linspace(0, 3000, 50);
[results_15, best_sol_15] = solve_minimax_risk(ri_15, qi_15, pi_15, M, r0, risk_range_15);

% 输出推荐方案
print_recommendation(best_sol_15, 15);

% 1.3 绘制有效前沿对比图
figure('Name', 'Risk-Return Efficient Frontier');
plot(results_4(:,1), results_4(:,2), 'o-', 'LineWidth', 1.5, 'DisplayName', 'n=4 有效前沿');
hold on;
plot(results_15(:,1), results_15(:,2), 's-', 'LineWidth', 1.5, 'DisplayName', 'n=15 有效前沿');
xlabel('最大风险限额 W (元)');
ylabel('最大净收益 Q (元)');
title('风险-收益有效前沿对比');
legend('Location', 'best');
grid on;


%% 第二部分：Markowitz 均值-方差模型 (n=8, 历史数据)
% 核心修改：增加了夏普比率计算，找出唯一的最佳点
fprintf('\n==========================================================\n');
fprintf('第二部分：Markowitz 均值-方差模型 (n=8)\n');
fprintf('==========================================================\n');

% 2.1 历史数据
history_data = [
    1.075,0.942,0.852,0.815,0.698,1.023,0.851,1.677;
    1.084,1.020,0.735,0.716,0.662,1.002,0.768,1.722;
    1.061,1.056,1.371,1.385,1.318,1.123,1.354,0.760;
    1.052,1.175,1.236,1.266,1.280,1.156,1.025,0.960;
    1.055,1.002,0.926,0.974,1.093,1.030,1.181,1.200;
    1.077,0.982,1.064,1.093,1.146,1.012,1.326,1.295;
    1.109,0.978,1.184,1.256,1.307,1.023,1.048,2.212;
    1.127,0.947,1.323,1.337,1.367,1.031,1.226,1.296;
    1.156,1.003,0.949,0.963,0.990,1.073,0.977,0.688;
    1.117,1.465,1.215,1.187,1.213,1.311,0.981,1.084;
    1.092,0.985,1.224,1.235,1.217,1.080,1.237,0.872;
    1.103,1.159,1.061,1.030,0.903,1.150,1.074,0.825;
    1.080,1.366,1.316,1.326,1.333,1.213,1.562,1.006;
    1.063,1.309,1.186,1.161,1.086,1.156,1.694,1.216;
    1.061,0.925,1.052,1.023,0.959,1.023,1.246,1.244;
    1.071,1.086,1.165,1.179,1.165,1.076,1.283,0.861;
    1.087,1.212,1.316,1.292,1.204,1.142,1.105,0.977;
    1.080,1.054,0.968,0.938,0.830,1.083,0.766,0.922;
    1.057,1.193,1.304,1.342,1.594,1.161,1.121,0.958;
    1.036,1.079,1.076,1.090,1.174,1.076,0.878,0.926;
    1.031,1.217,1.100,1.113,1.162,1.110,1.326,1.146;
    1.045,0.889,1.012,0.999,0.968,0.965,1.078,0.990
];

returns = history_data - 1;
[num_years, num_assets] = size(returns);
mu = mean(returns)';
Sigma = cov(returns);
asset_names = {'债1', '债2', '股1', '股2', '股3', '股4', '股5', '黄金'};

% 扫描有效前沿
target_returns = linspace(min(mu), max(mu)*0.98, 50); 
frontier_risk = [];
frontier_ret = [];
frontier_weights = []; % 存储所有权重

options = optimoptions('quadprog', 'Display', 'off');

for tr = target_returns
    H = Sigma;
    f = zeros(num_assets, 1);
    Aeq = ones(1, num_assets); beq = 1; % sum(x)=1
    A = -mu'; b = -tr;                  % E(R) >= tr
    lb = zeros(num_assets, 1); ub = ones(num_assets, 1);
    
    [x, var_val, exitflag] = quadprog(H, f, A, b, Aeq, beq, lb, ub, [], options);
    
    if exitflag == 1
        risk = sqrt(2 * var_val); 
        ret_val = mu' * x;
        frontier_risk = [frontier_risk, risk];
        frontier_ret = [frontier_ret, ret_val];
        frontier_weights = [frontier_weights; x']; % 存每一行的权重
    end
end

% 2.2 寻找最佳点 (Max Sharpe Ratio)
% 假设无风险利率 (一般取0或者一个很小的值，这里假设为0或参考之前的5%)
risk_free_rate = 0; 
sharpe_ratios = (frontier_ret - risk_free_rate) ./ frontier_risk;
[max_sharpe, idx] = max(sharpe_ratios);

best_risk = frontier_risk(idx);
best_ret = frontier_ret(idx);
best_weights = frontier_weights(idx, :);

% 2.3 输出最终结果
fprintf('\n------------------------------------------------------------\n');
fprintf('【第三问最终答案：最佳投资分配比例】\n');
fprintf('基于最大夏普比率准则 (Max Sharpe Ratio)\n');
fprintf('------------------------------------------------------------\n');
fprintf('推荐组合预期收益率: %.2f%%\n', best_ret * 100);
fprintf('推荐组合风险(标准差): %.4f\n', best_risk);
fprintf('最大夏普比率:       %.4f\n', max_sharpe);
fprintf('\n具体资金分配比例:\n');

for i = 1:num_assets
    if best_weights(i) > 0.001 % 只显示大于0.1%的配置
        fprintf('  - %s : \t%.2f%%\n', asset_names{i}, best_weights(i)*100);
    end
end
fprintf('------------------------------------------------------------\n');

% 2.4 绘图
figure('Name', 'Markowitz Optimal Portfolio');
plot(frontier_risk, frontier_ret, 'b-', 'LineWidth', 1.5); hold on;
% 标记最佳点
plot(best_risk, best_ret, 'rp', 'MarkerSize', 12, 'MarkerFaceColor', 'r');
text(best_risk+0.002, best_ret, '  <-- 最佳推荐点 (Max Sharpe)', 'Color', 'r', 'FontSize', 10);

xlabel('风险 (标准差 \sigma)');
ylabel('预期收益率 E(R)');
title('Markowitz 有效前沿与最佳投资组合');
grid on;



%% ================== 辅助函数定义 ==================

function [results, best_sol] = solve_minimax_risk(ri, qi, pi, M, r0, risk_list)
    % 数据预处理
    r = ri / 100;
    q = qi / 100;
    p = pi / 100;
    n = length(ri);
    
    results = [];
    best_sol = [];
    max_ratio = -1;
    
    fprintf('%-10s %-10s %-50s\n', '风险限额W', '净收益Q', '分配方案(x1..xn, 银行)');
    fprintf('--------------------------------------------------------------------------\n');
    
    % 循环求解不同 W 下的 LP
    for W = risk_list
        % 决策变量 x = [x1, ..., xn, x0] (共 n+1 个)
        % 目标函数: Max Q = sum((ri-pi)xi) + r0*x0
        % matlab linprog 求 min f'x => f = -[ (r-p), r0 ]
        f = -[ (r - p), r0 ];
        
        % 不等式约束 A*x <= b
        % 约束: qi * xi <= W  => 每一行是一个约束
        A = zeros(n, n+1);
        b = zeros(n, 1);
        for i = 1:n
            A(i, i) = q(i);
            b(i) = W;
        end
        
        % 等式约束 Aeq*x = beq
        % 约束: sum((1+pi)xi) + x0 = M
        Aeq = [ (1 + p), 1 ];
        beq = M;
        
        % 边界 lb <= x
        lb = zeros(n+1, 1);
        
        % 求解
        options = optimoptions('linprog', 'Display', 'off');
        [x, fval, exitflag] = linprog(f, A, b, Aeq, beq, lb, [], options);
        
        if exitflag == 1
            Q = -fval;
            results = [results; W, Q];
            
            % 记录并打印
            % 简单的格式化输出前几个资产
            alloc_str = sprintf('%.0f ', x(1:min(n,4))); 
            if n > 4
                alloc_str = [alloc_str '... '];
            end
            alloc_str = [alloc_str sprintf('银行:%.0f', x(end))];
            
            fprintf('%-10.1f %-10.1f [%s]\n', W, Q, alloc_str);
            
            % 寻找最佳推荐点 (收益/风险比最大化，且W>0)
            if W > 0
                ratio = Q / W;
                if ratio > max_ratio
                    max_ratio = ratio;
                    best_sol.W = W;
                    best_sol.Q = Q;
                    best_sol.x = x;
                end
            end
        end
    end
end

function print_recommendation(best_sol, n)
    if isempty(best_sol)
        fprintf('未找到可行解。\n');
        return;
    end
    
    fprintf('\n************************************************\n');
    fprintf('【推荐投资方案 (n=%d)】\n', n);
    fprintf('准则：单位风险收益最大化 (Max Return/Risk Ratio)\n');
    fprintf('------------------------------------------------\n');
    fprintf('建议风险限额 W : %.2f 元\n', best_sol.W);
    fprintf('预期最大净收益 Q : %.2f 元\n', best_sol.Q);
    fprintf('具体资金分配 (总额 M=10000):\n');
    
    x = best_sol.x;
    for i = 1:n
        if x(i) > 1 % 忽略微小数值
            fprintf('  - 购买资产 S%d : %.2f 元\n', i, x(i));
        end
    end
    if x(end) > 1
        fprintf('  - 存入银行    : %.2f 元\n', x(end));
    end
    fprintf('************************************************\n');
end