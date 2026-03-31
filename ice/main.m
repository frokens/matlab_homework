% calculate_costs.m
% 主程序：循环计算冰山运输成本

clear; clc;

% --- 输入参数 ---
speeds_u = [1, 3, 5]; % 船速 (km/h)
volumes_V0 = [5e6, 1e7, 1e8]; % 初始体积 (m^3)

% 固定的模型参数
DIST_L = 9600; % 总航程 (km)
C1_FUEL = 0.3;
C2_FUEL = 6;
C3_FUEL = -1;
WATER_CONV_RATE = 0.85;
HOURLY_STEP = 1/24; % 1小时的步长 (天)

% --- 表头 ---
fprintf('u (km/h) | V0 (m^3)   | T (days) | V(T) (m^3)   | W_final (m^3) | Q_Fuel (E) | R_Rent (E) | S_Total (E) | Y (E/m^3)\n');
fprintf(repmat('-', 1, 130));
fprintf('\n');

% --- 枚举法循环 ---
for i = 1:length(speeds_u)
    for j = 1:length(volumes_V0)
        
        u = speeds_u(i);
        V0 = volumes_V0(j);
        
        % 1. 基本计算
        T_days = DIST_L / (24 * u); % 总航行天数
        L0_m = V0^(1/3); % 初始边长
        
        % 2. 租金 (R)
        daily_rent = getDailyRent(V0);
        R_cost = daily_rent * T_days;
        
        % 3. 模拟航行 (用于燃料 Q 和 最终体积 V(T))
        % 按照  建议，使用1小时步长
        time_steps = (0:HOURLY_STEP:T_days)';
        if time_steps(end) ~= T_days
            time_steps = [time_steps; T_days]; % 确保包含终点
        end
        
        n_steps = length(time_steps);
        V_t_vec = zeros(n_steps, 1);
        q_t_vec = zeros(n_steps, 1);
        
        for k = 1:n_steps
            t = time_steps(k);
            
            % 计算瞬时体积 V(t)
            R_t = calculate_R(t, u); % 累计融化厚度
            L_t = L0_m - 2 * R_t;
            V_t = max(0, L_t)^3;
            V_t_vec(k) = V_t;
            
            % 计算瞬时燃料日耗 q(t)
            if V_t > 1e-9 % 避免 log(0)
                logV = log10(V_t);
                q_t = 7.2 * u * (u + C2_FUEL) * (logV + C3_FUEL);
                q_t_vec(k) = max(0, q_t); % 燃料消耗不能为负
            else
                q_t_vec(k) = 0; % 如果冰山融化完，燃料消耗为0
            end
        end
        
        % 4. 计算总燃料费 Q (使用梯形法积分)
        Q_cost = trapz(time_steps, q_t_vec);
        
        % 5. 最终体积 V(T) 和 水量 W
        V_T = V_t_vec(end);
        W_final = WATER_CONV_RATE * V_T;
        
        % 6. 总费用 S 和 单位费用 Y
        S_total = R_cost + Q_cost;
        
        Y_unit_cost = inf; % 默认为无穷大
        if W_final > 1e-9 % 避免除以0
            Y_unit_cost = S_total / W_final;
        end
        
        % 7. 打印结果
        fprintf('%-10.1f | %-10.2e | %-8.2f | %-12.3e | %-13.3e | %-10.0f | %-10.0f | %-11.0f | %-10.5f\n', ...
                u, V0, T_days, V_T, W_final, Q_cost, R_cost, S_total, Y_unit_cost);
    end
    end