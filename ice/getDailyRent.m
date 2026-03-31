% getDailyRent.m
% 根据 V0 返回日租金 f(V0)
% 基于 [cite: 602, 682]

function rent = getDailyRent(V0)
    if abs(V0 - 5e6) < 1e6
        rent = 4.0;
    elseif abs(V0 - 1e7) < 1e6
        rent = 6.2;
    elseif abs(V0 - 1e8) < 1e6
        rent = 8.0;
    else
        rent = 0; % V0 不匹配
    end
end