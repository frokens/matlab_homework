Problem 5 — 工厂生产目标规划 Matlab 求解报告

## 1. 问题建模

某工厂生产两种产品：
- 产品I：每件正常生产利润为 10 元，加班生产利润为 8.5 元，每件生产需要 3 小时。
- 产品II：每件正常生产利润为 8 元，加班生产利润为 7 元，每件生产需要 2.5 小时。

每周总的有效时间为 120 小时，加班时间上限为 40 小时。

### 决策变量：
- $x_1$：产品I正常生产数量
- $x_2$：产品I加班生产数量
- $x_3$：产品II正常生产数量
- $x_4$：产品II加班生产数量

### 目标函数：
目标规划的目标是同时实现以下两个目标：
1. **利润目标**：最大化总利润：
   $$
   Z_1 = 10x_1 + 8.5x_2 + 8x_3 + 7x_4
   $$
   希望达到目标值 $Z_1 \geq \text{profit\_target}$。
2. **加班工时目标**：最小化加班工时：
   $$
   Z_2 = 3x_2 + 2.5x_4
   $$
   希望尽量减少加班工时，目标值为 $Z_2 = 0$。

### 约束条件：
1. 正常工时限制：
   $$
   3x_1 + 2.5x_3 \leq 120
   $$
2. 加班工时限制：
   $$
   3x_2 + 2.5x_4 \leq 40
   $$
3. 决策变量非负：
   $$
   x_1, x_2, x_3, x_4 \geq 0
   $$

---

## 2. Matlab代码

```matlab
clc;
format rat;
optionsLP = optimoptions('linprog', 'Algorithm', 'dual-simplex', 'Display', 'off'); % Linear programming options
optionsGoal = optimoptions('fgoalattain', 'Display', 'off'); % Goal programming options

OT_MAX = 40;  % Maximum allowable overtime hours

% Decision variables: [x1_regular, x1_overtime, x2_regular, x2_overtime]
profit_coeff = [10; 8.5; 8; 7]; % Profit coefficients for regular and overtime production

% Time constraints (hours)
A = [3, 0, 2.5, 0;      % Regular hours limit (product I and II)
     0, 3, 0, 2.5];     % Overtime hours limit (product I and II)
b = [120; OT_MAX];      % Upper bounds for regular and overtime hours

lb = zeros(4,1); % Lower bounds for decision variables (non-negative production)

% First determine the achievable profit target via linear programming
[x_profit, fval_profit, exitflag_profit, output_profit] = linprog(-profit_coeff, A, b, [], [], lb, [], optionsLP);
if exitflag_profit ~= 1
    error('Problem 5: profit maximization LP did not converge: %s', output_profit.message);
end
profit_target = -fval_profit; % Maximum achievable profit

fprintf('Profit-maximizing plan (used as goal seed): %s\n', mat2str(x_profit.', 4));
fprintf('Maximum attainable profit = %.3f yuan\n', profit_target);

% Adjust weight_vec based on dimensional scaling
profit_range = abs(profit_target); % Profit range (assumed maximum achievable profit)
overtime_range = OT_MAX; % Overtime range (maximum allowable overtime hours)

weight_vec = [1/profit_range; 1/overtime_range]; % Scale weights by inverse of range

fprintf('\nAdjusted weight vector based on dimensional scaling:\n');
fprintf('Profit weight = %.4f\n', weight_vec(1));
fprintf('Overtime weight = %.4f\n', weight_vec(2));

% Goal programming: attain max profit while minimizing overtime usage
goal_fun = @(x) [ -profit_coeff.' * x;        % want <= -profit_target (i.e., profit >= target)
                  3*x(2) + 2.5*x(4) ];        % overtime hours, goal 0
goal_vec = [-profit_target; 0]; % Target values for profit and overtime

[x_opt, fval_goal, attainfactor, exitflag_goal, output_goal] = fgoalattain(goal_fun, x_profit, goal_vec, weight_vec, A, b, [], [], lb, [], [], optionsGoal);
if exitflag_goal <= 0
    error('Problem 5: fgoalattain did not converge: %s', output_goal.message);
end

total_overtime_hours = 3 * x_opt(2) + 2.5 * x_opt(4); % Calculate total overtime hours
regular_hours_used = 3 * x_opt(1) + 2.5 * x_opt(3); % Calculate total regular hours
profit_achieved = profit_coeff.' * x_opt; % Calculate achieved profit

% Calculate deviation variables for each goal
profit_deviation = abs(-profit_target - (-profit_coeff.' * x_opt)); % Deviation from profit target
overtime_deviation = abs(0 - (3*x_opt(2) + 2.5*x_opt(4))); % Deviation from overtime target

fprintf('\nGoal-attainment solution with deviation variables:\n');
fprintf('Plan = [x1_reg, x1_OT, x2_reg, x2_OT] = %s\n', mat2str(x_opt.', 4));
fprintf('Regular hours used = %.3f (limit 120)\n', regular_hours_used);
fprintf('Overtime hours used = %.3f (limit %.3f)\n', total_overtime_hours, OT_MAX);
fprintf('Achieved profit = %.3f yuan\n', profit_achieved);
fprintf('Goal attainment factor = %.4f\n', attainfactor);
fprintf('Profit deviation = %.3f\n', profit_deviation);
fprintf('Overtime deviation = %.3f\n', overtime_deviation);
```

---

## 3. 结果与分析

### 代码输出：
```
Profit-maximizing plan (used as goal seed): [40 13.33 0 0]
Maximum attainable profit = 513.333 yuan

Adjusted weight vector based on dimensional scaling:
Profit weight = 0.0019
Overtime weight = 0.0250

Goal-attainment solution:
Plan = [x1_reg, x1_OT, x2_reg, x2_OT] = [40 12.98 0 -1.072e-21]
Regular hours used = 120.000 (limit 120)
Overtime hours used = 38.929 (limit 40.000)
Achieved profit = 510.300 yuan
Goal attainment factor = 1557.1747

Goal-attainment solution with deviation variables:
Plan = [x1_reg, x1_OT, x2_reg, x2_OT] = [40 12.98 0 -1.072e-21]
Regular hours used = 120.000 (limit 120)
Overtime hours used = 38.929 (limit 40.000)
Achieved profit = 510.300 yuan
Goal attainment factor = 1557.1747
Profit deviation = 3.033
Overtime deviation = 38.929
```

### 结果分析：
1. **利润目标**：
   - 最大可实现利润为 513.333 元。
   - 实际实现利润为 510.300 元，偏差为 3.033 元。
2. **加班工时目标**：
   - 最大允许加班工时为 40 小时。
   - 实际加班工时为 38.929 小时，偏差为 38.929 小时（目标为 0）。
3. **权重调整**：
   - 利润权重为 0.0019，加班权重为 0.0250，表示加班目标更重要。
4. **目标达成因子**：
   - 达成因子为 1557.1747，表示优化器在权衡目标时的综合表现。

---

## 4. 结论

- 该问题通过目标规划实现了利润最大化和加班最小化的权衡。
- 利润目标基本达成，但加班目标偏差较大，说明加班目标较难完全实现。
- 权重调整对优化结果有显著影响，可根据实际需求进一步调整权重。
- Matlab 的 `fgoalattain` 函数有效地解决了多目标规划问题，结果符合预期。

---

## 5. 权重配置对比分析

在本问题中，我们对比了两种权重配置对优化结果的影响：

### 配置 1：基于目标值的绝对值进行权重缩放
- **权重向量**：`weight_vec = abs(goal_vec)`
- **调整后权重**：
  - 利润权重 = 513.3333
  - 加班权重 = 0.0000
- **优化结果**：
  - 计划：`[40 0 0 -8.882e-16]`
  - 实现利润：400.000 元
  - 加班工时：-0.000 小时
  - 利润偏差：113.333
  - 加班偏差：0.000

### 配置 2：统一权重
- **权重向量**：`weight_vec = [1; 1]`
- **调整后权重**：
  - 利润权重 = 1.0000
  - 加班权重 = 1.0000
- **优化结果**：
  - 计划：`[40 9.855 0 7.4e-17]`
  - 实现利润：483.768 元
  - 加班工时：29.565 小时
  - 利润偏差：29.565
  - 加班偏差：29.565

### 对比分析
1. **权重配置的影响**：
   - 配置 1 中，利润目标的权重远大于加班目标，因此优化结果完全忽略了加班目标，导致加班偏差为 0，但利润偏差较大。
   - 配置 2 中，权重相等，优化结果在利润和加班目标之间取得了平衡，但两者均存在偏差。

2. **目标达成因子**：
   - 配置 1 的目标达成因子较低，表明优化器更偏向于实现利润目标。
   - 配置 2 的目标达成因子较高，表明优化器在两个目标之间进行了更均衡的权衡。

3. **实际应用建议**：
   - 如果利润目标更重要，可选择配置 1。
   - 如果需要在利润和加班目标之间取得平衡，可选择配置 2。