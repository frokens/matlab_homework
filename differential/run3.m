clc;clear;
h1 = 0.05;
h2 = 0.01;
h3 = 0.05;
f490 = log(4.9);f495 = log(4.95);
f499 = log(4.99);f500 = log(5);
f501 = log(5.01);f505 = log(5.05);
f510 = log(5.1);

a = d2_h2(f495,f500,f505,h1);
b = d2_h2(f499,f500,f501,h2);
c = d2_h4(f490,f495,f500,f505,f510,h3);
acc = -1/25;
fprintf("a = %.8f, epsilong = %.8f\n", a,a-acc);
fprintf("b = %.8f, epsilong = %.8f\n", b,b-acc);
fprintf("c = %.8f, epsilong = %.8f\n", c,c-acc);
