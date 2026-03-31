function [s,t]=huiseyc(x,m)
% x为待预测变量的原值,为其预测m个值
[m1,n]=size(x);
if m1~=1         % 若x为列向量,则将其变为行向量放入x0
    x0=x';
else
    x0=x;
end
n=length(x0);
c=min(x0);
if c<0            % 若x0中有小于0的数,则作平移,使每个数字都大于0
    x0=x0-c+1;
end
x1=(cumsum(x0))'; % x1为x0的1次累加生成序列,即AGO
for k=2:n
    r(k-1)=x0(k)/x1(k-1);
end
rho=r,            % 光滑性检验
for k=2:n
    z1(k-1)=0.5*x1(k)+0.5*x1(k-1);
end
B=[-z1',ones(n-1,1)];
YN=(x0(2:n))';
a=(inv(B'*B))*B'*YN;
y1(1)=x0(1);
for k=2:n+m       % 预测m个值
    y1(k)=(x0(1)-a(2)/a(1))*exp(-a(1)*(k-1))+a(2)/a(1);
end
y(1)=y1(1);
for k=2:n+m
    y(k)=y1(k)-y1(k-1); % 还原
end
if c<0
    y=y+c-1;
end
y;
e1=x0-y(1:n);
e=e1(2:n),        % e为残差
for k=2:n
    dd(k-1)=abs(e(k-1))/x0(k);
end
dd;
d=1/(n-1)*sum(dd);
f=1/(n-1)*abs(sum(e));
s=y;
t=e;
