% calculate_R.m (Corrected)
% 计算瞬时累计融化厚度 R(t) = integral(r(tau), 0, t)
% 基于  的 r(t) 定义

function R_t = calculate_R(t, u)
    
    % 融化速率 r(t) 的参数
    K1 = 4e-7;  % 
    A = 1625;   % 
    K2 = 3/40;  % [cite: 639, 640]
    
    t_breakpoint = 500 / (3 * u); % 融化速率分界点 
    
    % --- 这是修正后的积分公式 ---
    % R(t) = K1*u*(3+u) * [ (A/2)*t^2 - u*t^3 ]
    R_at_breakpoint = K1 * u * (3 + u) * ( (A/2) * t_breakpoint^2 - u * t_breakpoint^3 );
    % --------------------------

    if t < t_breakpoint
        % 第一阶段: R(t) = K1*u*(3+u) * [ (A/2)*t^2 - u*t^3 ]
        R_t = K1 * u * (3 + u) * ( (A/2) * t^2 - u * t^3 );
    else
        % 第二阶段: R(t) = R(t_s) + K2*(3+u)*(t - t_s)
        R_t = R_at_breakpoint + K2 * (3 + u) * (t - t_breakpoint);
    end
end