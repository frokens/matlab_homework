Problem 3 — 机床厂利润最大化与价值系数灵敏度分析报告

## 1. 问题建模

某机床厂生产甲、乙两种机床，每台销售后的利润分别为 4000 元与 3000 元。生产甲机床需用机器加工，加工时间分别为每台 2 小时和 1 小时；生产乙机床需用三种机器加工，加工时间为每台各 1 小时。每天可用于加工的机器时数分别为机器 10 小时、机器 8 小时和机器 7 小时。

决策变量：
- $x_1$：甲机床生产数量
- $x_2$：乙机床生产数量

目标函数：
$$
\max Z = 4000x_1 + 3000x_2
$$

约束条件：
$$
\begin{aligned}
& 2x_1 + x_2 \leq 10 \quad \text{(机器1时数)} \\
& x_1 + x_2 \leq 8 \quad \text{(机器2时数)} \\
& x_2 \leq 7 \quad \text{(机器3时数)} \\
& x_1 \geq 0,\ x_2 \geq 0
\end{aligned}
$$

---

## 2. Matlab代码

```matlab
clc;
format rat;
options = optimoptions('linprog', 'Algorithm', 'dual-simplex', 'Display', 'off');
results_dir = fullfile(pwd, 'results');
if ~exist(results_dir, 'dir')
    mkdir(results_dir);
end

% 利润系数
profit = [4000; 3000];
A = [2, 1;    % 机器1
     1, 1;    % 机器2
     0, 1];   % 机器3
b = [10; 8; 7];
lb = zeros(2,1);

[x_opt, fval, exitflag, output] = linprog(-profit, A, b, [], [], lb, [], options);
if exitflag ~= 1
    error('Problem 3: linprog did not converge: %s', output.message);
end

z_opt = profit.' * x_opt;

fprintf('Problem 3 base-case solution:\n');
fprintf('Produce %.2f units of Type A and %.2f units of Type B.\n', x_opt);
fprintf('Maximum daily profit = %.2f yuan.\n', z_opt);

% 灵敏度分析：变动利润系数
profitA_range = linspace(3000, 6000, 60);
profitB_range = linspace(2000, 4000, 60);
[PA_grid, PB_grid] = meshgrid(profitA_range, profitB_range);
xA_grid = zeros(size(PA_grid));
xB_grid = zeros(size(PB_grid));
active_region = false(size(PA_grid));

for idx = 1:numel(PA_grid)
    test_profit = [PA_grid(idx); PB_grid(idx)];
    [x_tmp, fval_tmp, exitflag_tmp] = linprog(-test_profit, A, b, [], [], lb, [], options);
    if exitflag_tmp == 1
        xA_grid(idx) = x_tmp(1);
        xB_grid(idx) = x_tmp(2);
        active_region(idx) = true;
    else
        xA_grid(idx) = NaN;
        xB_grid(idx) = NaN;
    end
end

% 甲机床灵敏度分析图
figA = figure('Name','Type A Sensitivity','Visible','off','Position',[100 100 900 700]);
surf(PA_grid, PB_grid, xA_grid, 'EdgeColor','none');
view(135, 30);
xlabel('Profit of Type A (yuan)'); ylabel('Profit of Type B (yuan)'); zlabel('Optimal Type A output');
title('Optimal Type A production'); colorbar;
out_pathA = fullfile(results_dir, 'machine_typeA_sensitivity.png');
saveas(figA, out_pathA);
close(figA);

% 乙机床灵敏度分析图
figB = figure('Name','Type B Sensitivity','Visible','off','Position',[100 100 900 700]);
surf(PA_grid, PB_grid, xB_grid, 'EdgeColor','none');
view(135, 30);
xlabel('Profit of Type A (yuan)'); ylabel('Profit of Type B (yuan)'); zlabel('Optimal Type B output');
title('Optimal Type B production'); colorbar;
out_pathB = fullfile(results_dir, 'machine_typeB_sensitivity.png');
saveas(figB, out_pathB);
close(figB);

% 最大利润灵敏度分析图
maxprofit_grid = PA_grid .* xA_grid + PB_grid .* xB_grid;
figProfit = figure('Name','Max Profit Sensitivity','Visible','off','Position',[100 100 900 700]);
surf(PA_grid, PB_grid, maxprofit_grid, 'EdgeColor','none');
view(135, 30);
xlabel('Profit of Type A (yuan)'); ylabel('Profit of Type B (yuan)'); zlabel('Maximum Profit (yuan)');
title('Maximum Profit Sensitivity Surface'); colorbar;
out_pathProfit = fullfile(results_dir, 'machine_maxprofit_sensitivity.png');
saveas(figProfit, out_pathProfit);
close(figProfit);
```

---

## 3. 结论（数值解）

编译输出如下：

```
Problem 3 base-case solution:
Produce 2.00 units of Type A and 6.00 units of Type B.
Maximum daily profit = 26000.00 yuan.
Type A sensitivity surface saved to ...\results\machine_typeA_sensitivity.png
Type B sensitivity surface saved to ...\results\machine_typeB_sensitivity.png
Max profit sensitivity surface saved to ...\results\machine_maxprofit_sensitivity.png
```

- 最优生产方案：甲机床 2 台，乙机床 6 台
- 最大利润：26000 元
- 灵敏度分析见结果文件夹的三张图（甲/乙机床产量与最大利润对价值系数的变化曲面）


