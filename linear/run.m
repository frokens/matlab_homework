clc;clear;
% Define matrix A
A = [1,0,1;
    -1,1,0;
    1,2,-3];

B = [2,0,0]';

P = [1,2,1]';

X1 = jacobi(A,B,P,1e-6,1000);
X2 = gseid(A,B,P,1e-6,1000);
disp('Jacobi:');
disp(X1);
disp('Gseid:');
disp(X2);