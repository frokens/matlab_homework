%%
%% 例4-1
clear,clc
X = linspace(0,2*pi,25)';
Y = (cos(2*X));
stem(X,Y,'LineStyle','-.','MarkerFaceColor','red','MarkerEdgeColor','green')

%% 例4-2
clear,clc
x = 0:25;
y = [exp(-.04*x).*cos(x);exp(.04*x).*cos(x)]';
h = stem(x,y);
set(h(1),'MarkerFaceColor','blue')
set(h(2),'MarkerFaceColor','red','Marker','square')

%% 例4-3
clear,clc
n=0:10;                    % 产生一组10个自变量函数Xn
y=1./abs(n-6);               % 计算相应点的函数值Yn
plot(n,y,'r*','MarkerSize',15)    % 用尺寸15的红星号标出函数点
grid on                     % 画出坐标方格

%% 例4-4
clear,clc
a=0.03; b=0.8;
t = 0:1:60;
y = exp(-a*t).*sin(b*t) ;
plot(t,y)
title('茎图')

figure,stem(t,y)      %利用二维的茎图函数stem ( t, y )绘制
xlabel('Time'),ylabel('stem'),title('茎图')

%% 例4-5
clear,clc
t1=(0:13)/13*pi;        % 自变量取13个点
y1=sin(t1).*sin(7*t1);    % 计算函数值
t2=(0:40)/40*pi;        % 自变量取51个点
y2=sin(t2).*sin(7*t2);
subplot(2,2,1);          % 在子图1上画图
plot(t1,y1,'r.');          % 用红色的点显示
axis([0,pi,-1,1]); title('子图1');       % 定义坐标大小，显示子图标题
subplot(2,2,2);          % 子图2用红色的点显示
plot(t2,y2,'r.');
axis([0,pi,-1,1]); title('子图2')
subplot(2,2,3);          % 子图3用直线连接数据点和红色的点显示
plot(t1,y1,t1,y1,'r.')
axis([0,pi,-1,1]); title('子图3')
subplot(2,2,4);          % 子图4用直线连接数据点
plot(t2,y2);
axis([0,pi,-1,1]); title('子图4')

%% 例4-6
clear,clc
x8= linspace(0,2*pi,8);     %在0到2π间，等分取8个点
y8 =2* sin(x8);           %计算x的正弦函数值
figure(1),plot(x8,y8,'b.-');              %进行二维平面描点作图
title('8个点绘图')

x40= linspace(0,2*pi,40);     %在0到2π间，等分取40个点
y40 =2* sin(x40);             %计算x的正弦函数值
figure(2),plot(x40,y40,'b.-');              %进行二维平面描点作图
title('40个点绘图')

x80 = linspace(0,2*pi,80);     %在0到2π间，等分取80个点
y80 = 2*sin(x80);              %计算x的正弦函数值
figure(3),plot(x80,y80,'b.-');               %进行二维平面描点作图
title('80个点绘图')

%% 例4-7
clear,clc
t=(0:pi/8:2*pi)';       % 横坐标列向量
k=0.2:0.1:1;          %9个幅值
Y=sin(t)*k;          % 9条函数值矩阵
plot(t,Y)
title('函数值曲线')

%% 例4-8
clear,clc
t=(0:pi/100:3*pi)';
y1=sin(t)*[1,-1];
y2=sin(t).*sin(7*t);
t3=pi*(0:7)/7;
y3=sin(t3).*sin(7*t3);
plot(t,y1,'r:',t,y2,'b',t3,y3,'b*')
axis([0,2*pi,-1,1])
title('连续调制波形及其包络线')

%% 例4-9
clear,clc
t=linspace(0,2*pi,100)';
X=[cos(t),cos(2*t),cos(3*t)]+i*sin(t)*[1,1,1];
plot(X),axis square;
legend('1','2','3')

%% 例4-10
clear,clc
th=[0:pi/50:2*pi]';
a =[0.5:.5:4.5];
X =cos(th)*a;
Y =sin(th)*sqrt(23-a.^2);
plot(X,Y)
axis('equal'),xlabel('x'),ylabel('y')
title('椭圆图形')

%% 例4-11
clear,clc
t=0:2*pi/97:2*pi;
x=1.13*cos(t);
y=3.23*sin(t);                   %椭圆
subplot(2,3,1),
plot(x,y),grid on;                 % 子图3
axis normal,title('normal');
subplot(2,3,2),
plot(x,y),grid on;                 % 子图2
axis equal,title('equal')
subplot(2,3,3)
plot(x,y),grid on;                 % 子图3
axis square,title('Square')
subplot(2,3,4)
plot(x,y),grid on                  % 子图4
axis image,box off,title('Image and Box off')
subplot(2,3,5),
plot(x,y),grid on                   % 子图5
axis image fill,box off,title('Image Fill')
subplot(2,3,6)
plot(x,y),grid on;                  % 子图3
axis tight,box off,title('Tight')

%% 例4-12
clear,clc
x=0:0.03:3*pi;
y=sin(x);
plot(x,y)
axis([0 3*pi -2 2]) ,title('正弦波图形')

%% 例4-13
clear,clc;
x = linspace(-3*pi,3*pi);
y1 = sin(x);
y2 = cos(x);
figure
h = plot(x,y1,x,y2);
box on

%% 例4-14
clear,clc
x=0:0.02:3*pi;
y1=2*sin(x);
y2=cos(x);
plot(x,y1,x,y2, '--')
grid on;
xlabel ('弧度值'),ylabel ('函数值')
title('不同幅度的正弦与余弦曲线')

text(0.4,0.8, '正弦曲线', 'sc')
text(0.7,0.8, '余弦曲线', 'sc')

%% 例4-15
clear,clc
t = 0 : 700;
hold on;
plot ( t, 0.35 * exp ( -0.005 * t ) );
text (300,0.35*exp(-0.005*300),'\bullet \leftarrow \fontname {times} 0.05 at t = 300','FontSize',14)
hold off ;

%% 例4-16
clear,clc
x = linspace ( 0, 2 * pi, 60 ) ;
a = sin ( x ) ;
b = cos ( x );
hold on
stem_handles=stem(x,a+b);
plot_handles=plot(x,a,'-r',x,b,'-g');
xlabel('时间' )
ylabel('量级' )
title('两函数的线性组合')
legend_handles = [stem_handles;plot_handles];
legend (legend_handles,'a+b','a=sin(x)','b=cos(x)')

%% 例4-17
clear,clc
x = 0:0.3:15;
b = bar(rand(10,5),'stacked'); colormap(summer); hold on
x=plot(1:10,5*rand(10,1),'marker','square','markersize',12,'markeredgecolor','y',...
    'markerfacecolor',[.6 0 .6], 'linestyle', '-','color','r', 'linewidth',2);
hold off
legend([b,x],'Carrots','Peas','Peppers','Green Beans', 'Cucumbers','Eggplant')

b = bar(rand(10,5),'stacked');
colormap(summer);
hold on
x=plot(1:10,5*rand(10,1),'marker','square','markersize',12, 'markeredgecolor','y',...
    'markerfacecolor',[.6 0 .6], 'linestyle','-', 'color','r','linewidth',2);
hold off
legend([b,x],'Carrots','Peas','Peppers','Green Beans','Cucumbers','Eggplant')

%% 例4-18
clear,clc
x=-1:0.01:1;
y=-1.*x.*x;
plot(x,y,'-','LineWidth',1)
XX=x;YY=y;
hold on
y=-2.*x.*x;
plot(x,y,'r-','LineWidth',1)
hold on
XX=[XX x(end:-1:1)];YY=[YY y(end:-1:1)];
patch(XX,YY,'r')
y=-4.*x.*x;
plot(x,y,'g--','LineWidth',1)
XX=x;YY=y;
hold on
y=-8.*x.*x;
plot(x,y,'k--','LineWidth',1)
XX=[XX x(end:-1:1)];YY=[YY y(end:-1:1)];
patch(XX,YY,'b')

%% 例4-19
clear,clc
x =-4:0.01:4;
subplot(2,2,1);
plot(x,sin(x));                  %画sin(x)
xlabel('x');ylabel('y');title('sin(x)')
subplot(2,2,2);
plot(x,cos(x));                  %画cos(x)
xlabel('x');ylabel('y');title('cos(x)');
subplot(2,2,3);
x = (-pi/2)+0.01:0.01:(pi/2)-0.01;
plot(x,tan(x));                   %画tan(x)
xlabel('x');ylabel('y');title('tan x');
subplot(2,2,4);
x = 0.01:0.01:pi-0.01;
plot(x,cot(x));                 %画cot(x)
xlabel('x');ylabel('y');title('cot x');

%% 例4-20
clear,clc
t=0:pi/10:3*pi;
[x,y]=meshgrid(t);
subplot(2,2,1)
plot(sin(t),cos(t)),axis equal
subplot(2,2,2)
z=sin(x)+2*cos(y);
plot(t,z),axis([0 2*pi -2 2])
subplot(2,2,3)
z=2*sin(x).*cos(y);
plot(t,z),axis([0 2*pi -1 1])
subplot(2,2,4)
z=(sin(x).^2)-(cos(y).^2);
plot(t,z),axis([0 2*pi -1 1])

%% 例4-21
ex4_21

%% 例4-22
clear,clc
t=0:0.4:40;
figure(1)
subplot(2,2,1);plot3(sin(t),cos(t),t);                 %画三维曲线
grid
text(0,0,0,'0');                     %在x=0,y=0,z=0 处标记”0”
title('三维空间');
xlabel('sin(t)'),ylabel('cos(t)'),zlabel('t');
subplot(2,2,2);plot(sin(t),t);
grid
title('x-z平面');                 %三维曲线在x-z 平面的投影
xlabel('sin(t)'),ylabel('t');
subplot(2,2,3);plot(cos(t),t);
grid
title('y-z平面');                 %三维曲线在y-z 平面的投影
xlabel('cos(t)'),ylabel('t');
subplot(2,2,4);plot(sin(t),cos(t));
title('x-y平面');                 %三维曲线在x-y 平面的投影
xlabel('sin(t)'),ylabel('cos(t)');
grid

%% 例4-23
clear,clc
x=-5:0.1:5;
y=-5:0.1:5;
[X,Y]=meshgrid(x,y);       %将向量x,y指定的区域转化为矩阵X,Y
Z=sqrt(X.^2+Y.^2);         %产生函数值Z
mesh(X,Y,Z)

%% 例4-24
clear,clc
t=0:pi/100:7*pi;
x=2*sin(t);
y=3*cos(t);
z=t;
plot3(x,y,z)


%% 例4-25
clear,clc
[X,Y]=meshgrid([-4:0.1:4]);
Z=3*X.*(-X.^3-2*Y.^2);
plot3(X,Y,Z,'b')


%% 例4-26
clear,clc
figure
[X,Y,Z]=sphere(40);             %计算球体的三维坐标
surf (X,Y,Z);                 %绘制球体的三维图形
xlabel('x'),ylabel('y'),zlabel('z');
title(' shading faceted ');


%% 例4-27
clear,clc
x=-7:0.4:7;
y=x;
[X,Y]=meshgrid(x,y);
R=sqrt(X.^2+Y.^2)+eps;
Z=cos(R)./R;
subplot(1,2,1),mesh(X,Y,Z)
hidden on,grid on
title('hidden on')
axis([-10 10 -10 10 -1 1])
subplot(1,2,2),mesh(X,Y,Z)
hidden off,grid on
title('hidden off')
axis([-10 10 -10 10 -1 1])


%% 例4-28
clear,clc
x=[100 100 100 100 200 200 200 200 300 300 300 300 400 400 400 400];
y=[100 200 300 400 100 200 300 400 100 200 300 400 100 200 300 400];
z=[536 597 524 378 598 612 530 378 580 574 498 312 562 526 452 234];
xi=100:10:400;
yi=100:10:400;
[X,Y]=meshgrid(xi,yi);
H=griddata(x,y,z,X,Y,'cubic');
surf(X,Y,H);
view(-112,26);
hold on;
maxh=vpa(max(max(H)),6)
[r,c]=find(H>=single(maxh));
stem3(X(r,c),Y(r,c),maxh,'fill')
title('高度曲面')


%% 例4-29
clear,clc
x = -4:0.4:4;
bar(x,exp(-x.*x));title('条形图')


%% 例4-30
clear,clc
x = 0:0.05:4;
y = 2*(x.^0.3).*exp(-x);
stem(x,y),title('针状图')

%% 例4-31
% 产生静态螺旋线
clear,clc
a=0:0.2:10*pi;
figure(1)
h=plot3(a.*cos(a),a.*sin(a),2.*a,'b','linewidth',2);
axis([-50,50,-50,50,0,150]);
grid on
set(h,'markersize',22);
title('静态螺旋线');

%产生动态螺旋线
t=0:0.2:8*pi;
i=1;
figure(2)
h=plot3(sin(t(i)),cos(t(i)),t(i),'*');
grid on
axis([-1 1 -1 1 0 30])
for i=2:length(t)
    set(h,'xdata',sin(t(i)),'ydata',cos(t(i)),'zdata',t(i));
    drawnow
    pause(0.01)
end
title('动态螺旋线图像');



%% 例4-32
clear,clc
Z=[15,35,10; 20,10,30]
subplot(2,2,1)
h1=bar3(Z,'detached')
set(h1,'FaceColor','W')
title('分离式直方图')
subplot(2,2,2)
h2=bar3(Z,'grouped')
set(h2,'FaceColor','W')
title('分组式直方图')
subplot(2,2,3)
h3=bar3(Z,'stacked')
set(h3,'FaceColor','W')
title('叠加式直方图')
subplot(2,2,4)
h4=bar3h(Z)
set(h4,'FaceColor','W')
title('水平放置直方图')

%% 例4-33
clear,clc
x=-4:0.3:4;
y=x;
[X,Y]=meshgrid(x,y);
Z=2*(1-X).^2.*exp(-(X.^2)-(Y+1).^2)-8*(X/6-X.^3-Y.^5).*exp(-X.^2-Y.^2)-1/4*exp(-(X+1).^2-Y.^2);
subplot(1,2,1)
mesh(X,Y,Z)
xlabel('x'),ylabel('y'),zlabel('Z')
title('Peaks函数图形')
subplot(1,2,2)
[c,h]=contour3(x,y,Z);
clabel(c,h)
xlabel('x'),ylabel('y'),zlabel('z')
title('Peaks函数的三维等高线')


%% 