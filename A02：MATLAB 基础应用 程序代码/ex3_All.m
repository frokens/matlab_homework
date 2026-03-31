%%
%% 例3-1
clear,clc
n=3;
N=10000;
theta=2*pi*(0:N)/N;
r=cos(n*theta);
x=r.*cos(theta);
y=r.*sin(theta);
comet(x,y)

%% 例3-2
clc,clear,close      % clc清屏，clear删除工作区中的变量，close关掉显示图形窗口
format short
% Initial       初始化操作
F = 0.3;        % 等效载荷KN
l = 100/1000;    % 杆长mm
d = 0.7/1000;    % 直径mm
k = 20/1000;    % 两杆间距mm
E = 70*10^9;    % 杨氏模量GPa
A = pi*d^2/4;    % 杆的横截面积
S1 = 10/1000    % 水平方向位移m
Ia = pi*d^4/64   % 转动惯量

%% 例3-3

%% 例3-4
clear,clc
Fxy = @(x,y) x.^y + 3*x*y    % 创建一个名为Fxy函数句柄
whos Fxy     % 调用whos函数查看到变量Fxy的信息
Fxy(2,5)     % 求当x=2、y=5时表达式的值
Fxy(1,9)     % 求当x=1、y=9时表达式的值

%% 例3-5
mainfun (1)

%% 例3-6
clear,clc
Array = 1:5;
String = '[Array*2; Array/2; 2.^Array]';
Output1 = eval(String)            % “表达式”字符串

theta = pi;
eval('Output2 = exp(sin(theta))');    % “指令语句”字符串
who

Matrix = magic(3)
Array = eval('Matrix(5,:)','Matrix(3,:)')    % “备选指令语句”字符串
% errmessage=lasterr

Expression = {'zeros','ones','rand','magic'};
Num = 2;
Output3 = [];
for i=1:length(Expression)
    Output3 = [Output3 eval([Expression{i},'(',num2str(Num),')'])];    % “组合”字符串
end
Output3

%% 例3-7
Array = 1:5;
String = '[Array*2; Array/2; 2.^Array]';
Outpute = eval(String)            % 使用eval函数运行表达式

%下一语句错误示例
% Outputf = feval(String)           % 使用feval函数运行表达式，FN不可以是表达式

j = sqrt(-1);
Z = exp(j*(-pi:pi/100:pi));
eval('plot(Z)');
set(gcf,'units','normalized','position',[0.2,0.3,0.2,0.2])
title('Results by eval');axis('square')
figure
set(gcf,'units','normalized','position',[0.2,0.3,0.2,0.2])
feval('plot',Z);     % feval函数中的FN只接受函数名，不接受表达式
title('Results by feval');axis('square')

%% 例3-8
Fun1=inline('mod(12,5)')
Fun2=vectorize(Fun1)
Fun3=char(Fun2)

%下一语句错误示例
% Fun4 = inline('m*exp(n(1))*cos(n(2))'), Fun4(1,[-1,pi/2])
Fun5 = inline('m*exp(n(1))*cos(n(2))','m','n'), Fun5(1,[-1,pi/2])

y = inline('[3*x(1)*x(2)^3;sin(x(2))]')
Y = inline('[3*x(1)*x(2)^3;sin(x(2))]')
argnames(Y)
x=[10,pi*5/6];y=Y(x)

Z=inline('floor(x)*sin(P1)*exp(P2^2)',2)
z = Z(2.3,pi/8,1.2), fz = feval(Z,2.3,pi/8,1.2)

%% 例3-9
clear,clc
a = 0:0.002:1;
b = humps(a);
plot(a,b)							% 作出图像

p = fminsearch(@humps,.5)
humps(p)      % 求出此局部最小值

%% 例3-10
clear,clc
format short
x=1:4;
mean(x)
mean(x,1)
mean(x,2)
mean(x,3)
mean(x,4)
a=mean(x)

%% 例3-11
clear,clc
global a
a =2;
x=3;
y=ysw(x)

%% 例3-12
a=100;
b=20;
if a<b
    fprintf ('b>a')          % 在Word中输入’b>a’单引号不可用，要在Editor中输入
else
    fprintf ('a>b')          % 在Word中输入’b>a’单引号不可用，要在Editor中输入
end

%% 例3-13
clear,clc
n=input('输入n=');         % 输入n值
switch mod(n,5)            % mod是求余函数，余数为0，得0，余数不为0，得1
    case 0
        fprintf ('%d是5的倍数',n)
    otherwise
        fprintf('%d不是5的倍数',n)
end

%% 例3-14
clear,clc
x=0;                  % 初始化变量x
sum=0;                % 初始化sum变量
while x<101         % 当x<101执行循环体语句
    sum=sum+x;       % 进行累加
    x=x+2;
end                %  while结构的终点
sum                  % 显示sum

%% 例3-15
clear,clc
x=1;                  % 初始化变量x
sum=0;                % 初始化sum变量
while x<101         % 当x<101执行循环体语句
    sum=sum+x;       % 进行累加
    x=x+2;
end                %  while结构的终点
sum                  % 显示sum

%% 例3-16
clear,clc
sum=0;                         % 设置初值(必须要有)
for ii=1:100;                      %  for循环,增量为1
    sum=sum+ii;
end
sum

%% 例3-17
for ii=1:100;                % for循环,增量为1
    sum=sum+ii;
end
sum

clear,clc
for ii=1:100;                    %  for循环,增量为1
    sum=sum+ii;
end
sum

%% 例3-18
clear,clc
a=3;
b=6;
for ii=1:3
    b=b+1
    if ii<2
        continue
    end               % if语句结束
    a=a+2
end                 % for循环结束

%% 例3-19
clear,clc
a=3;
b=6;
for ii=1:3
    b=b+1
    if ii>2
        break
    end
    a=a+2
end

%% 例3-20
clear,clc
a=input('input a number：')        %输入数值给a
b=input('input a number：','s')        %输入字符串给b
input('input a number：')                %将输入值进行运算

%% 例3-21
keyboard
for i=1:9
    if i==3
       continue
     end
     fprintf('i=%d\n',i)
     if i==5
        break
     end
end
i=1
i=2
i=4
i=5
return

%% 例3-22
Error

%% 例3-23
leapyear

%% 例3-24

%% 例3-25

%% 例3-26
global a
a=2
myt(pi)
cos(pi)
a

%% 例3-27
clear,clc
x=[0.3 0.4 0.7 0.9 1.2 1.9 2.8 3.2 3.7 4.5];
y=[1 2 3 4 5 2 6 9 2 7];
p5=polyfit(x,y,5);                %5阶多项式拟合
y5=polyval(p5,x);
p5=vpa(poly2sym(p5),5)            %显示5阶多项式
p8=polyfit(x,y,8);                %8阶多项式拟合
y8=polyval(p8,x);    
figure;                           %画图显示
plot(x,y,'bo');
hold on;
plot(x,y5,'r:');
plot(x,y8,'g--');
legend('原始数据','5阶多项式拟合','8阶多项式拟合');
xlabel('x');ylabel('y');

%% 例3-28
subplot(1,3,1), spirallength(2,2,1)
subplot(1,3,2), spirallength(2,2,1,'Marker','o')
subplot(1,3,3), spirallength(2,2,1,'r--', 'LineWidth',2)

%% 例3-29
spirallengthA(0.25, 4, 'k:')

%% 例3-30
[]

%% 结束