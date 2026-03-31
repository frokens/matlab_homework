function [d,path]=ShortPath(A,s,t)
% Dijkstra最短路算法实现,A为图的赋权邻接矩阵
% 当输入参数含有s和t时，求s到t的最短路
% 当输入参数只有s时，求s到其它顶点的最短路
% 返回值d为最短路权值，path为最短路径
if nargin==2
    flag=0;
elseif nargin==3
    flag=1;
end
n=length(A);
for i=1:n
    A(i,i)=inf;
end
V=zeros(1,n);                   % 存储lamda(由来边)标号值
D=zeros(1,n);                   % 用D记录权值
T=A+inf;                        % T为标号矩阵
T(s,:)=A(s,:);                  % 先给起点标号
A(:,s)=inf;                     % 关闭进入起点的边
for k=1:n-1
    [p,q]=min(T);               % p记录各列最小值，q为对应的行下标
    q1=q;                       % 用q1保留行下标
    [p,q]=min(p);               % 求最小权值及其列下标
    V(q)=q1(q);                 % 求该顶点lamda值
    if flag&q==t
        d=p;                    % 求最短路权值
        break;
    else                        % 修改T标号：
        D(q)=p;                 % 求最短路权值
        A(:,q)=inf;             % 将A中第q列的值改为inf
        T(q,:)=A(q,:)+p;        % 同时修改从顶点q出去的边上的权值
        T(:,q)=inf;             % 顶点q点已完成标号，将进入q的边关闭
    end
end
if flag                        % 输入参数含有s和t，求s到t的最短路
    path=t;                    % 逆向搜索路径
    while path(1)~=s
        path=[V(t),path];
        t=V(t);
    end
else                          % 输入参数只有s，求s到其它顶点的最短路
    for i=1:n
        if i~=s
            path0=i;v0=i;     % 逆向搜索路径
            while path0(1)~=s
                path0=[V(i),path0];
                i=V(i);
            end
            d=D; path(v0)={path0};    % 将路径信息存放在元胞数组中
            % 在命令行窗口显示权值和路径
            disp([int2str(s),'->',int2str(v0),' d=', int2str(D(v0)),' path= ',int2str(path0)]);
        end
    end
end
