function solve_open_pit_mining_p2()
    %% 1. 定义基本常量 
    
    % 设施与车辆
    MAX_SHOVELS = 7;         % 最多7台电铲 [cite: 12, 155]
    MAX_TRUCKS = 20;         % 最多20辆卡车 [cite: 12, 10]
    TRUCK_LOAD = 154;        % 卡车载重 (吨) 
    
    % 时间 (分钟)
    SHIFT_MINS = 8 * 60;     % 班次时间 (8小时) [cite: 3, 5]
    SHOVEL_TIME = 5;         % 装车时间 
    DUMP_TIME = 3;           % 卸车时间 
    
    % 速度 (km/h)
    SPEED = 28;              % 卡车平均时速 
    
   % 限制
    MAX_SHOVEL_TRIPS = SHIFT_MINS / SHOVEL_TIME; % 单电铲最大车次 
    MAX_DUMP_TRIPS = SHIFT_MINS / DUMP_TIME;   % 单卸点最大车次 

    %% 2. 输入实例数据 (10个铲位, 5个卸点)

    % 卸点j (列): 1=矿石漏, 2=倒装场I, 3=岩场, 4=岩石漏, 5=倒装场II
    % 铲位i (行): 1...10
    
    % C(i,j): 铲位i到卸点j的距离 (公里) 
    C_raw = [
        5.26, 5.19, 4.21, 4.00, 2.95, 2.74, 2.46, 1.90, 0.64, 1.27; % 1. 矿石漏
        1.90, 0.99, 1.90, 1.13, 1.27, 2.25, 1.48, 2.04, 3.09, 3.51; % 2. 倒装场I
        5.89, 5.61, 5.61, 4.56, 3.51, 3.65, 2.46, 2.46, 1.06, 0.57; % 3. 岩场
        0.64, 1.76, 1.27, 1.83, 2.74, 2.60, 4.21, 3.72, 5.05, 6.10; % 4. 岩石漏
        4.42, 3.86, 3.72, 3.16, 2.25, 2.81, 0.78, 1.62, 1.27, 0.50  % 5. 倒装场II
    ];
    C = C_raw'; % 转置为 10x5 矩阵 C(i,j)

    % 铲位i的储量 (万吨) 
    CK_tons = [0.95, 1.05, 1.00, 1.05, 1.10, 1.25, 1.05, 1.30, 1.35, 1.25] * 1e4; % 矿石
    CY_tons = [1.25, 1.10, 1.35, 1.05, 1.15, 1.35, 1.05, 1.15, 1.35, 1.25] * 1e4; % 岩石

    % 铲位i的矿石品位 (%) [cite: 18, 82]
    P = [30, 28, 29, 32, 31, 33, 32, 31, 33, 31]'; % 10x1 列向量
    
    % 卸点j的需求 (万吨) 
    Q_tons = [1.2, 1.3, 1.3, 1.9, 1.3] * 1e4; % 1x5 行向量

    % 卸点索引
    ore_dumps = [1, 2, 5];   % 矿石卸点
    rock_dumps = [3, 4];    % 岩石卸点 
    
    % 品位限制
    GRADE_MIN = 28.5; 
    GRADE_MAX = 30.5; 

    %% 3. 计算中间变量 (T, A, B, L)
    
    % T(i,j): 周期时间 (分钟) 
    % (装车5 + 卸车3 + 往返运输时间)
    T = (2 * C / SPEED) * 60 + SHOVEL_TIME + DUMP_TIME;
    T_vec = reshape(T', [], 1);
    
    % A(i,j): 路线i-j最多同时运行卡车数 
    A = floor(T / SHOVEL_TIME);

    % B(i,j): 每辆车最多运行次数 (确保非负)
    B = floor((SHIFT_MINS - max(A - 1, 0) * SHOVEL_TIME) ./ T);
    B(B < 0) = 0;

    % L(i,j): 路线i-j最大总车次 
    L = zeros(size(T));
    L = A .* B;
    L = floor(max(L, 0));
    L_vec = reshape(L', [], 1);
    %% 4. 定义 MILP 变量
    
    % 变量 x 是一个 60x1 的列向量
    % x(1)   = x_1,1 (铲位1到卸点1的车次)
    % ...
    % x(50)  = x_10,5 (铲位10到卸点5的车次)
    % x(51)  = f_1 (铲位1是否启用, 0或1) 
    % ...
    % x(60)  = f_10 (铲位10是否启用, 0或1)
    
    n_routes = 50;
    n_shovels = 10;
    n_vars = n_routes + n_shovels;
    
    % 变量索引
    var_trips = 1:n_routes;
    var_shovels = (n_routes + 1):n_vars;
    
    % 整数变量
    intcon = 1:n_vars;
    
    % 边界 (Bounds)
    lb = zeros(n_vars, 1);
    ub = zeros(n_vars, 1);
    ub(var_trips) = L_vec;  % 道路能力约束 
    ub(var_shovels) = 1;   % f_i 是 0-1 变量
    
    %% 5. 构建通用约束 (A_ineq * x <= b_ineq)
    
    % 约束 1: 电铲能力 (10个约束) 
    % sum(x_ij over j) <= 96 * f_i  =>  sum(x_ij) - 96*f_i <= 0
    A1 = zeros(n_shovels, n_vars);
    for i = 1:n_shovels
        cols_xij = (i-1)*5 + (1:5); % 铲位i到所有卸点j
        A1(i, cols_xij) = 1;
        A1(i, 50 + i) = -MAX_SHOVEL_TRIPS;
    end
    b1 = zeros(n_shovels, 1);
    
    % 约束 2: 卸点能力 (5个约束) 
    % sum(x_ij over i) <= 160
    A2 = zeros(5, n_vars);
    for j = 1:5
        cols_xij = j:5:n_routes; % 所有铲位i到卸点j
        A2(j, cols_xij) = 1;
    end
    b2 = ones(5, 1) * MAX_DUMP_TRIPS;
    
    % 约束 3: 铲位矿石储量 (10个约束) 
    % sum(x_ij for j in ore_dumps) * 154 <= CK_i
    A3 = zeros(n_shovels, n_vars);
    for i = 1:n_shovels
        cols_xij = (i-1)*5 + ore_dumps;
        A3(i, cols_xij) = TRUCK_LOAD;
    end
    b3 = CK_tons';
    
    % 约束 4: 铲位岩石储量 (10个约束) 
    % sum(x_ij for j in rock_dumps) * 154 <= CY_i
    A4 = zeros(n_shovels, n_vars);
    for i = 1:n_shovels
        cols_xij = (i-1)*5 + rock_dumps;
        A4(i, cols_xij) = TRUCK_LOAD;
    end
    b4 = CY_tons';

    % 约束 5: 卸点产量任务 (5个约束) 
    % sum(x_ij over i) * 154 >= Q_j  =>  -sum(x_ij) * 154 <= -Q_j
    A5 = zeros(5, n_vars);
    for j = 1:5
        cols_xij = j:5:n_routes;
        A5(j, cols_xij) = -TRUCK_LOAD;
    end
    b5 = -Q_tons';
    
    % 约束 6: 铁含量上限 (3个约束) 
    % sum(x_ij * (p_i - 30.5) over i) <= 0 (for j=1,2,5)
    A6 = zeros(length(ore_dumps), n_vars);
    coeffs_ub = P - GRADE_MAX; % (p_i - 30.5)
    row = 1;
    for j = ore_dumps
        cols_xij = j:5:n_routes;
        A6(row, cols_xij) = coeffs_ub';
        row = row + 1;
    end
    b6 = zeros(length(ore_dumps), 1);
    
    % 约束 7: 铁含量下限 (3个约束) 
    % sum(x_ij * (p_i - 28.5) over i) >= 0  =>  -sum(x_ij * (p_i - 28.5)) <= 0
    A7 = zeros(length(ore_dumps), n_vars);
    coeffs_lb = -(P - GRADE_MIN); % -(p_i - 28.5)
    row = 1;
    for j = ore_dumps
        cols_xij = j:5:n_routes;
        A7(row, cols_xij) = coeffs_lb';
        row = row + 1;
    end
    b7 = zeros(length(ore_dumps), 1);
    
    % 约束 8: 电铲数量约束 (1个约束) 
    % sum(f_i) <= 7
    A8 = zeros(1, n_vars);
    A8(1, var_shovels) = 1;
    b8 = MAX_SHOVELS;
    
    % 约束 9: 卡车数量约束 (题目二核心约束, 1个约束) [cite: 10, 12]
    % sum(x_ij * T_ij / 480 over i,j) <= 20
    A9 = zeros(1, n_vars);
    truck_time_coeff = T_vec / SHIFT_MINS;
    A9(1, var_trips) = truck_time_coeff';
    b9 = MAX_TRUCKS;

    % 合并所有不等式约束
    A_ineq = [A1; A2; A3; A4; A5; A6; A7; A8; A9];
    b_ineq = [b1; b2; b3; b4; b5; b6; b7; b8; b9];
    
    % 均没有等式约束
    A_eq = [];
    b_eq = [];

    %% 6. 定义目标函数
    
    % intlinprog 默认求最小值, 因此最大化目标需要取反
    
    % 目标 P1: Maximize Rock Production [cite: 10, 65]
    % Minimize -sum(x_i,3 + x_i,4)
    f1 = zeros(n_vars, 1);
    for j = rock_dumps
        f1(j:5:n_routes) = -1;
    end
    
    % 目标 P2: Maximize Ore Production [cite: 10, 65]
    % Minimize -sum(x_i,1 + x_i,2 + x_i,5)
    f2 = zeros(n_vars, 1);
    for j = ore_dumps
        f2(j:5:n_routes) = -1;
    end
    
    % 目标 P3: Minimize Total Haulage (ton-km) [cite: 10, 65, 164]
    % Minimize sum(x_ij * c_ij * 154)
    % (为避免数值过大, 我们先最小化 sum(x_ij * c_ij), 最后再乘154)
    f3 = zeros(n_vars, 1);
    C_vec = reshape(C', [], 1); % 行主序向量化
    f3(var_trips) = C_vec;

    %% 7. 求解器设置
    
    % 'iter' 会显示求解过程，'none' 则不显示
    options = optimoptions('intlinprog', 'Display', 'iter');
    
    %% 8. 分步求解
    
    fprintf('--- 步骤 1: 求解 P1 (最大化岩石产量) ---\n');
    [~, fval1, exitflag1] = intlinprog(f1, intcon, A_ineq, b_ineq, A_eq, b_eq, lb, ub, options);
    
    if exitflag1 < 1
        error('步骤 1 未找到可行解。请检查模型约束。');
    end
    max_rock_trips = -fval1;
    fprintf('步骤 1 完成。最大岩石车次: %.2f\n\n', max_rock_trips);

    % ---
    
    fprintf('--- 步骤 2: 求解 P2 (最大化矿石产量) ---\n');
    % 增加 P1 的等式约束
    Aeq_step2 = A_eq;
    beq_step2 = b_eq;
    Aeq_step2(end+1, :) = f1'; % P1的目标函数
    beq_step2(end+1, :) = fval1; % P1的最优解
    
    [~, fval2, exitflag2] = intlinprog(f2, intcon, A_ineq, b_ineq, Aeq_step2, beq_step2, lb, ub, options);
    
    if exitflag2 < 1
        error('步骤 2 未找到可行解。');
    end
    max_ore_trips = -fval2;
    fprintf('步骤 2 完成。最大矿石车次: %.2f\n\n', max_ore_trips);

    % ---
    
    fprintf('--- 步骤 3: 求解 P3 (最小化总运量) ---\n');
    % 增加 P2 的等式约束
    Aeq_step3 = Aeq_step2;
    beq_step3 = beq_step2;
    Aeq_step3(end+1, :) = f2'; % P2的目标函数
    beq_step3(end+1, :) = fval2; % P2的最优解
    
    [x_final, fval_final, exitflag_final] = intlinprog(f3, intcon, A_ineq, b_ineq, Aeq_step3, beq_step3, lb, ub, options);
    
    if exitflag_final < 1
        error('步骤 3 未找到可行解。');
    end
    min_haulage_km_trips = fval_final;
    fprintf('步骤 3 完成。最小运量 (公里-车次): %.2f\n\n', min_haulage_km_trips);

    %% 9. 结果展示
    
    fprintf('========= 题目二：最终生产计划 =========\n\n');
    
    % 提取解
    x_trips_vec = x_final(var_trips);
    X_trips_exact = reshape(x_trips_vec, 5, n_shovels)'; % 10x5 精确车次数矩阵
    X_trips_display = round(X_trips_exact); % 仅用于展示，保持整数
    F_shovels_exact = x_final(var_shovels);
    F_shovels = round(F_shovels_exact);

    if any(abs(X_trips_exact(:) - X_trips_display(:)) > 1e-6)
        warning('解中存在非整数车次数，后续统计将使用精确浮点值。');
    end
    if any(abs(F_shovels_exact - F_shovels) > 1e-6)
        warning('解中的电铲启用变量存在非整数值，已按四舍五入展示。');
    end
    
    % 最终结果计算
    total_rock_trips = sum(X_trips_exact(:, rock_dumps), 'all');
    total_ore_trips = sum(X_trips_exact(:, ore_dumps), 'all');
    total_rock_tons = total_rock_trips * TRUCK_LOAD;
    total_ore_tons = total_ore_trips * TRUCK_LOAD;
    
    total_haulage_ton_km = min_haulage_km_trips * TRUCK_LOAD;

    %% 10. 约束校验 (严格控制)
    tol = 1e-6;
    shovel_trips = sum(X_trips_exact, 2);
    shovel_slack = MAX_SHOVEL_TRIPS * F_shovels_exact - shovel_trips;
    if any(shovel_slack < -tol)
        error('电铲能力约束违反，最小裕度: %.6f', min(shovel_slack));
    end

    dump_trips = sum(X_trips_exact, 1)';
    dump_slack = MAX_DUMP_TRIPS - dump_trips;
    if any(dump_slack < -tol)
        error('卸点能力约束违反，最小裕度: %.6f', min(dump_slack));
    end

    ore_available = CK_tons' - sum(X_trips_exact(:, ore_dumps), 2) * TRUCK_LOAD;
    if any(ore_available < -tol)
        error('矿石储量约束违反，最小裕度: %.6f 吨', min(ore_available));
    end

    rock_available = CY_tons' - sum(X_trips_exact(:, rock_dumps), 2) * TRUCK_LOAD;
    if any(rock_available < -tol)
        error('岩石储量约束违反，最小裕度: %.6f 吨', min(rock_available));
    end

    demand_fulfilled = sum(X_trips_exact, 1)' * TRUCK_LOAD - Q_tons';
    if any(demand_fulfilled < -tol)
        error('卸点产量任务未完成，最小裕度: %.6f 吨', min(demand_fulfilled));
    end

    for idx = 1:length(ore_dumps)
        j = ore_dumps(idx);
        grade_upper = sum(X_trips_exact(:, j) .* (P - GRADE_MAX));
        if grade_upper > tol
            error('卸点 %d 的品位上限约束违反，超出值: %.6f', j, grade_upper);
        end

        grade_lower = -sum(X_trips_exact(:, j) .* (P - GRADE_MIN));
        if grade_lower > tol
            error('卸点 %d 的品位下限约束违反，超出值: %.6f', j, grade_lower);
        end
    end

    total_shovels_exact = sum(F_shovels_exact);
    if total_shovels_exact - MAX_SHOVELS > tol
        error('电铲数量约束违反，当前启用 %.6f 台', total_shovels_exact);
    end

    total_trucks_used = sum(x_trips_vec .* truck_time_coeff);
    if total_trucks_used - MAX_TRUCKS > tol
        error('卡车数量约束违反，超出 %.6f 辆', total_trucks_used - MAX_TRUCKS);
    end
    
    % 1. 总体结论
    fprintf('--- 总体结论 ---\n');
    fprintf('启用电铲数: %d 台 (位于铲位: %s)\n', sum(F_shovels), mat2str(find(F_shovels)'));
    fprintf('使用卡车数: %.2f 辆 (约束为 <= %d)\n', total_trucks_used, MAX_TRUCKS);
    fprintf('总运量 (P3): %.2f 吨公里\n', total_haulage_ton_km);
    fprintf('总岩石产量 (P1): %.0f 吨\n', total_rock_tons);
    fprintf('总矿石产量 (P2): %.0f 吨\n', total_ore_tons);
    
    % 2. 运输车次矩阵 X(i,j)
    dump_names = {'矿石漏', '倒装场I', '岩场', '岩石漏', '倒装场II'};
    shovel_names = arrayfun(@(x) sprintf('铲位 %d', x), 1:10, 'UniformOutput', false);
    
    T_results = array2table(X_trips_display, 'RowNames', shovel_names, 'VariableNames', dump_names);
    fprintf('\n--- 运输车次矩阵 [X_ij] ---\n');
    disp(T_results);
    
    % 3. 卸点产量与品位核查
    fprintf('\n--- 卸点核查 ---\n');
    fprintf('%-10s | %-12s | %-12s | %-10s\n', '卸点', '要求产量(吨)', '实际产量(吨)', '平均品位');
    fprintf('%s\n', repmat('-', 1, 59));
    grade_upper_slacks = [];
    grade_lower_slacks = [];
    
    for j = 1:5
        demand_j = Q_tons(j);
        actual_tons_j = sum(X_trips_exact(:, j)) * TRUCK_LOAD;

        avg_grade_str = '--';
        if ismember(j, ore_dumps)
            total_iron = sum(X_trips_exact(:, j) .* P);
            total_trips = sum(X_trips_exact(:, j));
            if total_trips > 0
                avg_grade = total_iron / total_trips;
                avg_grade_str = sprintf('%.2f', avg_grade);
                grade_upper_slacks(end+1) = GRADE_MAX - avg_grade; %#ok<AGROW>
                grade_lower_slacks(end+1) = avg_grade - GRADE_MIN; %#ok<AGROW>
            else
                avg_grade_str = 'NaN';
            end
        end

        fprintf('%-10s | %12.0f | %12.0f | %-10s\n', ...
            dump_names{j}, demand_j, actual_tons_j, avg_grade_str);
    end

    % 4. 铲位产量明细
    ore_tons_per_shovel = sum(X_trips_exact(:, ore_dumps), 2) * TRUCK_LOAD;
    rock_tons_per_shovel = sum(X_trips_exact(:, rock_dumps), 2) * TRUCK_LOAD;
    shovel_summary = table(ore_tons_per_shovel, rock_tons_per_shovel, 'RowNames', shovel_names);
    fprintf('\n--- 铲位产量明细 (吨) ---\n');
    disp(shovel_summary);

    % 5. 约束裕度汇总
    fprintf('\n--- 约束裕度 (单位: 车次/吨/辆) ---\n');
    fprintf('最小电铲容量裕度: %.2f 车次\n', min(shovel_slack));
    fprintf('最小卸点容量裕度: %.2f 车次\n', min(dump_slack));
    fprintf('最小矿石储量裕度: %.2f 吨\n', min(ore_available));
    fprintf('最小岩石储量裕度: %.2f 吨\n', min(rock_available));
    fprintf('最小卸点产量裕度: %.2f 吨\n', min(demand_fulfilled));
    if ~isempty(grade_upper_slacks)
        fprintf('品位上限最小裕度: %.4f %%\n', min(grade_upper_slacks));
        fprintf('品位下限最小裕度: %.4f %%\n', min(grade_lower_slacks));
    end
    fprintf('卡车数量剩余: %.2f 辆\n', MAX_TRUCKS - total_trucks_used);
    fprintf('电铲数量剩余: %.2f 台\n', MAX_SHOVELS - total_shovels_exact);
end