clear;
S = zeros(40, 2);
X = zeros(40, 2);

for i = 1:40
    a21 = 6 * i * 0.1;
    a31 = i * 0.1;
    TP = i * 0.1;
    f = [-2 -1]';
    A = [0 5; a21 2; a31 1];
    Aeq = [];
    b = [15; 24; 5];
    beq = [];
    lb = [0 0]';
    %ub=[inf;inf;inf];
    [optx, fval, exitflag, output, lambda] = linprog(f, A, b, Aeq, beq, lb);
    Z = -fval;
    S(i, 1) = TP;
    S(i, 2) = Z;
    X(i, 1) = optx(1);
    X(i, 2) = optx(2);
end

i = 1:40;
figure
plot(S(i, 1), S(i, 2), '--r')
xlabel('TP'), ylabel('Optimal Z')
