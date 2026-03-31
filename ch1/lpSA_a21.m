clear;
S=zeros(101,2);
X=zeros(101,2);
for i=1:101
    a21=(i-1)*0.1;
f=[-2 -1];
A=[0 5;a21 2;1 1];
Aeq=[];
b=[15;24;5];
beq=[];
lb=[0 0];
%ub=[inf;inf;];
[optx,fval,exitflag,output,lambda]=linprog(f,A,b,Aeq,beq,lb);
Z=-fval;
S(i,1)=a21;
S(i,2)=Z;
X(i,1)=optx(1);
X(i,2)=optx(2);
end

i=1:101;
figure
plot(S(i,1),S(i,2),'--r')
xlabel('a_{21}'), ylabel('Optimal Z')
