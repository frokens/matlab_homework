clc;
format rat;
options = optimoptions('linprog', 'Algorithm', 'dual-simplex', 'Display', 'off');
results_dir = fullfile(pwd, 'results');
if ~exist(results_dir, 'dir')
    mkdir(results_dir);
end

% Multi-objective LP:
%   max z1 = 3x1 + x2
%   max z2 = x1 + 2x2
%   s.t. x1 + x2 <= 7, x1 <= 5, x2 <= 5, x >= 0

A = [1, 1; 1, 0; 0, 1];
b = [7; 5; 5];
lb = zeros(2,1);

weights = linspace(0, 1, 21);
solutions = zeros(numel(weights), 2);
z1_values = zeros(size(weights));
z2_values = zeros(size(weights));

for k = 1:numel(weights)
    w = weights(k);
    combined_obj = w * [3; 1] + (1 - w) * [1; 2];
    [x_tmp, fval_tmp, exitflag_tmp, output_tmp] = linprog(-combined_obj, A, b, [], [], lb, [], options);
    if exitflag_tmp ~= 1
        error('Problem 4: linprog failed for weight %.2f: %s', w, output_tmp.message);
    end
    solutions(k,:) = x_tmp.';
    z1_values(k) = [3, 1] * x_tmp;
    z2_values(k) = [1, 2] * x_tmp;
end

fprintf('Problem 4 representative Pareto solutions:\n');
rep_indices = unique([1, ceil(numel(weights)/2), numel(weights)]);
for idx = rep_indices
    fprintf('w = %.2f -> x = (%.3f, %.3f), z1 = %.3f, z2 = %.3f\n', ...
        weights(idx), solutions(idx,1), solutions(idx,2), z1_values(idx), z2_values(idx));
end

fprintf('\nFull Pareto sweep (weight, x1, x2, z1, z2):\n');
for k = 1:numel(weights)
    fprintf('%.2f\t%.3f\t%.3f\t%.3f\t%.3f\n', weights(k), solutions(k,1), solutions(k,2), z1_values(k), z2_values(k));
end

fig1 = figure('Name','Pareto front','Visible','off');
plot(z1_values, z2_values, '-o','LineWidth',1.5);
xlabel('z_1 = 3x_1 + x_2'); ylabel('z_2 = x_1 + 2x_2');
title('Pareto front (weighted-sum)'); grid on;
saveas(fig1, fullfile(results_dir, 'pareto_front.png'));
close(fig1);

fig2 = figure('Name','Decision space Pareto set','Visible','off');
plot(solutions(:,1), solutions(:,2), '-o','LineWidth',1.5);
xlabel('x_1'); ylabel('x_2'); grid on;
title('Pareto-optimal decision vectors');
saveas(fig2, fullfile(results_dir, 'pareto_decision_space.png'));
close(fig2);

fprintf('\nPlots saved to results/pareto_front.png and results/pareto_decision_space.png\n');
