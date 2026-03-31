function F = mainfun (n)
A = 1; w = 2; phi = pi/2;
signal = createsig(A,w,phi);
F = signal.^n;
end
% ---------子函数---------
function signal = createsig(A,w,phi)
x = 0: pi/3 : pi*2;
signal = A * sin(w*x+phi);
end