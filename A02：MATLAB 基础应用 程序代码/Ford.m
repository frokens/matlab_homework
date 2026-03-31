function [w,v]=Ford(W,s,t)
% W为图的带权邻接矩阵,s为发点,t为终点
% 返回值w为最短路的权值之和,v为最短路线上的顶点下标
n=length(W);
d(:,1)=(W(s,:))';          % 求d(vs,vj)=min{d(vs,vi)+wij} 的解, 用d存放
% d(t)(v1,vj), 赋初值为W的第s行,以列存放
j=1;
while j
    for i=1:n
        b(i)=min(W(:,i)+d(:,j));
    end
    j=j+1;
    d=[d,b'];
    if d(:,j)==d(:,j-1)   % 若找到最短路, 跳出循环
        break ;
    end
end
w=d(t,j);                % 记录最短路的权值之和
v=t;                     % 用数组v存放最短路上的顶点,终点为t
while v(1)~=s
    for i=n:-1:1
        if i~=t&W(i,t)+d(i,j)==d(t,j)
            break;
        end
    end
    v=[i,v];
    t=i;
end
