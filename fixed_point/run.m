clc;clear;
g = @fun1;  
p0 = 1.2;     
tol = 1e-12; 
N = 1000;    

[k, p, err, relerr, P] = fixpt(g, p0, tol, N);

disp(['迭代次数: ', num2str(k)]);
disp(['固定点: ', sprintf('%.12f', p)]);
disp(['误差: ', sprintf('%.13f', err)]);
disp(['相对误差：', sprintf('%.13f', relerr)]);
x = linspace(-0.75,1.55, 1000);
y = g(x);
plot(x,x,x,y);
grid on;
xlabel('x');
ylabel('y');
title('y = g(x) 与 y = x 的交点');
legend('y = x', 'y = g(x)');
hold on;
plot(p, p, 'ro');
hold off;

