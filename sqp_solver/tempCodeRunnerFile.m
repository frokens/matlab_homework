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