function [a1,a2,a3,a4] = question9(f1,f2,f3,f4,h)
    a1 = (-3*f1 + 4 *f2 - f3)/(2*h);
    a2 = (f1 - f3)/(2*h);
    a3 = (f2 - f4)/(2*h);
    a4 = (f2 - 4*f3 + 3*f4)/(2*h);
    fprintf("f'(x1) = %d\n", a1);
    fprintf("f'(x2) = %d\n", a2);    
    fprintf("f'(x3) = %d\n", a3);
    fprintf("f'(x4) = %d\n", a4);
end