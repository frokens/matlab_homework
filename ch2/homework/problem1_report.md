# Problem 1 — Linear Programming Report

## 1. 问题描述与建立模型

求解以下线性规划问题：

$$
\begin{aligned}
\max\; z &= 3x_1 - x_2 - x_3 \\
\text{s.t.}\quad & x_1 - 2x_2 + x_3 \le 11, \\
& -4x_1 + x_2 + 2x_3 \ge 3, \\
& -2x_1 + x_3 = 1, \\
& x_1, x_2, x_3 \ge 0.
\end{aligned}
$$

将第二个约束乘以 $-1$ 转换为标准形式（左侧为 $\le$）：

$$4x_1 - x_2 - 2x_3 \le -3.$$ 

目标函数为最大化，但 MATLAB 的 `linprog` 进行最小化，因此将目标取负号。

---

## 2. 结论（数值解）

运行结果：

- 最优解： $x = (x_1, x_2, x_3) = (4,\;1,\;9)$
- 最优目标值： $z^* = 3x_1 - x_2 - x_3 = 2$

请在此处贴入代码编译或运行的截图：

![Problem1_output_placeholder](results/problem1_output.png)

---

## 3. MATLAB 程序代码

下面的代码保存在 `problem1_lp.m`：

```matlab
clc;
format rat;
options = optimoptions('linprog', 'Algorithm', 'dual-simplex', 'Display', 'off');

% 目标函数（转换为最小化）
f = [-3; 1; 1];

% 不等式约束 A*x <= b
A = [ 1, -2,  1;
      4, -1, -2];
b = [11; -3];

% 等式约束 Aeq*x = beq
Aeq = [-2, 0, 1];
beq = 1;

% 下界 x >= 0
lb = zeros(3,1);

% 求解
[x_opt, fval, exitflag, output] = linprog(f, A, b, Aeq, beq, lb, [], options);

% 检查是否收敛
if exitflag ~= 1
    error('Problem 1: linprog did not converge: %s', output.message);
end

% 恢复最大化的目标值
z_opt = -fval;

% 输出
fprintf('Problem 1 solution:\n');
fprintf('x1 = %g, x2 = %g, x3 = %g\n', x_opt);
fprintf('Optimal objective value z = 3x1 - x2 - x3 = %g\n', z_opt);
```

---

## 4. 代码逻辑说明（要点）

- 将最大化问题转换为 `linprog` 的最小化形式。
- 统一不等式约束为 $A x \le b$ 的形式。
- 保证变量下界 `x >= 0`。
- 使用 `optimoptions` 指定 `dual-simplex` 算法提高数值稳定性。

---

## 5. 附注与建议

- 若需要对求解结果进行敏感性分析，可修改系数并批量求解来评估最优解的稳定性。
- 若要求整数解或更复杂的非线性成功概率模型（如事件并列非线性叠加），需改用整数规划或非线性规划工具箱。


---

*生成：自动化脚本 `homework1.m` 已包含多个题目的求解器，单题代码保存在 `problem1_lp.m`。*
