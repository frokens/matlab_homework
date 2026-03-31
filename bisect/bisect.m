function [c, yc, err, iter] = bisect(f, a, b, tol, max_iter)
    iter = 0;
    c = (a + b) / 2;
    yc = feval(f, c);
    err = abs(b - a);
    
    fprintf('%5s %12s %12s %12s %12s\n', 'Iter', 'a', 'b', 'c', 'f(c)');
    fprintf('%5d %12.6f %12.6f %12.6f %12.6f\n', iter, a, b, c, yc);
    
    while err > tol && iter < max_iter
        iter = iter + 1;
        c = (a + b) / 2;
        yc = feval(f, c);
        
        if yc == 0
            % err = 0;
            break;
        elseif feval(f, a) * yc < 0
            b = c;
        else
            a = c;
        end
        
        err = abs(b - a);
        
        fprintf('%5d %12.6f %12.6f %12.6f %12.6f\n', iter, a, b, c, yc);
        
        if err < tol
            break;
        end
    end
    
    % 最终结果
    c = (a + b) / 2;
    yc = feval(f, c);
    err = abs(b - a);
end