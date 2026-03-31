clear all;
cmax=[10 5];
N=1000;
SL=cmax/N; %SL refers to step length
SAc1=zeros(N+1,4);
SAc2=zeros(N+1,4);
for n=1:N
    c1=(n-1)*SL(1);
f=[-c1 -1]';
A=[0 5;6 2;1 1];
Aeq=[];
b=[15 24 5]';
beq=[];
lb=[0 0]';
%ub=[inf;inf;inf];
[optx,optz,exitflag,output,lambda]=linprog(f,A,b,Aeq,beq,lb);
Z=-optz;
SAc1(n,1)=c1;
SAc1(n,2)=Z;
SAc1(n,3:end)=optx;
end

for n=1:N
    c2=(n-1)*SL(2);
f=[-2 -c2]';
A=[0 5;6 2;1 1];
Aeq=[];
b=[15 24 5]';
beq=[];
lb=[0 0]';
%ub=[inf;inf;inf];
[optx,optz,exitflag,output,lambda]=linprog(f,A,b,Aeq,beq,lb);
Z=-optz;
SAc2(n,1)=c2;
SAc2(n,2)=Z;
SAc2(n,3:end)=optx;
end

n=1:N;
figure(1)
plot(SAc1(n,1),SAc1(n,2),'--r')
xlabel('c_1'), ylabel('Z^*')
title('Sensitivity Analysis of c_1')

figure(2)
plot(SAc2(n,1),SAc2(n,2),'-.b')
xlabel('c_2'), ylabel('Z^*')
title('Sensitivity Analysis of c_2')