function [k,p,err, relerr,P] = fixpt(g,p0,tol,N)
    P = zeros(1, N);
    P(1) = p0;
    for k = 2:N
        P(k) = feval(g, P(k-1));
        err = abs(P(k) - P(k-1));
        relerr = err/(abs(P(k)) + eps);
        p = P(k);
        if (err<tol) || (relerr<tol)
            break
        end 
    end
    if k == N
        disp("exceed maximum number")
    end
    P = P';
end
