%% 
%% 例2-1
x=105;y=105.49;z=105.5;
xx=int16(x)     %把double型变量x强制转换成int16型
yy=int32(y)
zz=int32(z)

%% 例2-2
clear,clc
x=uint32(367.2)*uint32(20.3)
y=uint32(24.321)*359.63
z=uint32(24.321)*uint16(359.63)
whos

%% 例2-3
clear,clc
x=5.4
y=single(x) %把double型的变量强制转换为single
z=uint32(87563);
zz=double(z)
whos

%% 例2-4
clear,clc
x=uint32(240);y=single(32.345);z=12.356;
xy=x*y
xz=x*z
whos

%% 例2-5
eps
pi

%% 例2-6
clear, clc
syms a b
y=2*a+1
y1=a+2;
y2=y-y1    %字符串的相减运算操作
y3=y+y1      %字符串的相加运算操作
y4=y*y1      %字符串的相乘运算操作
y5=y/y1      %字符串的相除运算操作

%% 例2-7
clear, clc
a=2+3i
x=rand(3)*5;
y=rand(3)*-8;
z=complex(x,y) %用somplex函数创建以x为实部，y为虚部的复数
whos

%% 例2-8
x=1/0
y=log(0)
z=0.0/0.0

%% 例2-9
A=[2,3,4,5,6],B=[1;2;3;4;5],C=[4 5 6 7 8 9]

%% 例2-10
A=1:2:10;B=1:10,C=10:-1:1,D=10:2:4,E=2:-1:10

%% 例2-11
A1=linspace(1,50),B1=linspace(1,30,10)
A2=logspace(0,49),B2=logspace(0,4,5)

%% 例2-12
A=[1 2 3 4 5];
B=3:7;
C=linspace(2,4,3);
AT=A';
BT=B';
E1=A+B,
E2=A-B,
F=AT-BT,
G1=3*A,
G2=B/3,
H=A+C

%% 例2-13
A=1:10;
B=linspace(1,10,10);
AT=A';BT=B';
e=dot(A,B),
f=dot(AT,BT)

%% 例2-14
A=1:3,B=3:5
E=cross(A,B)

%% 例2-15
A=1:4,
B=3:6,
C=[1 2],
D=[3 4]
E=cross(A,B),
F=cross(C,D)

%% 例2-16
A=[1 2 3],
B=[3 3 4],
C=[3 2 1]
D=dot(C,cross(A,B))

%% 例2-17
clear,clc
A=[]
B=[4 3 2 1]
C=[4,3,2,1]
D=[4;3;2;1]
E=B'          %转置

%% 例2-18
clear,clc
A=[6 5 4 3 2 1]
a1=A(1) 			%访问数组第一个元素；
a2=A(1:3)		%访问数组第1、2、3个元素
a3=A(3:end)		%访问数组第3个到最后一个元素
a4=A(end:-1:1)	%数组元素反序输出
a5=A([1 6])		%访问数组第1个及第6个元素

%% 例2-19
clear,clc
A=[6 5 4 3 2 1]
A(3) = 0
A([1 4])=[1 1]

%% 例2-20
clear,clc
A=2:6
B=2.1:1.5:6
C=2.1:-1.5:-6
D=2.1:-1.5:6

%% 例2-21
clear,clc
A=logspace(1,2,20)
B=logspace(1,2,10)

%% 例2-22
clear,clc
A = linspace(1,100)
B = linspace(1,36,12)
C= linspace(1,36,1)

%% 例2-23
clear,clc
A=[1 5 6 8 9 6]
B=[9 85 6 2 4 0]
C=[1 1 1 1 1]
D=A+B              %加法
E=A-B              %减法
F=A*2
G=A+3              %数组与常数的加法
H=A-C

%% 例2-24
clear,clc
A=[1 5 6 8 9 6];
B=[9 5 6 2 4 0];
C=A.* B     %数组的点乘
D=A * 3     %数组与常数的乘法

E=A.\B %数组和数组的左除
F=A./B %数组和数组的右除
G=A./3 %数组与常数的除法
H=A/3

%% 例2-25
clear,clc
A=[1 5 6 8 9 6];
B=[9 5 6 2 4 0];
C=A.^B       %数组的乘方
D=A.^3       %数组与某个具体数值的乘方
E=3.^A       %常数与数组的乘方

%% 例2-26
clear,clc
A=[1 5 6 8 9 6];
B=[9 5 6 2 4 0];
C=dot(A,B)        %数组的点积
D=sum(A.*B)      %数组元素的乘积之和

%% 例2-27
clear,clc
A=[1 5 6 8 9 6];
B=[9 5 6 2 4 0];
C=A<6      %数组与常数比较，小于
D=A>=6     %数组与常数比较，大于等于
E=A<B      %数组与数组比较，小于
F=A==B     %数组与数组比较，恒等于

%% 例2-28
clear,clc
A=[1 5 6 8 9 6];
B=[9 5 6 2 4 0];
C=A&B      %与
D=A|B       %或
E=~B        %非

%% 例2-29
A=rand(5)
A(:,1)       %A中第一列
A(:,2)       %A中第二列
A(:,3:5)     %A中第三、四、五列
A(1,:)       %A中第一行
A(2,:)       %A中第二行
A(3:5,:)     %A中第三、四、五行

%% 例2-30
A^2      %矩阵的乘法运算
A.^2     %矩阵的点乘运算
A^2\A.^2     %矩阵的除法运算
A^2-A.^2     %矩阵的减法运算
A^2+A.^2     %矩阵的加法运算

%% 例2-31
clear,clc
c=[1:3],r=[3:9]
H=hankel(c,r)

%% 例2-32
A=hilb(5)
format rat     %更改输出格式
A
format short     %还原输出格式

%% 例2-33
A=invhilb(5)

%% 例2-34
t1=1:3:20
t2=10:-3:-20
t3=1:2:1
t4=1:5
t5=linspace(1,10,5)

%% 例2-35
t=logspace(0,1,15)

%% 例2-36
clear,clc
A = [10 5 79 4 2;1 0 66 8 2;4 6 1 1 1];
B = [9 5 3 4 2;1 0 4 -23 2;4 6 -1 1 0];
x = 20;
C = [2 1];
ApB= A+B
AmB= A-B
ApBpX= A+B+x
AmX= A-x
AmC= A-C

%% 例2-37
A = [0 3 3;1 1 0;-1 2 3];
E = eye(3);
R=2*A+3*E      %矩阵的数乘

%% 例2-38
A = [2 1 4 0;1 -1 3 4];
B = [1 3 1;0 -1 2;1 -3 1;4 0 -2];
R1= A*B
R2= B*A       % 由于不满足矩阵的乘法条件，故BA无法计算

%% 例2-39
A = [1 2;1 3];
B = [1 0;1 2];
R1=A\B
R2=A/B

%% 例2-40
A=[8,1,6;3,5,7;4,9,2];
[U,S,V]=svd(A)        %矩阵的奇异值分解，A=U*S*V’

%% 例2-41
S1='go home',S2='朝闻道，夕死可矣',S3='go home. 朝闻道，夕死可矣'

%% 例2-42
Sa=['I love my teacher,	' 'I' ' love truths '	'more profoundly.']
Sb=char('a':2:'r')
Sc=char(linspace('e','t',10))

%% 例2-43
Sa=['I love my teacher,  ' 'I' ' love truths ' 'more profoundly.'];
length(Sa)
size(Sa)

%% 例2-44
S1='I am a boy.';
As1=abs(S1)
As2=double(S1)
char(As2)
setstr(As2)

%% 例2-45
S1='I am a boy';
S2='I am a boy.';
strcmp(S1,S2)
strcmp(S1,S1)

%% 例2-46
S='I believe that love is the greatest thing in the world.';
findstr(S,'love')

%% 例2-47
disp('两串比较的结果是：'),Result=strcmp(S1,S1),disp('若为1则说明两串完全相同，为0 则不同。')

%% 例2-48
S1='路修远以多艰兮，';
S2='腾众车使径侍。';
S3='路不周以左转兮，';
S4='指西海以为期!';
S=[S1;S2,' ';S3;S4,' ']  %此法要求每行字符数相同，不够时要补齐空格
S=[S1;S2,' ';S3;S4]  %每行字符数不同时，系统提示出错

%% 例2-49
S1a='I''m boy,'; S1b=' who are you?';   %注意串中有单引号时的处理方法
S2='Are you boy too?';
S3='Then there''s a pair of us.';           %注意串中有单引号时的处理方法
SS1=char([S1a,S1b],S2,S3)
SS2=strvcat(strcat(S1a,S1b),S2,S3)
SS3=str2mat(strcat(S1a,S1b),S2,S3)

%% 例2-50
clear,clc
y1='exp(x)'                        %直接创建符号函数
equ='a*x^2+b*x+c=0'                %直接创建符号方程
syms x y                            %建立符号变量x、y
y2=x^2+y^2                        %生成符号表达式

%% 例2-51
syms aa bb a b
A=sym([aa,bb;1,a+2*b])
B=sym([a,b,0,0;1,a+2*b,1,2;4,5,0,0])
inv(A)     %符号矩阵的逆
rank(A)     %符号矩阵的秩
triu(A)     %符号矩阵的上三角
tril(A)     %符号矩阵的下三角

%% 例2-52
syms t x y                                %定义符号变量
f1=sin(2*x);
df1=diff(f1)                            %对函数f1中变量x求导
f2=x^2+y^2;
df2=diff(f2,x)                            %对函数f2中变量x求偏导
f3=x*sin(x*t);
int1=int(f3,x)                            %求函数f3的不定积分
int2=int(f3,x,0,pi/2)                        %求f3在[0,pi/2]区间上的定积分

%% 例2-53
5>=4
x=rand(1,4)
y=rand(1,4)
x>y

%% 例2-54
x=rand(1,3)
y=x>0.5
m=x<0.96
y&m
y|m
~y

%% 例2-55
x=0
x~=0&&(1/x>2)
x~=0&(1/x>2)

%% 例2-56
m=8;n=2;
mm=bitxor(m,n);
dec2bin(m)
dec2bin(n)
dec2bin(mm)

%% 例2-57
A=[0 0 3;0 3 3];
B=[0 -2 0;1 -2 0];
C=xor(A,B)
D=any(A)
E=all(A)

%% 例2-58
clear,clc
x1=-1+2i                    %直接赋值
x2=sqrt(2)*exp(i*pi/4)
syms a b real
x3=a+b*i                    %构造符号函数
subs(x3,{a,b},{-1,2})       %使用subs函数对实部虚部赋值

syms r theta real
x4=r*exp(theta*i);
subs(x4,{r,theta},{sqrt(20),pi/8})

%% 例2-59
clear,clc
A=[-1+20i,-3+40i;1-20i,30-4i]     %复数元素
real(A)     %矩阵A的实部
imag(A)     %矩阵A虚部矩阵

B=real(A);
C=imag(A);
D=B+C*i      %由矩阵A的实部和虚部构造复向量矩阵

%% 例2-60
clear,clc
im = imread('cameraman.tif');
imshow(im)
im1=im2double(im);
imshow(im)

%% 例2-61
clear,clc
a = '2'
b=double(a)
b1=str2num(a)
c=2*a
d=2*b
d=2*b1

%% 结束