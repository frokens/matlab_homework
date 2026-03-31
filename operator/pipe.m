% -------------------------------------------------------------------------
% 1. 问题参数定义
% -------------------------------------------------------------------------
L_raw = 97; % 原料钢管长度 (米)
L = [4, 6, 8, 11, 15, 17, 19, 23, 31, 37]'; % 需求长度 (列向量)
D = [60, 45, 35, 30, 25, 20, 20, 15, 15, 10]'; % 需求数量 (列向量)

num_demands = length(L); % 需求种类的数量 (10)
tolerance = 1e-6; % 浮点数精度容忍度

% -------------------------------------------------------------------------
% 2. 初始化 (Initialization)
% -------------------------------------------------------------------------

PatternMatrix = zeros(num_demands, num_demands);
for i = 1:num_demands
    % 模式 i: 只切割 L(i) 长度的钢管，尽可能多
    PatternMatrix(i, i) = floor(L_raw / L(i));
end

fprintf('列生成开始...\n');
fprintf('使用 %d 种 "纯模式" 进行初始化。\n', num_demands);

lp_options = optimoptions('linprog', 'Display', 'none');
ilp_options = optimoptions('intlinprog', 'Display', 'none');

iteration = 1;

% -------------------------------------------------------------------------
% 3. 列生成主循环
% -------------------------------------------------------------------------
while true
    num_patterns = size(PatternMatrix, 2);
    
    % --- 步骤 3a: 求解受限主问题 (RMP) ---
    % 目标: Min sum(x_j)
    f_rmp = ones(num_patterns, 1);
    
    % 约束: PatternMatrix * x >= D   (即 -PatternMatrix * x <= -D)
    A_rmp = -PatternMatrix;
    b_rmp = -D;
    
    % 变量下界: x_j >= 0
    lb_rmp = zeros(num_patterns, 1);
    
    % 求解 LP
    [x, fval_lp, ~, ~, lambda] = linprog(f_rmp, A_rmp, b_rmp, [], [], lb_rmp, [], lp_options);
    
    % 获取对偶价格 (影子价格)
    % lambda.ineqlin 对应 A*x <= b 约束，即 -P*x <= -D
    pi = lambda.ineqlin;

    fprintf('迭代 %d: RMP (LP) 已求解。理论根数: %.4f\n', iteration, fval_lp);

    % --- 步骤 3b: 求解子问题 (背包问题) ---
    % 目标: Max sum(pi_i * a_i)  --> Min -sum(pi_i * a_i)
    f_sub = -pi;
    
    % 约束: sum(L_i * a_i) <= L_raw (97)
    A_sub = L'; % 1x10 行向量
    b_sub = L_raw;
    
    % 变量类型: a_i 必须为整数
    intcon_sub = 1:num_demands;
    
    % 变量边界: 0 <= a_i <= floor(L_raw / L_i)
    lb_sub = zeros(num_demands, 1);
    ub_sub = floor(L_raw ./ L);
    
    % 求解整数背包问题
    [new_pattern, V_neg] = intlinprog(f_sub, intcon_sub, A_sub, b_sub, [], [], lb_sub, ub_sub, ilp_options);
    
    % 新模式的"价值"
    V_max = -V_neg;
    
    % --- 步骤 3c: 检查终止条件 ---
    % 判别数 (Reduced Cost) = 1 - V_max
    % 如果 V_max <= 1, 说明没有"有利可图"的新模式了
    if V_max <= (1 + tolerance)
        fprintf('列生成终止: V_max = %.6f <= 1。未找到更有价值的新模式。\n', V_max);
        fprintf('总共生成了 %d 种模式。\n', num_patterns);
        break;
    else
        fprintf('  -> 子问题已求解: 找到新模式, V_max = %.6f > 1。\n', V_max);
        % 将新模式 (列) 添加到主问题中
        PatternMatrix = [PatternMatrix, round(new_pattern)];
        iteration = iteration + 1;
    end
end

% -------------------------------------------------------------------------
% 4. 求解最终的整数规划问题 (ILP)
% -------------------------------------------------------------------------
% 此时, PatternMatrix 包含了所有找到的 "好" 模式
fprintf('\n--- 求解最终整数规划 (ILP) ---\n');

num_final_patterns = size(PatternMatrix, 2);

% 目标: Min sum(x_j)
f_ilp = ones(num_final_patterns, 1);

% 约束: PatternMatrix * x >= D   (即 -PatternMatrix * x <= -D)
A_ilp = -PatternMatrix;
b_ilp = -D;

% 变量类型: x_j 必须为整数
intcon_ilp = 1:num_final_patterns;

% 变量下界: x_j >= 0
lb_ilp = zeros(num_final_patterns, 1);

% 求解最终的 ILP
[x_final_full, Z_final_full, exitflag_full] = intlinprog(f_ilp, intcon_ilp, A_ilp, b_ilp, [], [], lb_ilp, [], ilp_options);

if exitflag_full < 1
    fprintf('警告: 最终 ILP 求解未收敛或未找到可行解。\n');
else
    display_cutting_plan(PatternMatrix, L_raw, L, D, x_final_full, Z_final_full, '最终下料方案');
end

% -------------------------------------------------------------------------
% 5. 求解最终的、带模式数量约束的整数规划 (ILP)
% -------------------------------------------------------------------------
fprintf('\n--- 求解带 10 种模式约束的最终 ILP ---\n');

K = size(PatternMatrix, 2); % 通过列生成找到的总模式数
max_patterns = 10;
M = sum(D); % Big-M 常数

% 变量顺序: [x_1, ..., x_K, y_1, ..., y_K]'
num_vars = 2 * K;

% 目标函数: Min sum(x_j)
f_ilp_limit = [ones(K, 1); zeros(K, 1)];

% 变量类型: x_j 整数, y_j 二进制
intcon_ilp_limit = 1:num_vars;

% 边界
lb_ilp_limit = zeros(num_vars, 1);
ub_ilp_limit = [repmat(M, K, 1); ones(K, 1)];

% 不等式约束 A*x <= b
num_constraints_demand = num_demands;
num_constraints_limit = 1;
num_constraints_link = K;

A_ilp_limit = zeros(num_constraints_demand + num_constraints_limit + num_constraints_link, num_vars);
b_ilp_limit = zeros(size(A_ilp_limit, 1), 1);

% 需求约束: -PatternMatrix * x <= -D
A_ilp_limit(1:num_demands, 1:K) = -PatternMatrix;
b_ilp_limit(1:num_demands) = -D;

% 模式数量约束: sum(y_j) <= max_patterns
A_ilp_limit(num_demands + 1, K + 1:end) = 1;
b_ilp_limit(num_demands + 1) = max_patterns;

% Big-M 链接约束: x_j - M*y_j <= 0
A_ilp_limit(num_demands + 2:end, 1:K) = eye(K);
A_ilp_limit(num_demands + 2:end, K + 1:end) = -M * eye(K);

% 求解最终的 MILP
[sol_final_limit, Z_final_limit, exitflag_limit] = intlinprog(f_ilp_limit, intcon_ilp_limit, A_ilp_limit, b_ilp_limit, [], [], lb_ilp_limit, ub_ilp_limit, ilp_options);

if exitflag_limit < 1
    fprintf('警告: 带模式数量约束的最终 ILP 求解未收敛或未找到可行解。\n');
else
    x_final_limit = sol_final_limit(1:K);
    y_final_limit = sol_final_limit(K + 1:end);
    used_patterns = sum(y_final_limit > 0.5);
    header_text = sprintf('最终下料方案 (最多 %d 种模式)', max_patterns);
    display_cutting_plan(PatternMatrix, L_raw, L, D, x_final_limit, Z_final_limit, header_text, used_patterns);
end

% -------------------------------------------------------------------------
% 6. 辅助函数: 格式化输出切割方案
% -------------------------------------------------------------------------
function display_cutting_plan(PatternMatrix, L_raw, L, D, x_solution, objective_value, header_text, used_pattern_count)
    if nargin < 8
        used_pattern_count = [];
    end
    
    tolerance_local = 1e-6;
    rounded_counts = round(x_solution);
    rounded_counts(abs(rounded_counts) < tolerance_local) = 0;
    rounded_counts = max(rounded_counts, 0);
    
    if isempty(used_pattern_count)
        used_pattern_count = sum(rounded_counts > 0);
    end
    
    fprintf('\n========== %s ==========\n', header_text);
    fprintf('最节省 (总根数): %d 根原料钢管\n', round(objective_value));
    fprintf('使用了 %d 种不同的模式。\n', used_pattern_count);
    fprintf('----------------------------------------\n');
    
    num_demands_local = length(L);
    
    % 显示标题
    fprintf('%-8s | %-6s |', '模式 #', '使用次数');
    for i = 1:num_demands_local
        fprintf(' %2dm |', L(i));
    end
    fprintf(' 余料(m)\n');
    fprintf('%s\n', repmat('-', 1, 17 + num_demands_local * 5 + 8));
    
    total_produced = zeros(num_demands_local, 1);
    for j = 1:length(rounded_counts)
        count = rounded_counts(j);
        if count > 0
            pattern = PatternMatrix(:, j);
            fprintf('模式 %-5d | %-6d |', j, count);
            
            total_len = 0;
            for i = 1:num_demands_local
                fprintf(' %2d |', pattern(i));
                total_len = total_len + pattern(i) * L(i);
            end
            
            fprintf(' %d\n', L_raw - total_len);
            total_produced = total_produced + pattern * count;
        end
    end
    
    fprintf('%s\n', repmat('-', 1, 17 + num_demands_local * 5 + 8));
    fprintf('总产量:    ');
    for i = 1:num_demands_local
        fprintf(' %2d |', total_produced(i));
    end
    fprintf('\n');
    fprintf('需求量:    ');
    for i = 1:num_demands_local
        fprintf(' %2d |', D(i));
    end
    fprintf('\n');
end