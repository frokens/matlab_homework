clear,clc
A=[-1 -1  0  0
   0  0  -1 -1
   3  0   2  0
   0  3   0  2];
b=[-30 -30 120 48]';
c1=[-100 -90 -80 -70];
c2=[0 3 0 2];
[x1,g1]=linprog(c1,A,b,[],[],zeros(4,1))  %求第一个目标函数的目标值
[x2,g2]=linprog(c2,A,b,[],[],zeros(4,1))  %求第二个目标函数的目标值
g3=[g1;g2]  %目标goal的值

[x,fval]=fgoalattain('GPExample4Fun',rand(4,1),g3,abs(g3),A,b,[],[],zeros(4,1))   %这里权重weight=目标goal的绝对值

%可采用匿名函数@（x）进行改写为以下形式：
% GPExample4Fun=@(x)[-100*x(1)-90*x(2)-80*x(3)-70*x(4);3*x(2)+2*x(4)];
% [x,fval]=fgoalattain(GPExample4Fun,rand(4,1),g3,abs(g3),A,b,[],[],zeros(4,1)) 
