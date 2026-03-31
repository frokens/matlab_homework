clear,clc
f=[-0.5;-2.5];
A=[2,3;2,1]; 
b=[18;10]; 
lb=[0;0];
x=linprog(f,A,b,[],[],lb)