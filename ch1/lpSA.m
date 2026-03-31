clear;clc;
f = [-2 -1];
A = [0 5; 6 2; 1 1];
b = [15; 24; 5];
Aeq = [];
beq = [];
lb = [0; 0];
x0 = zeros(2, 1);
[optx, fval, exitflag, output, lambda] = linprog(f, A, b, [], [], lb)
optz = -fval
%[optx,fval,exitflag,output,lambda]=linprog(f,A,b,Aeq,beq,lb)
%[optx,fval,exitflag,output,lambda]=linprog(f,A,b,Aeq,beq,lb,ub,x0,options)
