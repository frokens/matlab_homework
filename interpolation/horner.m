function [B,D,I] = horner(X,A,C)
    N = length(A);
    B = zeros(1,N);
    D = zeros(1,N-1);
    I = zeros(1,N+1);
    B(N) = A(N);
    D(N-1) = (N-1)*A(N);
    I(N+1) = A(N)/N;
    for k = N-1:-1:1
        B(k) = A(k) + B(k+1)*X;
    end
    for k = N-1:-1:2
        D(k-1) = (k-1)*A(k) + D(k)*X;
    end
    for k = N:-1:2
        I(k) = A(k-1)/(k-1) + I(k+1)*X;
    end
    I(1) = I(2)*X + C;
end  


