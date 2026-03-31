function s=Glfx(x0,x) % x0(行向量)为因子,x为因素集
[m,n]=size(x);
B=[x0;x];
k=m+1; % k为B的行数
c=B(:,1); % 对序列进行无量纲化处理
for j=1:n
    B(;,j)=B(:,j)./c;
end
for i=2:k % 求参考序列对各比较序列的绝对差
    B(i,:)=abs(B(i,:)-B(1,:));
end
A=B(2:k,:); % 求关联系数
a=min(min(A));
b=max(max(A));
for i=1:m
    for j=1:n
        r1(i,j)=r1(i,j)*(a+0.5*b)/(A(i,j)+0.5*b);
    end
end
s=1/n*(r1*ones(m,1)); % 比较序列对参考序列x0的灰关联度
