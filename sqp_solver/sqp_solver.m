function [x_opt, fval, exitflag, output] = sqp_solver(fun, x0, lb, ub, nonlcon, options)
% MY_SQP_SOLVER - 自定义的序列二次规划(SQP)求解器
% 使用BFGS拟牛顿法近似Hessian矩阵
%
% 输入:
%   fun     - 目标函数句柄 f(x)
%   x0      - 初始点 (n×1 向量)
%   lb, ub  - 变量上下界 (n×1 向量)
%   nonlcon - 非线性约束函数句柄 [c, ceq] = nonlcon(x), c(x)<=0
%   options - 优化选项结构体
%
% 输出:
%   x_opt    - 最优解
%   fval     - 最优目标函数值
%   exitflag - 退出标志 (1=成功, 0=达到最大迭代, -1=失败)
%   output   - 输出信息结构体

    %% 参数设置
    if nargin < 6 || isempty(options)
        options = struct();
    end
    
    max_iter = get_option(options, 'MaxIterations', 100);
    tol_opt = get_option(options, 'OptimalityTolerance', 1e-6);
    tol_constr = get_option(options, 'ConstraintTolerance', 1e-6);
    tol_step = get_option(options, 'StepTolerance', 1e-10);
    display = get_option(options, 'Display', 'iter');
    
    n = length(x0);
    x = x0;
    
    % 初始化Hessian矩阵为单位矩阵
    B = eye(n);
    
    % 初始化拉格朗日乘子
    lambda = [];
    
    % 存储迭代历史
    output.iterations = 0;
    output.funcCount = 0;
    output.algorithm = 'SQP with BFGS';
    output.message = '';
    
    % 打印表头
    if strcmp(display, 'iter') || strcmp(display, 'iter-detailed')
        fprintf('\n自定义SQP求解器 (BFGS拟牛顿法)\n');
        fprintf('================================================================\n');
        fprintf(' Iter   Fval          ||c||_max     ||∇L||      Step      Active\n');
        fprintf('================================================================\n');
    end
    
    %% 主迭代循环
    for iter = 1:max_iter
        % 1. 计算当前点的函数值、梯度和约束
        [f, grad_f] = compute_gradient(fun, x);
        [c, ~] = nonlcon(x);
        [grad_c] = compute_constraint_jacobian(nonlcon, x, c);
        
        output.funcCount = output.funcCount + 1 + n + 1;
        
        % 计算约束违反程度
        constr_viol = max([0; c]);
        
        % 2. 求解二次规划子问题
        % min  0.5*d'*B*d + grad_f'*d
        % s.t. c_i + grad_c_i'*d <= 0  (线性化约束)
        %      lb - x <= d <= ub - x   (边界约束)
        
        [d, lambda_qp, qp_success] = solve_qp_subproblem(B, grad_f, grad_c, c, x, lb, ub);
        
        if ~qp_success
            exitflag = -1;
            output.message = 'QP子问题求解失败';
            break;
        end
        
        % 3. 线搜索（使用merit function）
        rho = 1.0 / (max(abs(lambda_qp)) + 1);  % 罚因子
        [alpha, ~] = line_search(fun, nonlcon, x, d, rho);
        
        % 4. 更新变量
        x_new = x + alpha * d;
        
        % 确保在边界内
        x_new = max(lb, min(ub, x_new));
        
        % 5. 计算新点的梯度和约束
        [f_new, grad_f_new] = compute_gradient(fun, x_new);
        [c_new, ~] = nonlcon(x_new);
        [grad_c_new] = compute_constraint_jacobian(nonlcon, x_new, c_new);
        
        % 6. 更新拉格朗日乘子（使用QP子问题的乘子）
        lambda = lambda_qp;
        
        % 7. BFGS更新Hessian矩阵
        s = x_new - x;
        grad_L = grad_f + grad_c * lambda;  % 拉格朗日函数梯度
        grad_L_new = grad_f_new + grad_c_new * lambda;
        y = grad_L_new - grad_L;
        
        B = bfgs_update(B, s, y);
        
        % 8. 计算一阶最优性测度 (KKT条件)
        optimality = norm(grad_L_new);
        
        % 9. 打印迭代信息
        if strcmp(display, 'iter') || strcmp(display, 'iter-detailed')
            fprintf('%4d   %.6e   %.6e   %.4e   %.4e   %d\n', ...
                iter, f_new, constr_viol, optimality, norm(s), sum(abs(c_new) < tol_constr));
        end
        
        % 10. 检查收敛条件
        converged = false;
        if optimality < tol_opt && constr_viol < tol_constr
            exitflag = 1;
            output.message = '最优性条件和约束满足';
            converged = true;
        elseif norm(s) < tol_step
            exitflag = 1;
            output.message = '步长小于容差';
            converged = true;
        end
        
        % 更新迭代变量
        x = x_new;
        f = f_new;
        grad_f = grad_f_new;
        c = c_new;
        grad_c = grad_c_new;
        
        if converged
            break;
        end
    end
    
    output.iterations = iter;
    
    if iter >= max_iter && exitflag ~= 1
        exitflag = 0;
        output.message = '达到最大迭代次数';
    end
    
    x_opt = x;
    fval = f;
    
    % 打印结果
    if strcmp(display, 'iter') || strcmp(display, 'iter-detailed')
        fprintf('================================================================\n');
        fprintf('优化完成: %s\n', output.message);
        fprintf('迭代次数: %d, 函数评估: %d\n', output.iterations, output.funcCount);
        fprintf('最终目标值: %.8e\n', fval);
        fprintf('约束违反: %.8e\n', max([0; c]));
        fprintf('================================================================\n\n');
    end
end

%% =========================================================================
%  辅助函数1: 使用有限差分计算梯度
% =========================================================================
function [f, grad] = compute_gradient(fun, x)
    n = length(x);
    f = fun(x);
    grad = zeros(n, 1);
    h = 1e-8;  % 差分步长
    
    for i = 1:n
        x_plus = x;
        x_plus(i) = x_plus(i) + h;
        f_plus = fun(x_plus);
        grad(i) = (f_plus - f) / h;
    end
end

%% =========================================================================
%  辅助函数2: 计算约束的Jacobian矩阵
% =========================================================================
function grad_c = compute_constraint_jacobian(nonlcon, x, c)
    n = length(x);
    m = length(c);
    grad_c = zeros(n, m);
    h = 1e-8;
    
    for i = 1:n
        x_plus = x;
        x_plus(i) = x_plus(i) + h;
        [c_plus, ~] = nonlcon(x_plus);
        grad_c(i, :) = (c_plus - c)' / h;
    end
end

%% =========================================================================
%  辅助函数3: 求解二次规划子问题 (使用quadprog或简化方法)
% =========================================================================
function [d, lambda, success] = solve_qp_subproblem(H, g, A, b, x, lb, ub)
    n = length(x);
    m = length(b);
    
    try
        % 使用MATLAB的quadprog求解器
        % min 0.5*d'*H*d + g'*d
        % s.t. A'*d <= -b  (线性化约束: c + A'*d <= 0)
        %      lb-x <= d <= ub-x
        
        options_qp = optimoptions('quadprog', 'Display', 'off', ...
            'Algorithm', 'interior-point-convex');
        
        [d, ~, exitflag_qp, ~, lambda_struct] = quadprog(H, g, A', -b, ...
            [], [], lb - x, ub - x, [], options_qp);
        
        if exitflag_qp > 0
            success = true;
            lambda = lambda_struct.ineqlin;
            if isempty(lambda)
                lambda = zeros(m, 1);
            end
        else
            success = false;
            d = zeros(n, 1);
            lambda = zeros(m, 1);
        end
    catch
        % 如果quadprog不可用，使用简化的投影梯度法
        warning('quadprog失败，使用简化求解器');
        d = -H \ g;  % 无约束最优方向
        d = max(lb - x, min(ub - x, d));  % 投影到边界
        lambda = zeros(m, 1);
        success = true;
    end
end

%% =========================================================================
%  辅助函数4: 线搜索 (使用L1罚函数作为merit function)
% =========================================================================
function [alpha, merit_new] = line_search(fun, nonlcon, x, d, rho)
    % Merit function: phi(x) = f(x) + rho * sum(max(0, c(x)))
    
    alpha = 1.0;
    beta = 0.5;      % 回退因子
    c1 = 1e-4;       % Armijo条件参数
    max_backtrack = 20;
    
    % 当前点的merit值
    f0 = fun(x);
    [c0, ~] = nonlcon(x);
    merit0 = f0 + rho * sum(max(0, c0));
    
    for i = 1:max_backtrack
        x_trial = x + alpha * d;
        f_trial = fun(x_trial);
        [c_trial, ~] = nonlcon(x_trial);
        merit_trial = f_trial + rho * sum(max(0, c_trial));
        
        % Armijo条件：充分下降
        if merit_trial <= merit0 - c1 * alpha * norm(d)^2
            merit_new = merit_trial;
            return;
        end
        
        alpha = beta * alpha;
    end
    
    % 如果线搜索失败，返回小步长
    alpha = 1e-4;
    x_trial = x + alpha * d;
    f_trial = fun(x_trial);
    [c_trial, ~] = nonlcon(x_trial);
    merit_new = f_trial + rho * sum(max(0, c_trial));
end

%% =========================================================================
%  辅助函数5: BFGS更新Hessian矩阵
% =========================================================================
function B_new = bfgs_update(B, s, y)
    % BFGS公式:
    % B_new = B - (B*s)*(B*s)' / (s'*B*s) + y*y' / (y'*s)
    
    n = length(s);
    
    % 检查曲率条件: s'*y > 0
    sy = s' * y;
    
    if sy > 1e-8 * norm(s) * norm(y)
        % 标准BFGS更新
        Bs = B * s;
        sBs = s' * Bs;
        
        B_new = B - (Bs * Bs') / sBs + (y * y') / sy;
    else
        % 曲率条件不满足，跳过更新或使用阻尼BFGS
        B_new = B;
    end
    
    % 确保正定性（通过特征值修正）
    [V, D] = eig(B_new);
    D = diag(D);
    D(D < 1e-6) = 1e-6;  % 修正负特征值
    B_new = V * diag(D) * V';
    B_new = 0.5 * (B_new + B_new');  % 确保对称
end

%% =========================================================================
%  辅助函数6: 获取选项值
% =========================================================================
function val = get_option(options, field, default)
    if isfield(options, field)
        val = options.(field);
    else
        val = default;
    end
end
