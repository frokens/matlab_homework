function [w,E]=MinTree(A)
% 避圈法求最小生成树
% A为图的赋权邻接矩阵
% w记录最小树的权值之和,E记录最小树上的边
n=size(A,1);
for i=1:n
    A(i,i)=inf;
end
s1=[];s2=[]; % s1,s2记录一条边上的两个顶点
w=0; k=1; % k记录顶点数
T=A+inf;
T(1,:)=A(1,:);
A(:,1)=inf;
while k<n
    [p1,q1]=min(T); % q1记录行下标
    [p2,q2]=min(p1);
    i=q1(q2);
    s1=[s1,i];s2=[s2,q2];
    w=w+p; k=k+1;
    A(:,q2)=inf; % 若此顶点已被连接，则切断此顶点的入口
    T(q2,:)=A(q2,:); % 在T中并入此顶点的出口
    T(:,q2)=inf;
end
E=[s1;s2]; % E记录最小树上的边
