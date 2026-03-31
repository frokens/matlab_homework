clc;clear;
A = [5,3,2];
X = 2;
C = 0;
[B,D,I] = horner(X,A,C);
disp("P(x) = 2x^2 + 3x + 5, x=2");
fprintf('P(x) = %.10f\n', B(1));
fprintf('P''(x) = %.10f\n', D(1));
fprintf('∫P(x)dx = %.10f\n', I(1));