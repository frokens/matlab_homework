% 程序为判断2000年至2010年10年间的闰年年份
% 本程序没有输入/输出变量
% 函数的调用格式为leapyear，输出结果为2000年至2010年10年间的闰年年份
function  leapyear         % 定义函数leapyear
for year=2000：2010      % 定义循环区 
    sign=1;    
    a = rem(year,100);    % 求year除以100后的剩余数
    b = rem(year,4);      % 求year除以4后的剩余数
    c = rem(year,400);    % 求year除以400后的剩余数
    if a =0              % 以下根据a、b、c是否为0对标志变量sign进行处理
        signsign=sign-1;
    end
    if b=0    
        signsign=sign+1;
    end
    if c=0   
        signsign=sign+1;
    end
    if sign=1   
        fprintf('%4d \n',year)
    end
end
