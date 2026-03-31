clear,clc
c=[-6,-8]';
A=[5 10;10 4];
b=[60 40]';
Aeq=[];
beq=[];
lb=[0 0]';
ub=[inf inf];
[x,fval,exitflag,output,lambda]=linprog(c,A,b,Aeq,beq,lb,ub)
fval=-fval