function [p,err,k] = cube_root(p0,A,delta,maxl)
    for k = 1:maxl
        p = (2*p0 + A/p0^2)/(3);
        err = abs(p - p0);
        if err < delta 
            break;
        end
        p0 = p;
    end
end