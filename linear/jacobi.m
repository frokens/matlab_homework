function X =jacobi(A,B,P,delta,maxl)
    N = length(B);
    X = zeros(N,1);
    for k=1:maxl
        for j=1:N
            X(j) = (B(j) - A(j,[1:j-1,j+1:N])*P([1:j-1,j+1:N]))/A(j,j);
        end
        if abs(norm(X-P,inf))<delta
            break;
        end
        P = X;
    end
X = X';
end