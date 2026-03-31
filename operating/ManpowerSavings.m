function ManpowerSavings()
    % =====================================================================
    % 题目12：人力计划问题 - 费用节省分析
    % Baseline: 问题1的解 (最小化解雇人数)
    % Target:   问题2的解 (最小化总费用)
    % =====================================================================
    % clc; clear; close all;

    %% 1. 参数定义
    T = 3; % 3年
    I = 3; % 3个等级
    
    % 初始与需求
    W0 = [2000; 1500; 1000]; 
    D = [1000, 500, 0;    
         1400, 2000, 2500; 
         1000, 1500, 2000];
         
    % 流失率
    alpha = [0.10; 0.05; 0.05]; % 老员工
    beta  = [0.25; 0.20; 0.10]; % 新员工
    
    % 限制
    R_max = [500; 800; 500];
    
    % 成本参数 (用于计算费用)
    C_Tr12 = 400; C_Tr23 = 500;
    C_Fire = [200; 500; 500];
    C_Over = [1500; 2000; 3000];
    C_Part = [500; 400; 400];
    
    %% 2. 变量构建
    % 每年20个变量: x(3), h(3), l(3), u(1), v(1), d(3), o(3), p(3)
    total_vars = 60;
    
    % 索引函数
    idx_l = @(i,t) (t-1)*20 + 6 + i;  % 解雇
    idx_u = @(t)   (t-1)*20 + 10;     % 培训1-2
    idx_v = @(t)   (t-1)*20 + 11;     % 培训2-3
    idx_o = @(i,t) (t-1)*20 + 14 + i; % 超员
    idx_p = @(i,t) (t-1)*20 + 17 + i; % 半日工
    % 其他辅助索引用于约束构建
    idx_x = @(i,t) (t-1)*20 + i;
    idx_h = @(i,t) (t-1)*20 + 3 + i;
    idx_d = @(k,t) (t-1)*20 + 11 + k; 

    %% 3. 约束矩阵构建 (A, b, Aeq, beq)
    % (此处复用之前的约束逻辑，保持一致)
    Aeq = []; beq = []; A = []; b = [];
    lb = zeros(total_vars, 1); ub = inf(total_vars, 1);
    
    % 设置变量上界
    for t = 1:T
        for i = 1:I
            ub(idx_h(i,t)) = R_max(i);
            ub(idx_p(i,t)) = 50;
        end
        ub(idx_u(t)) = 200;
    end

    % 循环构建每年的线性约束
    for t = 1:T
        % 1. 需求满足: x - o - 0.5p = D
        for i = 1:I
            row = zeros(1, total_vars);
            row(idx_x(i,t)) = 1; row(idx_o(i,t)) = -1; row(idx_p(i,t)) = -0.5;
            Aeq = [Aeq; row]; beq = [beq; D(i,t)];
        end
        
        % 2. 流量平衡 (S_{t-1} + h - l + in - out = x_t)
        % 不熟练 L1
        row = zeros(1, total_vars);
        row(idx_x(1,t))=1; row(idx_h(1,t))=-1; row(idx_l(1,t))=1; 
        row(idx_u(t))=1; row(idx_d(1,t))=-0.5; row(idx_d(2,t))=-0.5;
        if t==1, val=W0(1)*(1-alpha(1)); else
            row(idx_x(1,t-1))=-(1-alpha(1)); row(idx_h(1,t-1))=-(alpha(1)-beta(1)); val=0;
        end
        Aeq=[Aeq; row]; beq=[beq; val];

        % 半熟练 L2
        row = zeros(1, total_vars);
        row(idx_x(2,t))=1; row(idx_h(2,t))=-1; row(idx_l(2,t))=1;
        row(idx_u(t))=-1; row(idx_v(t))=1; row(idx_d(1,t))=1; row(idx_d(3,t))=-0.5;
        if t==1, val=W0(2)*(1-alpha(2)); else
            row(idx_x(2,t-1))=-(1-alpha(2)); row(idx_h(2,t-1))=-(alpha(2)-beta(2)); val=0;
        end
        Aeq=[Aeq; row]; beq=[beq; val];

        % 熟练 L3
        row = zeros(1, total_vars);
        row(idx_x(3,t))=1; row(idx_h(3,t))=-1; row(idx_l(3,t))=1;
        row(idx_v(t))=-1; row(idx_d(2,t))=1; row(idx_d(3,t))=1;
        if t==1, val=W0(3)*(1-alpha(3)); else
            row(idx_x(3,t-1))=-(1-alpha(3)); row(idx_h(3,t-1))=-(alpha(3)-beta(3)); val=0;
        end
        Aeq=[Aeq; row]; beq=[beq; val];

        % 3. 培训限制 v <= 0.25 x3
        row=zeros(1, total_vars); row(idx_v(t))=1; row(idx_x(3,t))=-0.25;
        A=[A; row]; b=[b; 0];

        % 4. 超员限制 sum(o) <= 150
        row=zeros(1, total_vars); row(idx_o(1,t))=1; row(idx_o(2,t))=1; row(idx_o(3,t))=1;
        A=[A; row]; b=[b; 150];
    end
    
    intcon = 1:total_vars;
    options = optimoptions('intlinprog', 'Display', 'off');

    %% 4. 求解过程
    
    % --- Step 1: Baseline (最小化解雇) ---
    fprintf('正在计算 Baseline (策略1: 保就业/最小化解雇)...\n');
    f1 = zeros(total_vars, 1);
    for t=1:T, for i=1:I, f1(idx_l(i,t))=1; end; end
    
    [x_base, ~, flag1] = intlinprog(f1, intcon, A, b, Aeq, beq, lb, ub, options);
    if flag1<=0, error('Baseline求解失败'); end
    
    % 计算 Baseline 的实际开销 (Cost)
    [cost_base_total, cost_base_matrix] = calculate_cost_details(x_base, T, idx_l, idx_o, idx_p, idx_u, idx_v, C_Fire, C_Over, C_Part, C_Tr12, C_Tr23);

    % --- Step 2: Target (最小化费用) ---
    fprintf('正在计算 Target (策略2: 最小化费用)...\n');
    f2 = zeros(total_vars, 1);
    for t=1:T
        for i=1:I
            f2(idx_l(i,t)) = C_Fire(i);
            f2(idx_o(i,t)) = C_Over(i);
            f2(idx_p(i,t)) = C_Part(i);
        end
        f2(idx_u(t)) = C_Tr12; f2(idx_v(t)) = C_Tr23;
    end
    
    [x_opt, cost_opt_total, flag2] = intlinprog(f2, intcon, A, b, Aeq, beq, lb, ub, options);
    if flag2<=0, error('Target求解失败'); end
    
    % 计算 Target 的开销明细
    [~, cost_opt_matrix] = calculate_cost_details(x_opt, T, idx_l, idx_o, idx_p, idx_u, idx_v, C_Fire, C_Over, C_Part, C_Tr12, C_Tr23);

    %% 5. 结果输出与对比
    fprintf('\n==========================================================\n');
    fprintf('             节省费用分析 (Savings Analysis)              \n');
    fprintf('==========================================================\n');
    fprintf('Baseline (保就业) 总成本: %10d 元\n', cost_base_total);
    fprintf('Target   (省费用) 总成本: %10d 元\n', cost_opt_total);
    fprintf('----------------------------------------------------------\n');
    fprintf('总节省费用 (Total Savings): %10d 元\n', cost_base_total - cost_opt_total);
    fprintf('==========================================================\n\n');
    
    fprintf('>>> 每年每类岗位的节省明细 (Baseline Cost - Target Cost) <<<\n');
    % 矩阵列定义: 1-3(不熟练/半/熟 的解雇+超员+半日工费用), 4(培训费)
    
    savings_matrix = cost_base_matrix - cost_opt_matrix;
    
    fprintf('%-6s | %-12s %-12s %-12s | %-12s | %-12s\n', 'Year', 'Unskilled', 'Semi-skil', 'Skilled', 'Training', 'Yearly Saving');
    fprintf('-------|----------------------------------------------|--------------|--------------\n');
    
    for t = 1:T
        % 岗位费用 (解雇+超员+半日工)
        s_u = savings_matrix(t, 1);
        s_s = savings_matrix(t, 2);
        s_k = savings_matrix(t, 3);
        % 培训费用 (通常归为年度公共开支或分摊，这里单独列出)
        s_tr = savings_matrix(t, 4);
        
        row_sum = s_u + s_s + s_k + s_tr;
        fprintf('  Y%d   | %10d   %10d   %10d   | %10d   | %10d\n', t, s_u, s_s, s_k, s_tr, row_sum);
    end
    fprintf('-----------------------------------------------------------------------------\n');
    fprintf('注: 正数表示节省(Savings)，负数表示在该项上花费更多(Extra Cost)。\n');
    fprintf('    Unskilled/Semi/Skilled 列包含该岗位的解雇费、超员费和半日工费。\n');
end

%% 辅助函数：计算详细费用矩阵
function [total_cost, cost_matrix] = calculate_cost_details(x, T, idx_l, idx_o, idx_p, idx_u, idx_v, C_Fire, C_Over, C_Part, C_Tr12, C_Tr23)
    % cost_matrix: T行4列
    % Col 1: Unskilled (Fire + Over + Part)
    % Col 2: Semi-skilled (Fire + Over + Part)
    % Col 3: Skilled (Fire + Over + Part)
    % Col 4: Training Total
    
    cost_matrix = zeros(T, 4);
    total_cost = 0;
    
    for t = 1:T
        % 计算各岗位的直接运营/调整费用
        for i = 1:3
            c_fire = x(idx_l(i,t)) * C_Fire(i);
            c_over = x(idx_o(i,t)) * C_Over(i);
            c_part = x(idx_p(i,t)) * C_Part(i);
            cost_matrix(t, i) = c_fire + c_over + c_part;
        end
        
        % 计算培训费
        c_train = x(idx_u(t)) * C_Tr12 + x(idx_v(t)) * C_Tr23;
        cost_matrix(t, 4) = c_train;
        
        total_cost = total_cost + sum(cost_matrix(t, :));
    end
end