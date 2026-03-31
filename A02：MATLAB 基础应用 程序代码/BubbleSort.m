function s=BubbleSort(x) 
% 冒泡排序,x为待排序数组 
n=length(x); 
for i=1:n-1                    % 最多做n-1趟排序
    flag=0;                 % flag为交换标志,本趟排序开始前,交换标志应为假
    for j=1:n-i             % 每次从前向后扫描,j从1到 n-i
        if x(j)>x(j+1)         % 如果前项大于后项则进行交换
            t=x(j+1);
            x(j+1)=x(j); 
            x(j)=t; 
            flag=1;         % 当发生了交换,将交换标志置为真
        end 
    end 
    if (~flag)                 % 若本趟排序未发生交换, 则提前终止程序
        break; 
    end 
end 
s=x;
