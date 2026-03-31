clear; clc;
f = @fun1;
a = 0;
b = 1;
tol = 1e-8;
epsilon = 1e-8;
max_iter = 100;

[c, err, yc] = regula(f, a, b, tol, epsilon, max_iter);