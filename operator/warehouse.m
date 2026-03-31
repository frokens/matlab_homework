clc;
clear;
close all;

fprintf('### 第一问：求解当前布局的最小配货费用 ###\n');

%% 第一问：数据定义 (线性规划)

% 变量顺序 (共29个)
% x(1-8):   A厂出 -> P(0.5), Q(0.5), R(1.0), S(0.2), C1(1.0), C3(1.5), C4(2.0), C6(1.0)
% x(9-12):  B厂出 -> Q(0.3), R(0.5), S(0.2), C1(2.0)
% x(13-16): P库出 -> C2(1.5), C3(0.5), C4(1.5), C6(1.0)
% x(17-21): Q库出 -> C1(1.0), C2(0.5), C3(0.5), C4(1.0), C5(0.5)
% x(22-25): R库出 -> C2(1.5), C3(2.0), C5(0.5), C6(1.5)
% x(26-29): S库出 -> C3(0.2), C4(1.5), C5(0.5), C6(1.5)

% 目标函数 (运输成本) - 对应表一
f1 = [
    % A厂出 (8)
    0.5;
    0.5;
    1.0;
    0.2;
    1.0;
    1.5;
    2.0;
    1.0;
    % B厂出 (4)
    0.3;
    0.5;
    0.2;
    2.0;
    % P库出 (4)
    1.5;
    0.5;
    1.5;
    1.0;
    % Q库出 (5)
    1.0;
    0.5;
    0.5;
    1.0;
    0.5;
    % R库出 (4)
    1.5;
    2.0;
    0.5;
    1.5;
    % S库出 (4)
    0.2;
    1.5;
    0.5;
    1.5
];

num_vars1 = length(f1);

%% 第一问：约束条件

% 1. 等式约束 Aeq * x = beq (库房流量守恒)
% P: x_AP - (x_PC2 + x_PC3 + x_PC4 + x_PC6) = 0
% Q: (x_AQ + x_BQ) - (x_QC1 + x_QC2 + x_QC3 + x_QC4 + x_QC5) = 0
% R: (x_AR + x_BR) - (x_RC2 + x_RC3 + x_RC5 + x_RC6) = 0
% S: (x_AS + x_BS) - (x_SC3 + x_SC4 + x_SC5 + x_SC6) = 0
Aeq1 = zeros(4, num_vars1);
beq1 = zeros(4, 1);

% P库 (Node 3)
Aeq1(1, 1) = 1; % x_AP
Aeq1(1, 13:16) = -1; % - (x_PC2, x_PC3, x_PC4, x_PC6)

% Q库 (Node 4)
Aeq1(2, 2) = 1; % x_AQ
Aeq1(2, 9) = 1; % x_BQ
Aeq1(2, 17:21) = -1; % - (x_QC1, x_QC2, x_QC3, x_QC4, x_QC5)

% R库 (Node 5)
Aeq1(3, 3) = 1; % x_AR
Aeq1(3, 10) = 1; % x_BR
Aeq1(3, 22:25) = -1; % - (x_RC2, x_RC3, x_RC5, x_RC6)

% S库 (Node 6)
Aeq1(4, 4) = 1; % x_AS
Aeq1(4, 11) = 1; % x_BS
Aeq1(4, 26:29) = -1; % - (x_SC3, x_SC4, x_SC5, x_SC6)


% 2. 不等式约束 A * x <= b
% 2.1 工厂供应量 (2条)
% 2.2 库房流通量 (4条)
% 2.3 客户需求量 (6条, >= 形式)
A1 = zeros(12, num_vars1);
b1 = zeros(12, 1);

% 2.1 供应量 (<=)
% A厂: ... <= 150
A1(1, 1:8) = 1;
b1(1) = 150;
% B厂: ... <= 200
A1(2, 9:12) = 1;
b1(2) = 200;

% 2.2 库房流通量 (<=) - 对应表二
% P: x_AP <= 70
A1(3, 1) = 1;
b1(3) = 70;
% Q: x_AQ + x_BQ <= 50
A1(4, 2) = 1; A1(4, 9) = 1;
b1(4) = 50;
% R: x_AR + x_BR <= 100
A1(5, 3) = 1; A1(5, 10) = 1;
b1(5) = 100;
% S: x_AS + x_BS <= 40
A1(6, 4) = 1; A1(6, 11) = 1;
b1(6) = 40;

% 2.3 客户需求 (>=) - 对应表三
% C1 >= 50: x_AC1 + x_BC1 + x_QC1 >= 50  =>  -(...) <= -50
A1(7, 5) = -1; % x_AC1
A1(7, 12) = -1; % x_BC1
A1(7, 17) = -1; % x_QC1
b1(7) = -50;
% C2 >= 10: x_PC2 + x_QC2 + x_RC2 >= 10
A1(8, 13) = -1; % x_PC2
A1(8, 18) = -1; % x_QC2
A1(8, 22) = -1; % x_RC2
b1(8) = -10;
% C3 >= 40: x_AC3 + x_PC3 + x_QC3 + x_RC3 + x_SC3 >= 40
A1(9, 6) = -1; % x_AC3
A1(9, 14) = -1; % x_PC3
A1(9, 19) = -1; % x_QC3
A1(9, 23) = -1; % x_RC3
A1(9, 26) = -1; % x_SC3
b1(9) = -40;
% C4 >= 35: x_AC4 + x_PC4 + x_QC4 + x_SC4 >= 35
A1(10, 7) = -1; % x_AC4
A1(10, 15) = -1; % x_PC4
A1(10, 20) = -1; % x_QC4
A1(10, 27) = -1; % x_SC4
b1(10) = -35;
% C5 >= 60: x_QC5 + x_RC5 + x_SC5 >= 60
A1(11, 21) = -1; % x_QC5
A1(11, 24) = -1; % x_RC5
A1(11, 28) = -1; % x_SC5
b1(11) = -60;
% C6 >= 20: x_AC6 + x_PC6 + x_RC6 + x_SC6 >= 20
A1(12, 8) = -1; % x_AC6
A1(12, 16) = -1; % x_PC6
A1(12, 25) = -1; % x_RC6
A1(12, 29) = -1; % x_SC6
b1(12) = -20;

% 3. 变量下界 (lb)
lb1 = zeros(num_vars1, 1);

%% 第一问：求解
options_linprog = optimoptions('linprog', 'Display', 'none', 'Algorithm', 'dual-simplex');
[x_sol1, fval1, exitflag1] = linprog(f1, A1, b1, Aeq1, beq1, lb1, [], options_linprog);

% 显示结果
if exitflag1 == 1
    fprintf('第一问求解成功！最小运输总费用为：%.4f (万元)\n', fval1);
    fprintf('配货方案 (仅显示非零流量, 单位：千吨):\n');
    
    var_names1 = {
        'A -> P', 'A -> Q', 'A -> R', 'A -> S', 'A -> C1', 'A -> C3', 'A -> C4', 'A -> C6', ...
        'B -> Q', 'B -> R', 'B -> S', 'B -> C1', ...
        'P -> C2', 'P -> C3', 'P -> C4', 'P -> C6', ...
        'Q -> C1', 'Q -> C2', 'Q -> C3', 'Q -> C4', 'Q -> C5', ...
        'R -> C2', 'R -> C3', 'R -> C5', 'R -> C6', ...
        'S -> C3', 'S -> C4', 'S -> C5', 'S -> C6'
    };
    
    for i = 1:length(x_sol1)
        if x_sol1(i) > 1e-5 % 使用容差判断非零
            fprintf('  %s: %.2f\n', var_names1{i}, x_sol1(i));
        end
    end
else
    fprintf('第一问求解失败，状态: %d\n', exitflag1);
end


fprintf('### 第二问：求解设施选址与配货（MILP） ###\n');

%% 第二问：数据定义 (混合整数线性规划)

% 连续变量 (运输量)
% x(1-29):  同第一问
% x(30-33): A/B -> T, V  (A->T(0.6), A->V(0.4), B->T(0.4), B->V(0.3)) - 表五
% x(34-38): T -> C (T->C1(1.2), C2(0.6), C3(0.5), C5(0.3), C6(0.8)) - 表五
% x(39-42): V -> C (V->C2(0.4), C4(0.5), C5(0.6), C6(0.9)) - 表五
num_x_vars = 42;

% 整数变量 (决策)
% y(1): y_T (建T)
% y(2): y_V (建V)
% y(3): y_Q_exp (扩Q)
% y(4): y_P_close (关P)
% y(5): y_S_close (关S)
num_y_vars = 5;
num_vars2 = num_x_vars + num_y_vars;
intcon = (num_x_vars + 1) : num_vars2; % 整数变量的索引

% 目标函数 (运输成本 + 固定成本/节省)
f_transport = [
    f1; ... % 表一的成本
    % A/B -> T, V (4) - 表五
    0.6;
    0.4;
    0.4;
    0.3;
    % T -> C (5) - 表五
    1.2;
    0.6;
    0.5;
    0.3;
    0.8;
    % V -> C (4) - 表五
    0.4;
    0.5;
    0.6;
    0.9
];

f_fixed = [
    1.2;  % y_T 费用 (表四)
    0.4;  % y_V 费用 (表四)
    0.3;  % y_Q_exp 费用 (表四)
    -1.0; % y_P_close 节省
    -0.5  % y_S_close 节省
];

f2 = [f_transport; f_fixed];

%% 第二问：约束条件

% 1. 等式约束 Aeq * x = beq (库房流量守恒)
% P, Q, R, S (同上)
% T: (x_AT + x_BT) - (x_TC1 + x_TC2 + x_TC3 + x_TC5 + x_TC6) = 0
% V: (x_AV + x_BV) - (x_VC2 + x_VC4 + x_VC5 + x_VC6) = 0
Aeq2 = zeros(6, num_vars2);
beq2 = zeros(6, 1);

% P, Q, R, S (从 Aeq1 复制)
Aeq2(1:4, 1:num_vars1) = Aeq1;

% T库
Aeq2(5, 30) = 1; % x_AT
Aeq2(5, 32) = 1; % x_BT
Aeq2(5, 34:38) = -1; % - (T -> C...)

% V库
Aeq2(6, 31) = 1; % x_AV
Aeq2(6, 33) = 1; % x_BV
Aeq2(6, 39:42) = -1; % - (V -> C...)

% 2. 不等式约束 A * x <= b
% 2.1 库房数量 (1条)
% 2.2 供应量 (2条)
% 2.3 客户需求 (6条)
% 2.4 库房容量 (6条, "Big-M" 约束)
A2 = zeros(15, num_vars2);
b2 = zeros(15, 1);

% 2.1 库房数量 (<= 4)
% 现有(P,Q,R,S) + 新(T,V) = (1-y_P_close) + 1 + 1 + (1-y_S_close) + y_T + y_V <= 4
% 4 - y_P_close - y_S_close + y_T + y_V <= 4
% y_T + y_V - y_P_close - y_S_close <= 0
A2(1, num_x_vars + 1) = 1; % y_T
A2(1, num_x_vars + 2) = 1; % y_V
A2(1, num_x_vars + 4) = -1; % -y_P_close
A2(1, num_x_vars + 5) = -1; % -y_S_close
b2(1) = 0;

% 2.2 供应量 (<=)
% A厂: A->(P,Q,R,S,C...) + A->T + A->V <= 150
A2(2, 1:8) = 1;
A2(2, 30) = 1; % x_AT
A2(2, 31) = 1; % x_AV
b2(2) = 150;
% B厂: B->(Q,R,S,C1) + B->T + B->V <= 200
A2(3, 9:12) = 1;
A2(3, 32) = 1; % x_BT
A2(3, 33) = 1; % x_BV
b2(3) = 200;

% 2.3 客户需求 (>=, 形式为 -(...) <= -demand) - 对应表三
% C1 >= 50: (x_AC1 + x_BC1 + x_QC1) + x_TC1 >= 50
A2(4, [5, 12, 17]) = -1; % 原有
A2(4, 34) = -1; % x_TC1
b2(4) = -50;
% C2 >= 10: (x_PC2 + x_QC2 + x_RC2) + x_TC2 + x_VC2 >= 10
A2(5, [13, 18, 22]) = -1; % 原有
A2(5, 35) = -1; % x_TC2
A2(5, 39) = -1; % x_VC2
b2(5) = -10;
% C3 >= 40: (x_AC3 + x_PC3 + x_QC3 + x_RC3 + x_SC3) + x_TC3 >= 40
A2(6, [6, 14, 19, 23, 26]) = -1; % 原有
A2(6, 36) = -1; % x_TC3
b2(6) = -40;
% C4 >= 35: (x_AC4 + x_PC4 + x_QC4 + x_SC4) + x_VC4 >= 35
A2(7, [7, 15, 20, 27]) = -1; % 原有
A2(7, 40) = -1; % x_VC4
b2(7) = -35;
% C5 >= 60: (x_QC5 + x_RC5 + x_SC5) + x_TC5 + x_VC5 >= 60
A2(8, [21, 24, 28]) = -1; % 原有
A2(8, 37) = -1; % x_TC5
A2(8, 41) = -1; % x_VC5
b2(8) = -60;
% C6 >= 20: (x_AC6 + x_PC6 + x_RC6 + x_SC6) + x_TC6 + x_VC6 >= 20
A2(9, [8, 16, 25, 29]) = -1; % 原有
A2(9, 38) = -1; % x_TC6
A2(9, 42) = -1; % x_VC6
b2(9) = -20;

% 2.4 库房容量 (Big-M 约束) - 对应表二 和 表四
% P: x_AP <= 70 * (1 - y_P_close)  =>  x_AP + 70*y_P_close <= 70
A2(10, 1) = 1; % x_AP
A2(10, num_x_vars + 4) = 70; % 70*y_P_close
b2(10) = 70;
% Q: x_AQ + x_BQ <= 50 + 20 * y_Q_exp  =>  x_AQ + x_BQ - 20*y_Q_exp <= 50
A2(11, 2) = 1; % x_AQ
A2(11, 9) = 1; % x_BQ
A2(11, num_x_vars + 3) = -20; % -20*y_Q_exp
b2(11) = 50;
% R: x_AR + x_BR <= 100
A2(12, 3) = 1; % x_AR
A2(12, 10) = 1; % x_BR
b2(12) = 100;
% S: x_AS + x_BS <= 40 * (1 - y_S_close)  =>  x_AS + x_BS + 40*y_S_close <= 40
A2(13, 4) = 1; % x_AS
A2(13, 11) = 1; % x_BS
A2(13, num_x_vars + 5) = 40; % 40*y_S_close
b2(13) = 40;
% T: x_AT + x_BT <= 30 * y_T  =>  x_AT + x_BT - 30*y_T <= 0
A2(14, 30) = 1; % x_AT
A2(14, 32) = 1; % x_BT
A2(14, num_x_vars + 1) = -30; % -30*y_T
b2(14) = 0;
% V: x_AV + x_BV <= 25 * y_V  =>  x_AV + x_BV - 25*y_V <= 0
A2(15, 31) = 1; % x_AV
A2(15, 33) = 1; % x_BV
A2(15, num_x_vars + 2) = -25; % -25*y_V
b2(15) = 0;

% 3. 变量上下界 (lb, ub)
lb2 = zeros(num_vars2, 1);
ub2 = [
    inf(num_x_vars, 1); % 连续变量
    ones(num_y_vars, 1)  % 0-1 整数变量
];

%% 第二问：求解
options_intlinprog = optimoptions('intlinprog', 'Display', 'none');
[x_sol2, fval2, exitflag2] = intlinprog(f2, intcon, A2, b2, Aeq2, beq2, lb2, ub2, options_intlinprog);

% 显示结果
if exitflag2 == 1
    fprintf('第二问求解成功！最小总费用 (含固定成本) 为：%.4f (万元)\n', fval2);
    
    % 决策变量
    fprintf('--- 决策方案 ---\n');
    y_sol = x_sol2(intcon);
    decisions = {
        '建 T 库房', '建 V 库房', '扩建 Q 库房', '关闭 P 库房', '关闭 S 库房'
    };
    for i = 1:length(y_sol)
        if y_sol(i) > 0.5 % 判断为1
            fprintf('  [是] %s\n', decisions{i});
        else
            fprintf('  [否] %s\n', decisions{i});
        end
    end
    
    % 配货方案
    fprintf('--- 最优配货方案 (仅显示非零流量, 单位：千吨) ---\n');
    % 变量名称按照 x(1) 至 x(42) 的顺序列出
    var_names2 = {
        'A -> P', 'A -> Q', 'A -> R', 'A -> S', 'A -> C1', 'A -> C3', 'A -> C4', 'A -> C6', ...
        'B -> Q', 'B -> R', 'B -> S', 'B -> C1', ...
        'P -> C2', 'P -> C3', 'P -> C4', 'P -> C6', ...
        'Q -> C1', 'Q -> C2', 'Q -> C3', 'Q -> C4', 'Q -> C5', ...
        'R -> C2', 'R -> C3', 'R -> C5', 'R -> C6', ...
        'S -> C3', 'S -> C4', 'S -> C5', 'S -> C6', ...
        'A -> T', 'A -> V', 'B -> T', 'B -> V', ...
        'T -> C1', 'T -> C2', 'T -> C3', 'T -> C5', 'T -> C6', ...
        'V -> C2', 'V -> C4', 'V -> C5', 'V -> C6'
    };
    
    for i = 1:num_x_vars
        if x_sol2(i) > 1e-5 % 使用容差判断非零
            fprintf('  %s: %.2f\n', var_names2{i}, x_sol2(i));
        end
    end
    
else
    fprintf('第二问求解失败，状态: %d\n', exitflag2);
end