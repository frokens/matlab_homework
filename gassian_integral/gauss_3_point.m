function I = gauss_3_point(f, x1, y1, x2, y2)
    % 3 点高斯积分公式的权重和节点
    weights = [5/9, 8/9, 5/9];
    nodes = [-sqrt(3/5), 0, sqrt(3/5)];
    
    % 计算直线 AB 的长度
    L = sqrt((x2 - x1)^2 + (y2 - y1)^2);
    
    % 计算积分
    I = 0;
    for i = 1:3
        % 计算变换后的 x 和 y
        t = (nodes(i) + 1) / 2;
        x = x1 + t * (x2 - x1);
        y = y1 + t * (y2 - y1);
        
        % 计算函数值并累加
        I = I + weights(i) * f(x, y) * L / 2;
    end
end