% 主成分分析 (PCA)
% 6个样本，2个特征

%% ---

% 原始数据
feature1 = [2, 0, 2, 0, 1, 1];
feature2 = [2, 0, 1, 1, 2, 0];

% 构建数据矩阵 (每行是一个样本，每列是一个特征)
X = [feature1', feature2'];

fprintf('原始数据矩阵 X (6×2):\n');
disp(X);

% 1. 数据标准化 (中心化)
X_mean = mean(X);
X_centered = X - X_mean;

fprintf('\n均值:\n');
disp(X_mean);

fprintf('\n中心化后的数据:\n');
disp(X_centered);

% 2. 计算协方差矩阵
C = cov(X);

fprintf('\n协方差矩阵:\n');
disp(C);

% 3. 计算特征值和特征向量
[V, D] = eig(C);

% 特征值 (对角线元素)
eigenvalues = diag(D);

fprintf('\n特征值:\n');
disp(eigenvalues);

fprintf('\n特征向量 (列向量):\n');
disp(V);

% 4. 按特征值降序排列
[eigenvalues_sorted, idx] = sort(eigenvalues, 'descend');
V_sorted = V(:, idx);

fprintf('\n排序后的特征值 (从大到小):\n');
disp(eigenvalues_sorted);

fprintf('\n排序后的特征向量 (主成分方向):\n');
disp(V_sorted);

% 5. 计算方差贡献率
variance_ratio = eigenvalues_sorted / sum(eigenvalues_sorted) * 100;

fprintf('\n各主成分的方差贡献率:\n');
for i = 1:length(variance_ratio)
    fprintf('PC%d: %.2f%%\n', i, variance_ratio(i));
end

fprintf('\n累积方差贡献率:\n');
cumulative_variance = cumsum(variance_ratio);
for i = 1:length(cumulative_variance)
    fprintf('PC1-PC%d: %.2f%%\n', i, cumulative_variance(i));
end

% 6. 将数据投影到主成分上
PC_scores = X_centered * V_sorted;

fprintf('\n主成分得分 (样本在主成分空间的坐标):\n');
disp(PC_scores);

%% 8. 可视化
figure('Position', [100, 100, 1200, 400]);

% 原始数据散点图
subplot(1, 3, 1);
scatter(X(:,1), X(:,2), 100, 'filled');
hold on;
plot(X_mean(1), X_mean(2), 'r*', 'MarkerSize', 15, 'LineWidth', 2);
xlabel('特征1');
ylabel('特征2');
title('原始数据');
grid on;
legend('样本', '均值中心');

% 主成分方向
subplot(1, 3, 2);
scatter(X(:,1), X(:,2), 100, 'filled');
hold on;
plot(X_mean(1), X_mean(2), 'r*', 'MarkerSize', 15, 'LineWidth', 2);
% 绘制主成分方向
quiver(X_mean(1), X_mean(2), V_sorted(1,1)*sqrt(eigenvalues_sorted(1)), ...
       V_sorted(2,1)*sqrt(eigenvalues_sorted(1)), 'r', 'LineWidth', 2, 'MaxHeadSize', 0.5);
quiver(X_mean(1), X_mean(2), V_sorted(1,2)*sqrt(eigenvalues_sorted(2)), ...
       V_sorted(2,2)*sqrt(eigenvalues_sorted(2)), 'b', 'LineWidth', 2, 'MaxHeadSize', 0.5);
xlabel('特征1');
ylabel('特征2');
title('主成分方向');
legend('样本', '均值中心', 'PC1', 'PC2');
grid on;
axis equal;

% 主成分得分
subplot(1, 3, 3);
scatter(PC_scores(:,1), PC_scores(:,2), 100, 'filled');
hold on;
plot(0, 0, 'r*', 'MarkerSize', 15, 'LineWidth', 2);
xlabel('主成分1');
ylabel('主成分2');
title('主成分空间');
grid on;
legend('样本', '原点');

% 9. 绘制碎石图 (Scree Plot)
figure;
subplot(1, 2, 1);
bar(eigenvalues_sorted);
xlabel('主成分');
ylabel('特征值');
title('特征值碎石图');
grid on;

subplot(1, 2, 2);
bar(variance_ratio);
xlabel('主成分');
ylabel('方差贡献率 (%)');
title('方差贡献率');
grid on;

fprintf('\n分析完成！\n');
