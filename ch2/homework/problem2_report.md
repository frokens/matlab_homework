 Problem 2 — 战略轰炸机群任务线性规划报告

## 1. 问题建模

已知有4个要害部位，分别距离机场 $d_i$ 千米。每架飞机每次只能携带一枚炸弹（重型或轻型），每次任务消耗汽油包括起飞、降落各100升，往返路程消耗按炸弹类型计算：

- 重型弹：载弹时每升汽油可飞行2千米，空载时每升汽油可飞行4千米
- 轻型弹：载弹时每升汽油可飞行3千米，空载时每升汽油可飞行4千米

摧毁概率如下表：

| 目标 | 距离 $d_i$ | 每枚重型弹概率 $p_{Hi}$ | 每枚轻型弹概率 $p_{Li}$ |
|------|------------|------------------------|------------------------|
| 1    | 450        | 0.10                   | 0.08                   |
| 2    | 480        | 0.20                   | 0.16                   |
| 3    | 540        | 0.15                   | 0.12                   |
| 4    | 600        | 0.25                   | 0.20                   |

决策变量：
- $H_i$：对第 $i$ 个目标投放重型弹次数（整数）
- $L_i$：对第 $i$ 个目标投放轻型弹次数（整数）

目标函数：
$$
\max Z = \sum_{i=1}^4 (p_{Hi} H_i + p_{Li} L_i)
$$

约束条件：
$$
\begin{aligned}
& \sum_{i=1}^4 H_i \leq 48 \\
& \sum_{i=1}^4 L_i \leq 32 \\
& \sum_{i=1}^4 (f_{Hi} H_i + f_{Li} L_i) \leq 48000 \\
& H_i, L_i \geq 0,\quad H_i, L_i \in \mathbb{Z}
\end{aligned}
$$

其中 $f_{Hi}$、$f_{Li}$ 分别为对第 $i$ 目标投放重型/轻型弹的油耗（升）：
$$
f_{Hi} = 100 + 100 + \frac{d_i}{2} + \frac{d_i}{4}
$$
$$
f_{Li} = 100 + 100 + \frac{d_i}{3} + \frac{d_i}{4}
$$

---

## 2. Matlab代码

```matlab
clc;
format rat;
options = optimoptions('intlinprog', 'Display', 'off');

distances = [450; 480; 540; 600];
prob_heavy = [0.10; 0.20; 0.15; 0.25];
prob_light = [0.08; 0.16; 0.12; 0.20];

fuel_heavy = 100 + 100 + distances * (1/2) + distances * (1/4);
fuel_light = 100 + 100 + distances * (1/3) + distances * (1/4);

A = [ones(1,4), zeros(1,4);
     zeros(1,4), ones(1,4);
     fuel_heavy.', fuel_light.'];
b = [48; 32; 48000];

lb = zeros(8,1);
intcon = 1:8;
f = -[prob_heavy; prob_light]; % maximize expected successes

[x_opt, fval, exitflag, output] = intlinprog(f, intcon, A, b, [], [], lb, [], options);

if exitflag ~= 1
    error('Problem 2: intlinprog did not converge: %s', output.message);
end

expected_successes = -fval;
fuel_used = fuel_heavy.' * x_opt(1:4) + fuel_light.' * x_opt(5:8);

fprintf('Problem 2 solution (sorties):\n');
fprintf('Heavy sorties [target1-4] = %s\n', mat2str(x_opt(1:4).'));
fprintf('Light sorties [target1-4] = %s\n', mat2str(x_opt(5:8).'));
fprintf('Expected number of critical targets destroyed (linearized) = %g\n', expected_successes);
fprintf('Fuel usage (liters) = %g (limit 48000)\n', fuel_used);
```

---

## 3. 结论（数值解）


- 
编译输出如下：

```
Problem 2 solution (sorties):
Heavy sorties [target1-4] = [0 1 0 46]
Light sorties [target1-4] = [0 1 0 31]
Expected number of critical targets destroyed (linearized) = 18.06
Fuel usage (liters) = 47990 (limit 48000)
```

（可在此处插入编译或运行结果截图）


---
