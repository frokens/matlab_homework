clear;clc;

x1 = 1;
y1 = 2;
x2 = 3;
y2 = 4;
f1 = @(x, y) 1;
f2 = @(x, y) x;
f3 = @(x, y) x^2;

realI1 = 2*sqrt(2);
realI2 = 4*sqrt(2);
realI3 = 26/3*sqrt(2);

I1 = gauss_3_point(f1, x1, y1, x2, y2);
I2 = gauss_3_point(f2, x1, y1, x2, y2);
I3 = gauss_3_point(f3, x1, y1, x2, y2);

fprintf('3点高斯积分 ∫f1(x,y)ds = %.10f\n', I1);
fprintf('误差 = %.10f\n', abs(I1 - realI1));
fprintf('3点高斯积分 ∫f2(x,y)ds = %.10f\n', I2);
fprintf('误差 = %.10f\n', abs(I2 - realI2));
fprintf('3点高斯积分 ∫f3(x,y)ds = %.10f\n', I3);
fprintf('误差 = %.10f\n', abs(I3 - realI3));

I1 = gauss_5_point(f1, x1, y1, x2, y2);
I2 = gauss_5_point(f2, x1, y1, x2, y2);
I3 = gauss_5_point(f3, x1, y1, x2, y2);

fprintf('5点高斯积分 ∫f1(x,y)ds = %.10f\n', I1);
fprintf('误差 = %.10f\n', abs(I1 - realI1));    
fprintf('5点高斯积分 ∫f2(x,y)ds = %.10f\n', I2);
fprintf('误差 = %.10f\n', abs(I2 - realI2));
fprintf('5点高斯积分 ∫f3(x,y)ds = %.10f\n', I3);
fprintf('误差 = %.10f\n', abs(I3 - realI3));