function [x1, x2] = assignment1(a, b, c)

    if a == 0 && b == 0
        disp('有无限个根');
        return;
    end
    
    if a == 0
        x1 = -c / b;
        x2 = -c / b;
        return;
    end
    
    delta = b^2 - 4 * a * c;
    
    if delta < 0
        disp('没有根');
        return;
    end
    
    sqrt_delta = sqrt(delta);
    
    if b > 0
        x1 = (-2 * c) / (b + sqrt_delta);
        x2 = (-b - sqrt_delta) / (2 * a);
    else
        x1 = (-b + sqrt_delta) / (2 * a);
        x2 = (-2 * c) / (b - sqrt_delta);
    end
