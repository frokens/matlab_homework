clear; clc;

%% === 数据定义 ===
% 成本矩阵 C (3x4)
C = [5 2 6 7;
     3 5 4 6;
     4 5 2 3];

% 生产量 (供给)
Supply = [300; 200; 400];

% 需求量 (需求)
Demand = [200; 100; 450; 250];

num_factories = 3;
num_users = 4;
num_x_vars = num_factories * num_users; % x_ij 变量总数 (12)

% 将成本矩阵C展平为 linprog 所需的 f 向量
f_cost = reshape(C', num_x_vars, 1);

options = optimoptions('linprog', 'Algorithm', 'dual-simplex', 'Display', 'off');

%% === (1) 求解：总运费最小的运输方案 ===

fprintf('========= (1) 总运费最小运输方案 =========\n');

% 不等式约束 A*x <= b (供给和需求)
A_supply = kron(eye(num_factories), ones(1, num_users));
b_supply = Supply;

A_demand = kron(ones(1, num_factories), eye(num_users));
b_demand = Demand;

A_part1 = [A_supply; A_demand];
b_part1 = [b_supply; b_demand];

% ---【修正点】---
% 新增：等式约束 Aeq*x = beq
% 约束条件：总运输量必须等于总供给量 (900)
Aeq_part1 = ones(1, num_x_vars);
beq_part1 = sum(Supply);
% ---【修正结束】---

% 边界 (x_ij >= 0)
lb_part1 = zeros(num_x_vars, 1);

% 求解 (使用修正后的 Aeq_part1 和 beq_part1)
[x_sol_part1, Z_min] = linprog(f_cost, A_part1, b_part1, Aeq_part1, beq_part1, lb_part1, [], options);

% 格式化输出
X_plan_part1 = reshape(x_sol_part1, num_users, num_factories)';

disp('最优运输方案 (X_ij):');
disp(X_plan_part1);
fprintf('最小总运费 (Z_min): %.2f\n', Z_min);

% 检查：总运输量
fprintf('总运输量: %.2f (总供给: %d)\n', sum(x_sol_part1), sum(Supply));
fprintf('\n');

%% === (2) 求解：目标规划模型 ===
% 此部分代码无需修改，它将自动获取上面计算出的正确 Z_min

fprintf('========= (2) 目标规划模型求解 =========\n');

% --- 变量定义 ---
% 总变量 = x_ij (12) + 偏差变量 d_k (20)
num_d_vars = 20; % 10对 d- 和 d+
num_total_vars = num_x_vars + num_d_vars;

% --- 构建基础约束矩阵 ---

% 1. 硬约束 A*x <= b (供给和需求)
A_hard = [A_part1, zeros(size(A_part1, 1), num_d_vars)];
b_hard = b_part1;

% 2. 目标约束 Aeq*x = beq
Aeq_goals = zeros(10, num_total_vars);
beq_goals = zeros(10, 1);

% x 变量的索引
x_idx = @(i, j) (i-1)*num_users + j;
% S_j (用户j的总接收量) 的索引
S_idx = @(j) [x_idx(1,j), x_idx(2,j), x_idx(3,j)];
% d 变量的索引
d_idx = @(pair, type) num_x_vars + (pair-1)*2 + (strcmp(type, '+') + 1);

% P1: S4 + d1- - d1+ = 250
Aeq_goals(1, S_idx(4)) = 1;
Aeq_goals(1, d_idx(1, '-')) = 1;
Aeq_goals(1, d_idx(1, '+')) = -1;
beq_goals(1) = Demand(4); % 250

% P2: x31 + d2- - d2+ = 100
Aeq_goals(2, x_idx(3, 1)) = 1;
Aeq_goals(2, d_idx(2, '-')) = 1;
Aeq_goals(2, d_idx(2, '+')) = -1;
beq_goals(2) = 100;

% P3-1: S1 + d31- - d31+ = 160
Aeq_goals(3, S_idx(1)) = 1;
Aeq_goals(3, d_idx(3, '-')) = 1;
Aeq_goals(3, d_idx(3, '+')) = -1;
beq_goals(3) = 0.8 * Demand(1); % 160

% P3-2: S2 + d32- - d32+ = 80
Aeq_goals(4, S_idx(2)) = 1;
Aeq_goals(4, d_idx(4, '-')) = 1;
Aeq_goals(4, d_idx(4, '+')) = -1;
beq_goals(4) = 0.8 * Demand(2); % 80

% P3-3: S3 + d33- - d33+ = 360
Aeq_goals(5, S_idx(3)) = 1;
Aeq_goals(5, d_idx(5, '-')) = 1;
Aeq_goals(5, d_idx(5, '+')) = -1;
beq_goals(5) = 0.8 * Demand(3); % 360

% P3-4: S4 + d34- - d34+ = 200
Aeq_goals(6, S_idx(4)) = 1;
Aeq_goals(6, d_idx(6, '-')) = 1;
Aeq_goals(6, d_idx(6, '+')) = -1;
beq_goals(6) = 0.8 * Demand(4); % 200

% P4: sum(x_ij) + d4- - d4+ = 900
Aeq_goals(7, 1:num_x_vars) = 1;
Aeq_goals(7, d_idx(7, '-')) = 1;
Aeq_goals(7, d_idx(7, '+')) = -1;
beq_goals(7) = sum(Supply); % 900

% P5: Cost + d5- - d5+ = 1.1 * Z_min
% 此处 Z_min 将自动使用 (1) 中修正后的正确值
Aeq_goals(8, 1:num_x_vars) = f_cost';
Aeq_goals(8, d_idx(8, '-')) = 1;
Aeq_goals(8, d_idx(8, '+')) = -1;
beq_goals(8) = 1.1 * Z_min; 

% P6: x24 + d6- - d6+ = 0
Aeq_goals(9, x_idx(2, 4)) = 1;
Aeq_goals(9, d_idx(9, '-')) = 1;
Aeq_goals(9, d_idx(9, '+')) = -1;
beq_goals(9) = 0;

% P7: 4.5*S1 - 2*S3 + d7- - d7+ = 0
Aeq_goals(10, S_idx(1)) = 4.5;
Aeq_goals(10, S_idx(3)) = -2.0;
Aeq_goals(10, d_idx(10, '-')) = 1;
Aeq_goals(10, d_idx(10, '+')) = -1;
beq_goals(10) = 0;

% 边界 (所有变量 >= 0)
lb = zeros(num_total_vars, 1);

% --- 构建目标函数 f 向量 ---
f_objectives = cell(8, 1);

% P1: Min d1-
f_objectives{1} = zeros(num_total_vars, 1);
f_objectives{1}(d_idx(1, '-')) = 1;
% P2: Min d2-
f_objectives{2} = zeros(num_total_vars, 1);
f_objectives{2}(d_idx(2, '-')) = 1;
% P3: Min d31- + d32- + d33- + d34-
f_objectives{3} = zeros(num_total_vars, 1);
f_objectives{3}([d_idx(3, '-'), d_idx(4, '-'), d_idx(5, '-'), d_idx(6, '-')]) = 1;
% P4: Min d4-
f_objectives{4} = zeros(num_total_vars, 1);
f_objectives{4}(d_idx(7, '-')) = 1;
% P5: Min d5+
f_objectives{5} = zeros(num_total_vars, 1);
f_objectives{5}(d_idx(8, '+')) = 1;
% P6: Min d6+
f_objectives{6} = zeros(num_total_vars, 1);
f_objectives{6}(d_idx(9, '+')) = 1;
% P7: Min d7- + d7+
f_objectives{7} = zeros(num_total_vars, 1);
f_objectives{7}([d_idx(10, '-'), d_idx(10, '+')]) = 1;
% P8: Min Cost
f_objectives{8} = zeros(num_total_vars, 1);
f_objectives{8}(1:num_x_vars) = f_cost;

% --- 序贯求解 ---
Aeq_dynamic = Aeq_goals;
beq_dynamic = beq_goals;
optimal_values = zeros(8, 1);
X_solution_final = [];

fprintf('开始序贯求解 (P1 -> P8)...\n');
for k = 1:8
    f_current = f_objectives{k};
    [X_sol, fval, exitflag] = linprog(f_current, A_hard, b_hard, Aeq_dynamic, beq_dynamic, lb, [], options);
    
    if exitflag ~= 1
        fprintf('警告: 目标 P%d 求解失败 (exitflag = %d)!\n', k, exitflag);
        break;
    end
    
    optimal_values(k) = fval;
    X_solution_final = X_sol; 
    
    if k < 8
        Aeq_dynamic = [Aeq_dynamic; f_current'];
        beq_dynamic = [beq_dynamic; fval];
    end
    
    fprintf('P%d 求解完毕. 目标值 (偏差): %.4f\n', k, fval);
end

fprintf('\n========= (2) 最终运输方案与目标达成情况 =========\n');

% 最终运输方案
X_plan_final = reshape(X_solution_final(1:num_x_vars), num_users, num_factories)';

disp('最终运输方案 (X_ij):');
disp(X_plan_final);

% 最终成本
Final_Cost = f_cost' * X_solution_final(1:num_x_vars); % 重新计算最终成本以确保精度
fprintf('最终总运费: %.2f\n', Final_Cost);

% 目标达成情况分析
fprintf('\n--- 目标达成情况 ---\n');

% P1: 用户4满足
S4_final = sum(X_plan_final(:, 4));
fprintf('P1 (用户4满足): 需求 %d, 实际满足 %.2f. (偏差 d1- = %.2f)\n', ...
    Demand(4), S4_final, X_solution_final(d_idx(1, '-')));

% P2: F3 -> U1
X31_final = X_plan_final(3, 1);
fprintf('P2 (F3->U1>=100): 目标 100, 实际 %.2f. (偏差 d2- = %.2f)\n', ...
    X31_final, X_solution_final(d_idx(2, '-')));

% P3: 80%满足率
S1_final = sum(X_plan_final(:, 1));
S2_final = sum(X_plan_final(:, 2));
S3_final = sum(X_plan_final(:, 3));
fprintf('P3 (80%%满足率): 总偏差 = %.2f\n', optimal_values(3));
fprintf('  - U1: 目标 %.0f, 实际 %.2f (%.1f%%)\n', beq_goals(3), S1_final, 100*S1_final/Demand(1));
fprintf('  - U2: 目标 %.0f, 实际 %.2f (%.1f%%)\n', beq_goals(4), S2_final, 100*S2_final/Demand(2));
fprintf('  - U3: <b>目</b>标 %.0f, 实际 %.2f (%.1f%%)\n', beq_goals(5), S3_final, 100*S3_final/Demand(3));
fprintf('  - U4: <b>目</b>标 %.0f, 实际 %.2f (%.1f%%)\n', beq_goals(6), S4_final, 100*S4_final/Demand(4));

% P4: 产能
Total_Shipment = sum(X_solution_final(1:num_x_vars));
fprintf('P4 (利用产能): 目标 %d, 实际 %.2f. (偏差 d4- = %.2f)\n', ...
    sum(Supply), Total_Shipment, X_solution_final(d_idx(7, '-')));

% P5: 运费预算 (Z_min 将是正确的值)
fprintf('P5 (运费预算): 目标 <= %.2f, 实际 %.2f. (偏差 d5+ = %.2f)\n', ...
    beq_goals(8), Final_Cost, X_solution_final(d_idx(8, '+')));

% P6: 避免 F2 -> U4
X24_final = X_plan_final(2, 4);
fprintf('P6 (避免F2->U4): 目标 0, 实际 %.2f. (偏差 d6+ = %.2f)\n', ...
    X24_final, X_solution_final(d_idx(9, '+')));

% P7: 平衡 U1, U3
R1_final = S1_final / Demand(1);
R3_final = S3_final / Demand(3);
fprintf('P7 (平衡U1,U3): U1满足率 %.2f%%, U3满足率 %.2f%%. (偏差 d7-+d7+ = %.2f)\n', ...
    100*R1_final, 100*R3_final, optimal_values(7));

% P8: 最终运费
fprintf('P8 (最小运费): 最终运费 %.2f (P8目标值: %.4f)\n', Final_Cost, optimal_values(8));