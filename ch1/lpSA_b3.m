clear;
S = zeros(101, 2);
X = zeros(101, 2);

for i = 1:201
    b3 = (i - 1) * 0.05;
    f = [-2 -1];
    A = [0 5; 6 2; 1 1];
    Aeq = [];
    b = [15; 24; b3];
    beq = [];
    lb = [0 0];
    %ub=[inf;inf;inf];
    [optx, fval, exitflag, output, lambda] = linprog(f, A, b, Aeq, beq, lb);
    Z = -fval;
    S(i, 1) = b3;
    S(i, 2) = Z;
    X(i, 1) = optx(1);
    X(i, 2) = optx(2);
end

i = 1:201;
figure
plot(S(i, 1), S(i, 2), '--r')
xlabel('b_3'), ylabel('Optimal Z')
