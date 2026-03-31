clear,clc
x0=[1;1];
A=[2,3;2,1];
b=[18;10];
lb=zeros(2,1);
[x,fval]=fminimax('funa',x0,A,b,[],[],lb,[])

%可采用匿名函数@（x）进行改写有以下形式：
% fun=@(x)[3*x(1)-2*x(2);-4*x(1)-3*x(2)];
% [x,fval]=fminimax(fun,x0,A,b,[],[],lb,[])
