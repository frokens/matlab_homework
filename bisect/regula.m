function [c,err,yc] = regula(f,a,b,delta,epsilon,maxl)
    ya = feval(f,a);
    yb = feval(f,b);
    c = (a*yb - b*ya)/(yb - ya);
    yc = feval(f,c);
    
    fprintf('%5s %12s %12s %12s %12s\n', 'Iter', 'a', 'b', 'c', 'f(c)');
    fprintf('%5d %12.6f %12.6f %12.6f %12.6f\n', 0, a, b, c, yc);
    if ya*yb > 0
        error('f(a)f(b)>0');
    end
    for i = 1:maxl
        c = (a*yb - b*ya)/(yb - ya);
        yc = feval(f,c);
        if yc == 0
            a = c;
            b = c;
        elseif ya*yc < 0
            b = c;
            yb = yc;
        else
            a = c;
            ya = yc;
        end
        fprintf('%5d %12.6f %12.6f %12.6f %12.6f\n', i, a, b, c, yc);
        if abs(a-b) < delta || abs(yc) < epsilon
            break;
        end
    end
    err = abs(a-b);
    yc = feval(f,c);