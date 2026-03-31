# 自定义SQP求解器实现说明

## 一、算法概述

本实现提供了一个简化的**序列二次规划(SQP)**求解器，使用**BFGS拟牛顿法**近似Hessian矩阵。

### 核心特点
- ✓ BFGS拟牛顿法更新Hessian矩阵（避免计算二阶导数）
- ✓ 有限差分法计算梯度和约束Jacobian矩阵
- ✓ L1罚函数作为merit function进行线搜索
- ✓ 使用quadprog求解二次规划子问题
- ✓ 完整的KKT条件检查

## 二、算法流程

```
初始化:
  x⁰ ← 初始点
  B⁰ ← I (单位矩阵)
  λ⁰ ← 0 (拉格朗日乘子)

for k = 0, 1, 2, ... until 收敛:
  
  [步骤1] 计算当前点信息
    f^k = f(x^k)
    ∇f^k = ∇f(x^k)      # 有限差分
    c^k = c(x^k)
    ∇c^k = ∇c(x^k)      # 约束Jacobian
  
  [步骤2] 求解QP子问题
    min  ½d^T B^k d + ∇f^k^T d
    s.t. c_i^k + ∇c_i^k^T d ≤ 0
         lb - x^k ≤ d ≤ ub - x^k
    → 得到 d^k, λ^(k+1)
  
  [步骤3] 线搜索
    选择步长 α_k 使得 merit function 充分下降
    φ(x) = f(x) + ρ·∑max(0, c_i(x))
  
  [步骤4] 更新变量
    x^(k+1) = x^k + α_k d^k
  
  [步骤5] 计算新点信息
    ∇f^(k+1), c^(k+1), ∇c^(k+1)
  
  [步骤6] BFGS更新Hessian
    s^k = x^(k+1) - x^k
    y^k = ∇_x L(x^(k+1), λ^(k+1)) - ∇_x L(x^k, λ^k)
    
    B^(k+1) = B^k - (B^k s^k)(B^k s^k)^T / (s^k^T B^k s^k)
                   + y^k (y^k)^T / (y^k^T s^k)
  
  [步骤7] 检查收敛
    if ||∇L|| < tol_opt AND ||c||_max < tol_constr:
      break
```

## 三、关键技术细节

### 3.1 BFGS公式推导

拟牛顿法的核心思想：用**一阶导数信息**近似**二阶导数**。

**割线方程**（Secant Equation）:
```
B^(k+1) s^k = y^k
```

其中:
- s^k = x^(k+1) - x^k  (位置变化)
- y^k = ∇L^(k+1) - ∇L^k  (梯度变化)

**BFGS更新公式**:
```
B^(k+1) = B^k - (B^k s^k)(B^k s^k)^T     +  y^k (y^k)^T
                -------------------------     -----------
                   s^k^T B^k s^k              y^k^T s^k
                   
          排斥项（移除旧信息）          吸引项（加入新信息）
```

**曲率条件**:
为确保B正定，需满足: y^k^T s^k > 0

如果不满足，跳过更新或使用阻尼BFGS。

### 3.2 有限差分梯度计算

**前向差分公式**:
```matlab
∇f(x)_i ≈ [f(x + h·e_i) - f(x)] / h
```

其中:
- h = 1e-8 (差分步长)
- e_i 是第i个单位向量

**约束Jacobian矩阵**:
```
∇c(x) = [∇c₁(x), ∇c₂(x), ..., ∇c_m(x)]^T  # n×m 矩阵

∇c_j(x)_i ≈ [c_j(x + h·e_i) - c_j(x)] / h
```

### 3.3 二次规划子问题

**标准形式**:
```
min   ½d^T H d + g^T d
s.t.  A^T d ≤ b_ineq
      lb ≤ d ≤ ub
```

在SQP中:
- H = B^k  (近似Hessian)
- g = ∇f^k
- A^T d ≤ -c^k  (线性化约束)

**MATLAB实现**:
```matlab
[d, ~, ~, ~, lambda] = quadprog(H, g, A', -c, [], [], lb-x, ub-x);
```

### 3.4 线搜索与Merit Function

**L1罚函数**:
```
φ(x; ρ) = f(x) + ρ · ∑ max(0, c_i(x))
          ^^^^     ^^^^^^^^^^^^^^^^^^^
        原目标函数      约束违反惩罚
```

**罚因子选择**:
```
ρ = 1 / (max|λ_i| + 1)
```

**Armijo条件**（充分下降）:
```
φ(x + αd) ≤ φ(x) - c₁·α·||d||²
```

### 3.5 拉格朗日函数

**定义**:
```
L(x, λ) = f(x) + ∑ λ_i c_i(x)
```

**梯度**:
```
∇_x L = ∇f(x) + ∑ λ_i ∇c_i(x) = ∇f + J_c^T λ
```

**KKT最优性条件**:
```
1. ∇_x L = 0          (梯度为零)
2. c_i(x) ≤ 0         (原始可行)
3. λ_i ≥ 0            (对偶可行)
4. λ_i c_i(x) = 0     (互补松弛)
```

## 四、代码关键函数解析

### 4.1 主循环 (my_sqp_solver.m)

```matlab
for iter = 1:max_iter
    % 1. 计算当前点信息
    [f, grad_f] = compute_gradient(fun, x);
    [c, ~] = nonlcon(x);
    grad_c = compute_constraint_jacobian(nonlcon, x, c);
    
    % 2. 求解QP子问题
    [d, lambda_qp] = solve_qp_subproblem(B, grad_f, grad_c, c, x, lb, ub);
    
    % 3. 线搜索
    alpha = line_search(fun, nonlcon, x, d, rho);
    
    % 4. 更新
    x_new = x + alpha * d;
    
    % 5. BFGS更新
    s = x_new - x;
    y = grad_L_new - grad_L;
    B = bfgs_update(B, s, y);
    
    % 6. 检查收敛
    if optimality < tol_opt && constr_viol < tol_constr
        break;
    end
end
```

### 4.2 BFGS更新实现

```matlab
function B_new = bfgs_update(B, s, y)
    sy = s' * y;
    
    if sy > 1e-8 * norm(s) * norm(y)  % 曲率条件
        Bs = B * s;
        sBs = s' * Bs;
        
        % 标准BFGS公式
        B_new = B - (Bs * Bs') / sBs + (y * y') / sy;
    else
        B_new = B;  % 跳过更新
    end
    
    % 特征值修正确保正定性
    [V, D] = eig(B_new);
    D = diag(D);
    D(D < 1e-6) = 1e-6;  % 修正负特征值
    B_new = V * diag(D) * V';
end
```

### 4.3 线搜索实现

```matlab
function alpha = line_search(fun, nonlcon, x, d, rho)
    alpha = 1.0;
    beta = 0.5;  % 回退因子
    
    merit0 = fun(x) + rho * sum(max(0, nonlcon(x)));
    
    for i = 1:max_backtrack
        x_trial = x + alpha * d;
        merit_trial = fun(x_trial) + rho * sum(max(0, nonlcon(x_trial)));
        
        % Armijo条件
        if merit_trial <= merit0 - c1 * alpha * norm(d)^2
            return;
        end
        
        alpha = beta * alpha;  % 步长减半
    end
end
```

## 五、算法复杂度分析

### 时间复杂度（每次迭代）

| 操作 | 复杂度 | 说明 |
|------|--------|------|
| 梯度计算 | O(n·T_f) | n次函数评估 |
| Jacobian计算 | O(n·m·T_c) | n×m次约束评估 |
| QP子问题 | O(n³) | 内点法求解 |
| BFGS更新 | O(n²) | 矩阵乘法 |
| 线搜索 | O(k·(T_f + T_c)) | k次回退 |

**总复杂度**: O(n³ + n·m·T_c)

### 空间复杂度

- Hessian矩阵 B: O(n²)
- 约束Jacobian: O(n·m)
- 总空间: O(n² + n·m)

## 六、收敛性分析

### 理论保证

1. **全局收敛**: 在适当的线搜索条件下，算法收敛到KKT点
2. **超线性收敛**: 当B → ∇²L时，收敛率为超线性
3. **二次收敛**: 仅当B = ∇²L（精确Hessian）时

### 实际表现

**优点**:
- 比梯度下降快得多（利用二阶信息）
- 比牛顿法节省计算（避免Hessian计算）
- 对初值不敏感

**缺点**:
- 需要大量函数评估（有限差分）
- QP子问题可能无解
- 对病态问题可能失败

## 七、使用示例

```matlab
% 定义问题
obj_fun = @(x) sum(x.^2);
nonlcon = @(x) constraint_function(x);
x0 = zeros(6, 1);
lb = -ones(6, 1) * 0.5236;  % -30度
ub =  ones(6, 1) * 0.5236;  % +30度

% 设置选项
options.MaxIterations = 50;
options.OptimalityTolerance = 1e-6;
options.Display = 'iter';

% 调用求解器
[x_opt, fval, exitflag] = my_sqp_solver(obj_fun, x0, lb, ub, nonlcon, options);

% 查看结果
fprintf('最优解: ');
disp(x_opt');
fprintf('目标值: %.6e\n', fval);
```

## 八、与MATLAB fmincon的对比

| 特性 | 自定义SQP | MATLAB fmincon |
|------|-----------|----------------|
| **Hessian近似** | BFGS | BFGS/SR1/有限差分 |
| **梯度计算** | 有限差分 | 自动微分/解析梯度 |
| **QP求解器** | quadprog | 定制内点法 |
| **线搜索** | L1罚函数 | Filter方法 |
| **收敛速度** | 较慢 | 快 |
| **鲁棒性** | 一般 | 强 |
| **代码行数** | ~300 | ~10000+ |

## 九、改进方向

1. **解析梯度**: 如果可导出解析式，避免有限差分
2. **L-BFGS**: 对大规模问题使用有限内存版本
3. **信赖域方法**: 替代线搜索提高鲁棒性
4. **Filter方法**: 更先进的merit function
5. **并行计算**: 梯度和Jacobian可并行计算

## 十、调试技巧

```matlab
% 1. 验证梯度精度
[f, g_fd] = compute_gradient(fun, x);
g_analytic = ... % 解析梯度
error = norm(g_fd - g_analytic);
fprintf('梯度误差: %.6e\n', error);

% 2. 检查Hessian正定性
[V, D] = eig(B);
min_eig = min(diag(D));
fprintf('最小特征值: %.6e\n', min_eig);

% 3. 监控KKT条件
grad_L = grad_f + grad_c * lambda;
fprintf('KKT残差: %.6e\n', norm(grad_L));

% 4. 可视化迭代过程
plot(1:iter, fval_history, '-o');
xlabel('迭代次数');
ylabel('目标函数值');
```

---

**参考文献**:
1. Nocedal & Wright, "Numerical Optimization", 2nd Ed., 2006
2. Fletcher, "Practical Methods of Optimization", 1987
3. Gill, Murray & Wright, "Practical Optimization", 1981
