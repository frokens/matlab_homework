function [a] = d2_h4(f2,f1,f0,fn1,fn2,h)
    a = (-f2+16*f1-30*f0+16*fn1-fn2)/(12*(h^2));
end