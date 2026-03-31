% --- 1. 定义问题参数 ---
L = [4, 6, 8, 11, 15, 17, 19, 23, 31, 37]; % 需求长度
D = [60, 45, 35, 30, 25, 20, 20, 15, 15, 10]; % 需求数量
L_raw = 97; % 原料长度
L_min = 4;  % 最小需求长度
K = 10;     % 模式数量限制
N_j = 10;   % 需求种类数量
WASTE_CAP = 5; % 单根原料允许的最大余料 (米), 设为 L_raw 表示不限制

OVERPRODUCTION_FRACTION = 0.0;            % 默认不允许相对超产
MIN_OVERPRODUCTION_ALLOWANCE = 0;         % 默认不允许绝对超产
OVERPRODUCTION_PENALTY_PER_PIECE = 5;     % 超产件数在目标中施加的惩罚
OVERPRODUCTION_LENGTH_PENALTY = 0.05;     % 超产长度的额外惩罚
UNDERPRODUCTION_PENALTY_PER_PIECE = 50;   % 欠产件数的重罚，强制满足需求
UNDERPRODUCTION_LENGTH_PENALTY = 0.5;     % 欠产长度的额外惩罚

overprod_allowance = max(MIN_OVERPRODUCTION_ALLOWANCE, ceil(OVERPRODUCTION_FRACTION * D));
overprod_allowance = overprod_allowance(:);

total_length_required = sum(L .* D);
lower_bound_pipes = ceil(total_length_required / L_raw);

% 变量总数: 10 (x_i) + 10*10 (r_ji) = 110
nvars = K + K * N_j;

% --- 2. 变量边界 (Bounds) ---
lb = zeros(nvars, 1);
ub = zeros(nvars, 1);

% 2a. x_i (v(1) to v(K)) 的边界
% x_i 的下界是0，上界取一个略大于理论下界的值以留出搜索空间
ub(1:K) = lower_bound_pipes + 22; 

% 2b. r_ji (v(K+1) to v(nvars)) 的边界
% r_ji 的上界是 floor(L_raw / L_j)
r_ub = floor(L_raw ./ L); 
ub_r_matrix = repmat(r_ub', K, 1); % 按模式重复K次
ub(K+1:nvars) = ub_r_matrix;

% --- 3. 线性约束 (A, b, Aeq, beq) ---
% 我们使用线性约束来帮助 'ga' 缩小搜索范围 (参考PPT方法 [cite: 1355-1359, 1365])

% 约束 1: 总根数下界: sum(x_i) >= lower_bound_pipes
% (即 -sum(x_i) <= -lower_bound_pipes)
A1 = [-ones(1, K), zeros(1, K * N_j)];
b1 = -lower_bound_pipes; % 理论下界 [cite: 1359]

% 约束 2: 总根数上界: sum(x_i) <= 60
A2 = [ones(1, K), zeros(1, K * N_j)];
b2 = 60; % 合理上界 [cite: 1365]
% [cite_start]% 约束 3: 对称性破除: x_i >= x_i+1 (即 x_i+1 - x_i <= 0) [cite: 1366]
A3 = zeros(K - 1, nvars);
for i = 1:(K - 1)
    A3(i, i) = -1;
    A3(i, i + 1) = 1;
end
b3 = zeros(K - 1, 1);

A = [A1; A2; A3];
b = [b1; b2; b3];

Aeq = [];
beq = [];

% --- 4. 整数变量 (intcon) ---
% [cite_start]% 所有110个变量都是整数 [cite: 1349, 1351]
intcon = 1:nvars;

% --- 5. 设置 'ga' 求解器选项 ---
% 注意: 这是一个非常难的MINLP问题, ga是启发式算法
% 它会尽力找到一个高质量的"可行解"，但不保证是"全局最优解"
opts = optimoptions('ga', ...
    'PopulationSize', 200, ...
    'MaxGenerations', 500, ...
    'EliteCount', 20, ...
    'FunctionTolerance', 1e-6, ...
    'ConstraintTolerance', 1e-6, ...
    'Display', 'iter', ...
    'PlotFcn', @gaplotbestf);

% --- 6. 运行求解器 ---
fprintf('开始求解 MINLP 问题...\n');
fprintf('这可能需要几分钟时间... (ga 正在搜索110维的整数空间)\n');
fprintf('需求总长度: %d 米, 原料根数理论下界: %d 根\n', total_length_required, lower_bound_pipes);
fprintf('单根允许余料上限: %d 米\n', WASTE_CAP);
fprintf('允许超产件数向量: [');
fprintf('%d ', overprod_allowance);
fprintf(']\n');

% 目标函数: Min sum(x_i) 并处罚超产 [cite: 1337]
objFun = @(v) penalized_objective(v, L, D, K, N_j, ...
    OVERPRODUCTION_PENALTY_PER_PIECE, OVERPRODUCTION_LENGTH_PENALTY, ...
    UNDERPRODUCTION_PENALTY_PER_PIECE, UNDERPRODUCTION_LENGTH_PENALTY);

% 非线性约束
nonlcon = @(v) nonlinear_constraints_limited(v, L, D, L_raw, L_min, K, N_j, WASTE_CAP, overprod_allowance);

[v_sol, fval] = ga(objFun, nvars, A, b, Aeq, beq, lb, ub, nonlcon, intcon, opts);

% --- 7. 显示结果 ---
if ~isempty(v_sol)
    fprintf('\n========== 最终下料方案 (模式限制) ==========\n');
    fprintf('GA 目标值 (含罚项): %.4f\n', fval);
    
    raw_solution = v_sol(:);
    x_exact = raw_solution(1:K);
    x_exact = x_exact(:);
    r_exact_vec = raw_solution(K+1:nvars);
    r_exact_vec = r_exact_vec(:);
    r_exact_matrix = reshape(r_exact_vec, [N_j, K])';
    produced_exact = r_exact_matrix' * x_exact;

    total_bars_display = sum(round(v_sol(1:K)));
    fprintf('使用原料总根数(四舍五入): %d\n', total_bars_display);
    x_sol = round(v_sol(1:K));
    x_sol = x_sol(:);
    r_sol_vec = round(v_sol(K+1:nvars));
    r_sol_vec = r_sol_vec(:);
    r_sol_matrix = reshape(r_sol_vec, [N_j, K])'; % 变为 K x N_j 矩阵
    
    fprintf('\n--- 模式使用次数 (x_i) ---\n');
    for i = 1:K
        if x_sol(i) > 0
            fprintf('模式 %d: 使用 %d 根\n', i, x_sol(i));
        end
    end
    
    fprintf('\n--- 模式定义 (r_ji) ---\n');
    fprintf('       ');
    for j = 1:N_j
        fprintf('%2dm | ', L(j));
    end
    fprintf('总长 | 余料\n');
    fprintf('%s\n', repmat('-', 1, 7 + N_j*5 + 10));
    
    total_produced = zeros(N_j, 1);
    for i = 1:K
        if x_sol(i) > 0
            fprintf('模式 %2d: ', i);
            total_len = 0;
            for j = 1:N_j
                fprintf('%2d | ', r_sol_matrix(i, j));
                total_len = total_len + r_sol_matrix(i, j) * L(j);
                total_produced(j) = total_produced(j) + r_sol_matrix(i, j) * x_sol(i);
            end
            fprintf('%3d m | %2d m\n', total_len, L_raw - total_len);
        end
    end
    
    fprintf('%s\n', repmat('-', 1, 7 + N_j*5 + 10));
    fprintf('总产量: ');
    for j = 1:N_j
        fprintf('%2d | ', total_produced(j));
    end
    fprintf('\n需求量: ');
    for j = 1:N_j
        fprintf('%2d | ', D(j));
    end
    fprintf('\n');
    fprintf('超产量: ');
    for j = 1:N_j
        fprintf('%2d | ', total_produced(j) - D(j));
    end
    fprintf('\n');

    fprintf('原始 GA 解产量(未取整): ');
    for j = 1:N_j
        fprintf('%.2f | ', produced_exact(j));
    end
    fprintf('\n');

    c_exact = nonlinear_constraints_limited(raw_solution, L, D, L_raw, L_min, K, N_j, WASTE_CAP, overprod_allowance);
    max_violation_exact = max(c_exact);
    if max_violation_exact > 1e-6
        fprintf('\n[警告] GA 原始解违反约束，最大违反值 %.4f。\n', max_violation_exact);
    end

    v_check = [x_sol; r_sol_vec];
    c_check = nonlinear_constraints_limited(v_check, L, D, L_raw, L_min, K, N_j, WASTE_CAP, overprod_allowance);
    max_violation_int = max(c_check);
    if max_violation_int > 1e-6
        fprintf('[警告] 四舍五入后的整数解违反约束，最大违反值 %.4f。\n', max_violation_int);
    end

    integrality_gap = max(abs(raw_solution - round(raw_solution)));
    if integrality_gap > 1e-6
        fprintf('[提示] GA 输出存在非整数变量，最大偏差 %.4g；可尝试增大种群、代数或调整约束。\n', integrality_gap);
    end
    
else
    fprintf('\n求解器未找到可行解。\n');
    fprintf('请尝试增加 PopulationSize 或 MaxGenerations。\n');
end

function cost = penalized_objective(v, L, D, K, N_j, overPiecePenalty, overLengthPenalty, underPiecePenalty, underLengthPenalty)
% 对超产方案施加代价，引导 GA 控制各规格的产量
    x = v(1:K);
    r_vec = v(K+1:K + K * N_j);

    x = x(:);                    % 强制列向量
    r_vec = r_vec(:);            % 保证匹配 reshape 的期望
    r_matrix = reshape(r_vec, [N_j, K])';

    produced = r_matrix' * x;                % 各规格总产量
    demand = D(:);
    over_production = max(0, produced - demand);
    under_production = max(0, demand - produced);

    cost = sum(x) ...                        % 原始目标: 最少原料根数
        + overPiecePenalty * sum(over_production) ...
        + overLengthPenalty * dot(over_production, L(:)) ...
        + underPiecePenalty * sum(under_production) ...
        + underLengthPenalty * dot(under_production, L(:));
end