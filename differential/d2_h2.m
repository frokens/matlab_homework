function [a] = d2_h2(f1,f0,fn1,h)
    a = (f1 - 2*f0 + fn1)/(h^2);
end