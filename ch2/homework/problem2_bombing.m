clc;
format rat;
distances = [450; 480; 540; 600];

% Success probabilities per sortie (assumes independence and linear approximation)
prob_heavy = [0.10; 0.20; 0.15; 0.25];
prob_light = [0.08; 0.16; 0.12; 0.20];

% Fuel consumption (liters) for each sortie type
% Empty legs: 4 km per liter; laden legs: 2 km per liter for heavy, 3 km per liter for light
fuel_empty_per_km = 1/4;       % liters per km when empty
fuel_heavy_per_km = 1/2;       % liters per km when carrying heavy bomb
fuel_light_per_km = 1/3;       % liters per km when carrying light bomb

fuel_heavy = 100 + 100 ...      % takeoff and landing
	+ distances * fuel_heavy_per_km ...   % outbound trip while loaded
	+ distances * fuel_empty_per_km;      % return trip empty

fuel_light = 100 + 100 ...      % takeoff and landing
	+ distances * fuel_light_per_km ...   % outbound trip while loaded
	+ distances * fuel_empty_per_km;      % return trip empty
% Constraints: heavy bombs <= 48, light bombs <= 32, fuel <= 48000 liters
A = [ones(1,4), zeros(1,4);
	zeros(1,4), ones(1,4);
	fuel_heavy.', fuel_light.'];

b = [48; 32; 48000];

lb = zeros(8,1);
f = -[prob_heavy; prob_light];   % maximize expected successes
intcon = 1:8;
[x_opt, fval, exitflag, output] = intlinprog(f, intcon, A, b, [], [], lb, [], options);

if exitflag ~= 1
	error('Problem 2: linprog did not converge: %s', output.message);
end

expected_successes = -fval;
fuel_used = fuel_heavy.' * x_opt(1:4) + fuel_light.' * x_opt(5:8);

fprintf('Problem 2 solution (sorties):\n');
fprintf('Heavy sorties [target1-4] = %s\n', mat2str(x_opt(1:4).'));
fprintf('Light sorties [target1-4] = %s\n', mat2str(x_opt(5:8).'));
fprintf('Expected number of critical targets destroyed (linearized) = %g\n', expected_successes);
fprintf('Fuel usage (liters) = %g (limit 48000)\n', fuel_used);