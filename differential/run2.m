clc;clear;
h1 = 0.05;
h2 = 0.01;
h3 = 0.05;
f090 = cos(0.9);f095 = cos(0.95);
f099 = cos(0.99);f100 = cos(1);
f101 = cos(1.01);f105 = cos(1.05);
f110 = cos(1.1);

a = d2_h2(f095,f100,f105,h1);
b = d2_h2(f099,f100,f101,h2);
c = d2_h4(f090,f095,f100,f105,f110,h3);
acc = -cos(1);
fprintf("a = %.8f, epsilong = %.8f\n", a,a-acc);
fprintf("b = %.8f, epsilong = %.8f\n", b,b-acc);
fprintf("c = %.8f, epsilong = %.8f\n", c,c-acc);
