clc;
format rat;
options = optimoptions('linprog', 'Algorithm', 'dual-simplex', 'Display', 'off');
results_dir = fullfile(pwd, 'results');
if ~exist(results_dir, 'dir')
    mkdir(results_dir);
end

% Profit maximization for machine tools
profit = [4000; 3000];
A = [2, 1;    % Machine 1 hours per unit
     1, 1;    % Machine 2 hours per unit
     0, 1];   % Machine 3 hours per unit
b = [10; 8; 7];
lb = zeros(2,1);

[x_opt, fval, exitflag, output] = linprog(-profit, A, b, [], [], lb, [], options);
if exitflag ~= 1
    error('Problem 3: linprog did not converge: %s', output.message);
end

z_opt = profit.' * x_opt;

fprintf('Problem 3 base-case solution:\n');
fprintf('Produce %.2f units of Type A and %.2f units of Type B.\n', x_opt);
fprintf('Maximum daily profit = %.2f yuan.\n', z_opt);

% Sensitivity analysis: vary profit coefficients
profitA_range = linspace(3000, 6000, 60);
profitB_range = linspace(2000, 4000, 60);
[PA_grid, PB_grid] = meshgrid(profitA_range, profitB_range);
xA_grid = zeros(size(PA_grid));
xB_grid = zeros(size(PB_grid));
active_region = false(size(PA_grid));


for idx = 1:numel(PA_grid)
    test_profit = [PA_grid(idx); PB_grid(idx)];
    [x_tmp, fval_tmp, exitflag_tmp] = linprog(-test_profit, A, b, [], [], lb, [], options);
    if exitflag_tmp == 1
        xA_grid(idx) = x_tmp(1);
        xB_grid(idx) = x_tmp(2);
        active_region(idx) = true;
    else
        xA_grid(idx) = NaN;
        xB_grid(idx) = NaN;
    end
end

% Type A 灵敏度分析大图
figA = figure('Name','Type A Sensitivity','Visible','off','Position',[100 100 900 700]);
surf(PA_grid, PB_grid, xA_grid, 'EdgeColor','none');
view(135, 30);
xlabel('Profit of Type A (yuan)'); ylabel('Profit of Type B (yuan)'); zlabel('Optimal Type A output');
title('Optimal Type A production'); colorbar;
out_pathA = fullfile(results_dir, 'machine_typeA_sensitivity.png');
saveas(figA, out_pathA);
close(figA);
fprintf('Type A sensitivity surface saved to %s\n', out_pathA);

% Type B 灵敏度分析大图
figB = figure('Name','Type B Sensitivity','Visible','off','Position',[100 100 900 700]);
surf(PA_grid, PB_grid, xB_grid, 'EdgeColor','none');
view(135, 30);
xlabel('Profit of Type A (yuan)'); ylabel('Profit of Type B (yuan)'); zlabel('Optimal Type B output');
title('Optimal Type B production'); colorbar;
out_pathB = fullfile(results_dir, 'machine_typeB_sensitivity.png');
saveas(figB, out_pathB);
close(figB);

fprintf('Type B sensitivity surface saved to %s\n', out_pathB);



% 最终最大利润灵敏度分析图
maxprofit_grid = PA_grid .* xA_grid + PB_grid .* xB_grid;
    figProfit = figure('Name','Max Profit Sensitivity','Visible','off','Position',[100 100 900 700]);
surf(PA_grid, PB_grid, maxprofit_grid, 'EdgeColor','none');
view(135, 30);
xlabel('Profit of Type A (yuan)'); ylabel('Profit of Type B (yuan)'); zlabel('Maximum Profit (yuan)');
title('Maximum Profit Sensitivity Surface'); colorbar;
out_pathProfit = fullfile(results_dir, 'machine_maxprofit_sensitivity.png');
saveas(figProfit, out_pathProfit);
close(figProfit);
fprintf('Max profit sensitivity surface saved to %s\n', out_pathProfit);

