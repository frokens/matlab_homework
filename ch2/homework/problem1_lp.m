clc;
format rat;
% options = optimoptions('linprog', 'Algorithm', 'dual-simplex', 'Display', 'off');

f = [-3; 1; 1];

A = [ 1, -2,  1;
      4, -1, -2];
b = [11; -3];

Aeq = [-2, 0, 1];
beq = 1;

lb = zeros(3,1);

[x_opt, fval, exitflag, output] = linprog(f, A, b, Aeq, beq, lb, [], options);

if exitflag ~= 1
    error('Problem 1: linprog did not converge: %s', output.message);
end

z_opt = -fval;

fprintf('Problem 1 solution:\n');
fprintf('x1 = %g, x2 = %g, x3 = %g\n', x_opt);
fprintf('Optimal objective value z = 3x1 - x2 - x3 = %g\n', z_opt);
