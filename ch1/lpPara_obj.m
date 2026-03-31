clear all; clc;clf;
S=zeros(301,2);
X=zeros(301,2);
for i=1:301
    lam=(i-101)*0.1;
f=[-2-lam -1-2*lam];
A=[0 5;6 2;1 1];
b=[15;24;5];
Aeq=[];
beq=[];
lb=[0;0];
[optx,fval,exitflag,output,lambda]=linprog(f,A,b,Aeq,beq,lb);
z=-fval;
S(i,1)=lam;
S(i,2)=z;
X(i,1)=optx(1);
X(i,2)=optx(2);
end

i=1:301;
figure(1)
plot(S(i,1),X(i,1),'-.or',S(i,1),X(i,2),':*b')
xlabel('\lambda'), ylabel('Optimal X')

figure(2)
plot(S(i,1),S(i,2),'--om')
xlabel('\lambda'), ylabel('Optimal Z')