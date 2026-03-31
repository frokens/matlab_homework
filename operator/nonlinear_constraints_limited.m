function [c, ceq] = nonlinear_constraints_limited(v, L, D, L_raw, L_min, K, N_j, max_waste_per_pattern, overprod_allowance, demand_tolerance)
%NONLINEAR_CONSTRAINTS_LIMITED  Nonlinear constraint function for GA
%   [c, ceq] = nonlinear_constraints_limited(v, L, D, L_raw, L_min, K, N_j)
%
%   Inputs:
%     v      - decision vector: [x(1..K); r_vec(1..K*N_j)] where
%              x(i) is number of raw pieces using pattern i,
%              r_vec packs the pattern definitions r_ji (flattened by
%              stacking rows for each pattern i), i.e. r_matrix(i,j).
%     L      - vector of piece lengths (1 x N_j)
%     D      - demand vector (1 x N_j)
%     L_raw  - raw length
%     L_min  - minimum piece length (passed for compatibility; not used)
%     K      - number of patterns
%     N_j    - number of demand types
%     max_waste_per_pattern - 最大允许余料, 若缺省则不限制
%     overprod_allowance    - 每种规格允许的超产件数 (标量或 N_j 向量)
%     demand_tolerance      - 允许的需求缺口 (标量或 N_j 向量)，默认 0 表示必须满足需求

%   Outputs (for ga):
%     c      - inequality constraints c(x) <= 0
%     ceq    - equality constraints (empty here)

% Extract x and r (ensure column vectors: ga may pass row vectors)
    x = v(1:K);
    r_vec = v(K+1:K + K * N_j);
    x = x(:);         % K x 1
    r_vec = r_vec(:); % (K*N_j) x 1
    if numel(r_vec) ~= K * N_j
        error('nonlinear_constraints_limited: expected r_vec length %d but got %d', K * N_j, numel(r_vec));
    end
    % reshape into K x N_j matrix: each row i is pattern i's counts for each length j
    r_matrix = reshape(r_vec, [N_j, K])';

    if nargin < 8 || isempty(max_waste_per_pattern)
        max_waste_per_pattern = L_raw; % 默认不限制余料
    end
    max_waste_per_pattern = min(max_waste_per_pattern, L_raw);

    if nargin < 9 || isempty(overprod_allowance)
        overprod_allowance = inf(N_j, 1);
    else
        if isscalar(overprod_allowance)
            overprod_allowance = repmat(overprod_allowance, N_j, 1);
        else
            overprod_allowance = overprod_allowance(:);
            if numel(overprod_allowance) ~= N_j
                error('nonlinear_constraints_limited: expected overprod_allowance length %d but got %d', N_j, numel(overprod_allowance));
            end
        end
        overprod_allowance = max(0, overprod_allowance);
    end

    if nargin < 10 || isempty(demand_tolerance)
        demand_tolerance = zeros(N_j, 1);
    else
        if isscalar(demand_tolerance)
            demand_tolerance = repmat(demand_tolerance, N_j, 1);
        else
            demand_tolerance = demand_tolerance(:);
            if numel(demand_tolerance) ~= N_j
                error('nonlinear_constraints_limited: expected demand_tolerance length %d but got %d', N_j, numel(demand_tolerance));
            end
        end
        demand_tolerance = max(0, demand_tolerance);
    end

    % 1) Demand satisfaction (nonlinear because produced = r_ji * x_i)
    % produced_j = sum_i r_ji * x_i, require produced_j >= D_j
    produced = (r_matrix' * x);    % N_j x 1 vector
    % ga expects c(x) <= 0, so D - produced <= 0
    demand_vec = D(:);
    c_demand = (demand_vec - demand_tolerance) - produced(:);

    % Optional upper bound on production: produced_j <= D_j + allowance_j
    c_overprod = produced(:) - (demand_vec + overprod_allowance);

    % 2) Pattern length limit: for each pattern i, total length used <= L_raw
    % len_i = sum_j r_ji * L_j
    len_per_pattern = r_matrix * L(:);
    c_pattern = len_per_pattern - L_raw;

    % 3) 余料限制: L_raw - len_i <= max_waste_per_pattern  => (L_raw - max_waste_per_pattern) - len_i <= 0
    if max_waste_per_pattern < L_raw
        c_waste = (L_raw - max_waste_per_pattern) - len_per_pattern;
    else
        c_waste = [];
    end

    % Combine inequality constraints
    c = [c_demand; c_pattern; c_waste; c_overprod];

    % No equality constraints here
    ceq = [];
end
