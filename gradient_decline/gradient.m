function [f,df,hf] = gradient(x)
    f = x(1)^2 + x(2)^2; % Objective function
    df = [2*x(1); 2*x(2)]; % Gradient of the objective function
    hf = [2, 0; 0, 2]; % Hessian of the objective function