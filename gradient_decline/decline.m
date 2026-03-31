x = [2;2];
[f,df,hf] = gradient(x);
loop_step = 0;
while norm(df) > 1e-6
    lambda = (df.' * df) / (df.' * hf * df);
    step = lambda *df
    x = x - lambda * df;
    [f,df,hf] = gradient(x);
    loop_step = loop_step + 1;
    fprintf('Iteration %d: x = [%f, %f], f = %f, ||df|| = %f\n', loop_step, x(1), x(2), f, norm(df));
end
fprintf('Optimal solution: x = [%f, %f], f = %f, iterations = %d\n', x(1), x(2), f, loop_step);