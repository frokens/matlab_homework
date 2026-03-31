function [w,lam,CR]=ccfx(A)
% A为成对比较矩阵,返回值w为近似特征向量,
% lam为近似最大特征值maxλ,CR为一致性比率
n=length(A(:,1));
a=sum(A);
B=A;              % 用B代替A做计算
for j=1:n         % 将A的列向量归一化
    B(:,j)=B(:,j)./a(j);
end
s=B(:,1);
for j=2:n
    s=s+B(:,j);
end
c=sum(s);        % 和法计算近似最大特征值maxλ
w=s./c;
d=A*w;
lam=1/n*sum((d./w));
CI=(lam-n)/(n-1);     % 一致性指标
RI=[0,0,0.58,0.90,1.12,1.24,1.32,1.41,1.45,1.49,1.51];
% RI为随机一致性指标
CR=CI/RI(n);          % 求一致性比率
if CR>0.1
    disp('没有通过一致性检验');
else
    disp('通过一致性检验');
end
