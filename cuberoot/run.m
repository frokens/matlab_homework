clc;clear;
p0 = 2;        % 初始猜测值
A = 7;        % 要求立方根的数
delta = 1e-10; % 容差
maxl = 100;    % 最大迭代次数

[p, err, k] = cube_root(p0, A, delta, maxl);

% 显示结果
disp(['立方根: ', sprintf('%.10f', p)]);
disp(['迭代次数: ', num2str(k)]);
disp(['误差: ', sprintf('%.11f', err)]);