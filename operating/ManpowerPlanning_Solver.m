function ManpowerPlanning_Solver()
    % =====================================================================
    % 题目12：人力计划问题 - 混合整数线性规划模型 (MILP)
    % =====================================================================
    clc; clear; close all;

    %% 1. 参数定义
    T = 3; % 周期：3年
    I = 3; % 工种：1=不熟练, 2=半熟练, 3=熟练
    
    % 初始人数 W0 [不熟练, 半熟练, 熟练] [cite: 4]
    W0 = [2000; 1500; 1000]; 
    
    % 需求矩阵 D (3行3列，行=工种，列=年份) [cite: 4]
    % Year 1, Year 2, Year 3
    D = [1000, 500, 0;    % 不熟练
         1400, 2000, 2500; % 半熟练
         1000, 1500, 2000];% 熟练
         
    % 自然离职率 [cite: 9]
    % alpha: 工作一年以上 (老员工)
    alpha = [0.10; 0.05; 0.05];
    % beta: 工作不到一年 (新员工)
    beta  = [0.25; 0.20; 0.10];
    
    % 招工上限 R_max [cite: 12]
    R_max = [500; 800; 500];
    
    % 成本参数 (元/人) [cite: 14, 16, 19, 22]
    Cost_Train_12 = 400;
    Cost_Train_23 = 500;
    Cost_Fire = [200; 500; 500];
    Cost_Over = [1500; 2000; 3000];
    Cost_Part = [500; 400; 400];
    
    %% 2. 变量定义与索引映射
    % 为了构建 A*x <= b，我们需要将变量展平。
    % 每年涉及的变量如下 (共20个变量/年 * 3年 = 60个变量):
    % x(1:3): 在岗人数
    % h(1:3): 招聘人数
    % l(1:3): 解雇人数
    % u: 培训 1->2
    % v: 培训 2->3
    % d(1:3): 降级 [d21, d31, d32] (注意顺序)
    % o(1:3): 超员人数
    % p(1:3): 半日工人数
    
    num_vars_per_year = 20;
    total_vars = num_vars_per_year * T;
    
    % 辅助函数：获取变量在总向量中的索引
    % i: 工种(1-3), t: 年份(1-3)
    idx_x = @(i,t) (t-1)*20 + i;
    idx_h = @(i,t) (t-1)*20 + 3 + i;
    idx_l = @(i,t) (t-1)*20 + 6 + i;
    idx_u = @(t)   (t-1)*20 + 10;
    idx_v = @(t)   (t-1)*20 + 11;
    % 降级: d_vec = [d21, d31, d32]
    idx_d = @(k,t) (t-1)*20 + 11 + k; % k=1(2->1), k=2(3->1), k=3(3->2)
    idx_o = @(i,t) (t-1)*20 + 14 + i;
    idx_p = @(i,t) (t-1)*20 + 17 + i;

    %% 3. 约束条件构建
    Aeq = []; beq = []; % 等式约束
    A   = []; b   = []; % 不等式约束
    lb  = zeros(total_vars, 1); % 下界全为0
    ub  = inf(total_vars, 1);   % 上界初始化
    
    % --- 3.1 上界设置 (Bounds) ---
    for t = 1:T
        for i = 1:I
            ub(idx_h(i,t)) = R_max(i); % 招工上限 [cite: 11]
            ub(idx_p(i,t)) = 50;       % 半日工上限 [cite: 22]
        end
        ub(idx_u(t)) = 200; % 不熟练转半熟练上限 [cite: 14]
    end

    % --- 3.2 循环构建每年的约束 ---
    for t = 1:T
        % === 等式约束 1: 需求满足 (Demand Fulfillment) ===
        % x_it = D_it + o_it + 0.5 * p_it
        % 移项: x_it - o_it - 0.5*p_it = D_it
        for i = 1:I
            row = zeros(1, total_vars);
            row(idx_x(i,t)) = 1;
            row(idx_o(i,t)) = -1;
            row(idx_p(i,t)) = -0.5; % [cite: 22]
            Aeq = [Aeq; row];
            beq = [beq; D(i,t)];
        end
        
        % === 等式约束 2: 流量平衡 (Flow Balance) ===
        % 公式: x_t = S_{t-1} + h_t - l_t + 转移进 - 转移出
        
        % 计算 S_{t-1} (留存人员)
        % 注意: 等式要把变量放在左边，常数放在右边
        
        % 工种 1 (不熟练)
        row = zeros(1, total_vars);
        row(idx_x(1,t)) = 1; 
        row(idx_h(1,t)) = -1; 
        row(idx_l(1,t)) = 1; 
        row(idx_u(t))   = 1; % 转出到2
        row(idx_d(1,t)) = -0.5; % 2降级到1 (进来0.5) [cite: 15]
        row(idx_d(2,t)) = -0.5; % 3降级到1 (进来0.5)
        
        if t == 1
            % 第一年: 现有人员全部为老员工
            S_prev = W0(1) * (1 - alpha(1));
            beq_val = S_prev;
        else
            % 后续年份: S = x_{t-1}(1-alpha) + h_{t-1}(alpha - beta)
            % 移项到左边: - (1-alpha)x_{t-1} - (alpha-beta)h_{t-1}
            row(idx_x(1,t-1)) = -(1 - alpha(1));
            row(idx_h(1,t-1)) = -(1 - beta(1)); % 注意: h_{t-1}部分其实也是(1-beta)，因为h*(1-beta)留存
            % 上面数学推导修正：S = (x-h)(1-alpha) + h(1-beta) = x(1-alpha) - h(1-alpha) + h(1-beta) 
            % = x(1-alpha) + h(alpha - beta). 
            % 所以系数是 -(1-alpha) 和 -(alpha-beta)
            row(idx_h(1,t-1)) = -(alpha(1) - beta(1)); 
            beq_val = 0;
        end
        Aeq = [Aeq; row]; beq = [beq; beq_val];
        
        % 工种 2 (半熟练)
        row = zeros(1, total_vars);
        row(idx_x(2,t)) = 1;
        row(idx_h(2,t)) = -1;
        row(idx_l(2,t)) = 1;
        row(idx_u(t))   = -1; % 1升级进来
        row(idx_v(t))   = 1;  % 升级到3 (转出)
        row(idx_d(1,t)) = 1;  % 降级到1 (转出)
        row(idx_d(3,t)) = -0.5; % 3降级到2 (进来0.5)
        
        if t == 1
            S_prev = W0(2) * (1 - alpha(2));
            beq_val = S_prev;
        else
            row(idx_x(2,t-1)) = -(1 - alpha(2));
            row(idx_h(2,t-1)) = -(alpha(2) - beta(2));
            beq_val = 0;
        end
        Aeq = [Aeq; row]; beq = [beq; beq_val];
        
        % 工种 3 (熟练)
        row = zeros(1, total_vars);
        row(idx_x(3,t)) = 1;
        row(idx_h(3,t)) = -1;
        row(idx_l(3,t)) = 1;
        row(idx_v(t))   = -1; % 2升级进来
        row(idx_d(2,t)) = 1;  % 降级到1 (转出)
        row(idx_d(3,t)) = 1;  % 降级到2 (转出)
        
        if t == 1
            S_prev = W0(3) * (1 - alpha(3));
            beq_val = S_prev;
        else
            row(idx_x(3,t-1)) = -(1 - alpha(3));
            row(idx_h(3,t-1)) = -(alpha(3) - beta(3));
            beq_val = 0;
        end
        Aeq = [Aeq; row]; beq = [beq; beq_val];

        % === 不等式约束 1: 熟练工培训限制 (Training Limit V) ===
        % v_t <= 0.25 * x_{3,t}  =>  v_t - 0.25 * x_{3,t} <= 0 [cite: 14]
        row = zeros(1, total_vars);
        row(idx_v(t)) = 1;
        row(idx_x(3,t)) = -0.25;
        A = [A; row];
        b = [b; 0];
        
        % === 不等式约束 2: 超员总数限制 (Overmanning Total) ===
        % sum(o_it) <= 150 [cite: 17]
        row = zeros(1, total_vars);
        row(idx_o(1,t)) = 1;
        row(idx_o(2,t)) = 1;
        row(idx_o(3,t)) = 1;
        A = [A; row];
        b = [b; 150];
    end
    
    %% 4. 求解问题 1: 最小化解雇人数 [cite: 23]
    disp('------------------------------------------------');
    disp('正在求解问题 1: 最小化解雇人数...');
    
    f1 = zeros(total_vars, 1);
    for t = 1:T
        for i = 1:I
            f1(idx_l(i,t)) = 1; % 目标函数系数为1
        end
    end
    
    % 设置整数变量索引 (所有变量逻辑上应为整数)
    intcon = 1:total_vars;
    
    options = optimoptions('intlinprog', 'Display', 'off');
    [x_sol1, fval1, exitflag1] = intlinprog(f1, intcon, A, b, Aeq, beq, lb, ub, options);
    
    if exitflag1 > 0
        fprintf('问题1 最优解: 总解雇人数 = %d 人\n', fval1);
        print_solution(x_sol1, T, idx_x, idx_h, idx_l, idx_u, idx_v, idx_o, idx_p);
    else
        disp('问题1 求解失败');
    end
    
    %% 5. 求解问题 2: 最小化费用 [cite: 24]
    disp('------------------------------------------------');
    disp('正在求解问题 2: 最小化总费用...');
    
    f2 = zeros(total_vars, 1);
    for t = 1:T
        % 解雇费用 [cite: 16]
        f2(idx_l(1,t)) = Cost_Fire(1);
        f2(idx_l(2,t)) = Cost_Fire(2);
        f2(idx_l(3,t)) = Cost_Fire(3);
        
        % 超员费用 [cite: 19]
        f2(idx_o(1,t)) = Cost_Over(1);
        f2(idx_o(2,t)) = Cost_Over(2);
        f2(idx_o(3,t)) = Cost_Over(3);
        
        % 半日工费用 [cite: 22]
        f2(idx_p(1,t)) = Cost_Part(1);
        f2(idx_p(2,t)) = Cost_Part(2);
        f2(idx_p(3,t)) = Cost_Part(3);
        
        % 培训费用 [cite: 14]
        f2(idx_u(t)) = Cost_Train_12;
        f2(idx_v(t)) = Cost_Train_23;
    end
    
    [x_sol2, fval2, exitflag2] = intlinprog(f2, intcon, A, b, Aeq, beq, lb, ub, options);
    
    if exitflag2 > 0
        fprintf('问题2 最优解: 最小总费用 = %d 元\n', fval2);
        print_solution(x_sol2, T, idx_x, idx_h, idx_l, idx_u, idx_v, idx_o, idx_p);
        
        % 计算节省费用分析
        % 注意：这里简单展示每年的各项开支
        analyze_savings(x_sol2, T, idx_l, idx_o, idx_p, idx_u, idx_v, Cost_Fire, Cost_Over, Cost_Part, Cost_Train_12, Cost_Train_23);
    else
        disp('问题2 求解失败');
    end

end

%% 辅助函数：打印结果
function print_solution(x, T, idx_x, idx_h, idx_l, idx_u, idx_v, idx_o, idx_p)
    fprintf('\n%6s %8s %8s %8s %8s %8s %8s %8s %8s\n', 'Year', 'Level', 'Hold(x)', 'Hire(h)', 'Fire(l)', 'Over(o)', 'Part(p)', 'Tr(u/v)', 'Downgrade');
    for t = 1:T
        fprintf('----------------------------------------------------------------------------\n');
        for i = 1:3
            val_x = x(idx_x(i,t));
            val_h = x(idx_h(i,t));
            val_l = x(idx_l(i,t));
            val_o = x(idx_o(i,t));
            val_p = x(idx_p(i,t));
            
            % 培训显示
            tr_str = '-';
            if i==1, tr_str = sprintf('u=%d', x(idx_u(t))); end
            if i==2, tr_str = sprintf('v=%d', x(idx_v(t))); end
            
            fprintf('  Y%d    L%d   %6d   %6d   %6d   %6d   %6d   %8s\n', ...
                t, i, round(val_x), round(val_h), round(val_l), round(val_o), round(val_p), tr_str);
        end
    end
    fprintf('\n');
end

%% 辅助函数：费用结构分析
function analyze_savings(x, T, idx_l, idx_o, idx_p, idx_u, idx_v, C_Fire, C_Over, C_Part, C_Tr12, C_Tr23)
    disp('--- 费用结构分析 (按年/按类型) ---');
    total_savings = 0; 。
    
    fprintf('%-6s %-12s %-12s %-12s %-12s %-12s\n', 'Year', 'FireCost', 'OverCost', 'PartTime', 'TrainCost', 'Total');
    for t = 1:T
        c_fire = 0; c_over = 0; c_part = 0; c_train = 0;
        for i=1:3
            c_fire = c_fire + x(idx_l(i,t)) * C_Fire(i);
            c_over = c_over + x(idx_o(i,t)) * C_Over(i);
            c_part = c_part + x(idx_p(i,t)) * C_Part(i);
        end
        c_train = x(idx_u(t)) * C_Tr12 + x(idx_v(t)) * C_Tr23;
        
        year_total = c_fire + c_over + c_part + c_train;
        fprintf('  Y%d    %-12d %-12d %-12d %-12d %-12d\n', t, c_fire, c_over, c_part, c_train, year_total);
    end
end