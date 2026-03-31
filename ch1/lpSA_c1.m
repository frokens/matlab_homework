clear;clc;
S = zeros(101, 2);
X = zeros(101, 2);

for i = 1:101
    c1 = (i - 1) * 0.1;
    f = [-c1 -1];
    A = [0 5; 6 2; 1 1];
    Aeq = [];
    b = [15; 24; 5];
    beq = [];
    lb = [0 0];

    %ub=[inf;inf];
    [optx, fval, exitflag, output, lambda] = linprog(f, A, b, Aeq, beq, lb);
    Z = -fval;
    S(i, 1) = c1;
    S(i, 2) = Z;
    X(i, 1) = optx(1);
    X(i, 2) = optx(2); % X(i,:)=optx;
end

i = 1:101;
figure
plot(S(i, 1), S(i, 2), '--')
xlabel('c_1'), ylabel('Optimal Z')

figure
plot(S(i, 1), X(i, 1), '--or')
hold on;
plot(S(i, 1), X(i, 2), ':*b')
hold on;
xlabel('c_1'), ylabel('Optimal X')
