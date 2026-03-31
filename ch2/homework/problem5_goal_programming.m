clc;
format rat;

% Goal programming solved with MATLAB's goal attainment routine (fgoalattain)
optionsLP = optimoptions('linprog', 'Algorithm', 'dual-simplex', 'Display', 'off');
optionsGoal = optimoptions('fgoalattain', 'Display', 'off');

OT_MAX = 40;  % assumption for maximum allowable overtime hours

% Decision variables: [x1_regular, x1_overtime, x2_regular, x2_overtime]
profit_coeff = [10; 8.5; 8; 7];

% Time constraints (hours)
A = [3, 0, 2.5, 0;      % regular hours limit
     0, 3, 0, 2.5];     % overtime hours limit
b = [120; OT_MAX];

lb = zeros(4,1);

% First determine the achievable profit target via linear programming
[x_profit, fval_profit, exitflag_profit, output_profit] = linprog(-profit_coeff, A, b, [], [], lb, [], optionsLP);
if exitflag_profit ~= 1
    error('Problem 5: profit maximization LP did not converge: %s', output_profit.message);
end
profit_target = -fval_profit;

fprintf('Profit-maximizing plan (used as goal seed): %s\n', mat2str(x_profit.', 4));
fprintf('Maximum attainable profit = %.3f yuan\n', profit_target);

% Goal programming: attain max profit while minimizing overtime usage
goal_fun = @(x) [ -profit_coeff.' * x;        % want <= -profit_target (i.e., profit >= target)
                  3*x(2) + 2.5*x(4) ];        % overtime hours, goal 0
goal_vec = [-profit_target; 0];

% Adjust weight_vec based on dimensional scaling
profit_range = abs(profit_target); % Profit range (assumed maximum achievable profit)
overtime_range = OT_MAX; % Overtime range (maximum allowable overtime hours)

weight_vec = abs(goal_vec); % Scale weights
weight_vec = [1; 1]; 

fprintf('\nAdjusted weight vector based on dimensional scaling:\n');
fprintf('Profit weight = %.4f\n', weight_vec(1));
fprintf('Overtime weight = %.4f\n', weight_vec(2));

[x_opt, fval_goal, attainfactor, exitflag_goal, output_goal] = fgoalattain(goal_fun, x_profit, goal_vec, weight_vec, A, b, [], [], lb, [], [], optionsGoal);
if exitflag_goal <= 0
    error('Problem 5: fgoalattain did not converge: %s', output_goal.message);
end

total_overtime_hours = 3 * x_opt(2) + 2.5 * x_opt(4);
regular_hours_used = 3 * x_opt(1) + 2.5 * x_opt(3);
profit_achieved = profit_coeff.' * x_opt;

fprintf('\nGoal-attainment solution:\n');
fprintf('Plan = [x1_reg, x1_OT, x2_reg, x2_OT] = %s\n', mat2str(x_opt.', 4));
fprintf('Regular hours used = %.3f (limit 120)\n', regular_hours_used);
fprintf('Overtime hours used = %.3f (limit %.3f)\n', total_overtime_hours, OT_MAX);
fprintf('Achieved profit = %.3f yuan\n', profit_achieved);
fprintf('Goal attainment factor = %.4f\n', attainfactor);

% Calculate deviation variables for each goal
profit_deviation = abs(-profit_target - (-profit_coeff.' * x_opt));
overtime_deviation = abs(0 - (3*x_opt(2) + 2.5*x_opt(4)));

fprintf('\nGoal-attainment solution with deviation variables:\n');
fprintf('Plan = [x1_reg, x1_OT, x2_reg, x2_OT] = %s\n', mat2str(x_opt.', 4));
fprintf('Regular hours used = %.3f (limit 120)\n', regular_hours_used);
fprintf('Overtime hours used = %.3f (limit %.3f)\n', total_overtime_hours, OT_MAX);
fprintf('Achieved profit = %.3f yuan\n', profit_achieved);
fprintf('Goal attainment factor = %.4f\n', attainfactor);
fprintf('Profit deviation = %.3f\n', profit_deviation);
fprintf('Overtime deviation = %.3f\n', overtime_deviation);
