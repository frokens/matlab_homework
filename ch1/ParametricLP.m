%% Parametric LP 
lambdamin=-4;
lambdamax=6;
N=200;
SL=(lambdamax-lambdamin)/N;
Para=zeros(1,N+1);
OptX=zeros(2,N+1);
OptZ=zeros(1,N+1);
for i=1:N+1
    lambda=-4+SL*(i-1);
f=[-2-lambda -1-2*lambda]';
A=[0 5; 6 2;1 1];
b=[15 24 5]';
Aeq=[];
beq=[];
lb=[0 0]'
[x,fval]=linprog(f,A,b,Aeq,beq,lb);
Para(1,i)=lambda;
fval=-fval;
OptZ(1,i)=fval;
OptX(:,i)=x;
end

figure(1)
i=1:N+1;
plot(Para(1,i),OptZ(1,i),'--r')
xlabel('\lambda'), ylabel('Z^*')
title('Parametric Linear Programming')

figure(2)
i=1:N+1;
plot(Para(1,i),OptX(1,i),'--ro')
hold on
plot(Para(1,i),OptX(2,i),':b*')
xlabel('\lambda'), ylabel('x^*')
title('Parametric Linear Programming')