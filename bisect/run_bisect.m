clear; clc;
f = @fun1;
a = 0;
b = 2;
tol = 1e-6;
max_iter = 100;

[c, yc, err, iter] = bisect(f, a, b, tol, max_iter);