function compare_sqp_methods()
% COMPARE_SQP_METHODS - 对比 MATLAB 官方 SQP 和自定义 SQP 求解器
%
%   该脚本对飞行避障问题分别使用两种求解器，并对比：
%       1. 求解时间
%       2. 目标函数值
%       3. 迭代次数
%       4. 函数评估次数
%       5. 解的质量（调整角度）
%
% =========================================================================

    clc; clear; close all;
    
    fprintf('\n');
    fprintf('╔═══════════════════════════════════════════════════════════════╗\n');
    fprintf('║     飞行避障优化 - SQP 求解器性能对比                        ║\n');
    fprintf('╚═══════════════════════════════════════════════════════════════╝\n');
    fprintf('\n');

    %% 1. 运行 MATLAB 官方 fmincon (SQP)
    fprintf('【方法 1】MATLAB 官方 fmincon (SQP)\n');
    fprintf('═══════════════════════════════════════════════════════════════\n');
    
    [delta_matlab, fval_matlab, exitflag_matlab, output_matlab, time_matlab] = ...
        flight_solution(false);
    
    %% 2. 运行自定义 SQP 求解器
    fprintf('\n\n');
    fprintf('【方法 2】自定义 SQP 求解器 (BFGS + L1-Merit)\n');
    fprintf('═══════════════════════════════════════════════════════════════\n');
    
    [delta_custom, fval_custom, exitflag_custom, output_custom, time_custom] = ...
        flight_solution(true);
    
    %% 3. 对比分析
    fprintf('\n\n');
    fprintf('╔═══════════════════════════════════════════════════════════════╗\n');
    fprintf('║                      性能对比总结                             ║\n');
    fprintf('╚═══════════════════════════════════════════════════════════════╝\n');
    fprintf('\n');
    
    % 创建对比表格
    fprintf('┌───────────────────────────┬─────────────────┬─────────────────┐\n');
    fprintf('│       指标                │  MATLAB fmincon │  自定义 SQP     │\n');
    fprintf('├───────────────────────────┼─────────────────┼─────────────────┤\n');
    
    % 1. 求解时间
    fprintf('│ 求解时间 (秒)             │  %13.6f  │  %13.6f  │\n', ...
        time_matlab, time_custom);
    
    % 2. 目标函数值
    fprintf('│ 目标函数值                │  %13.6e  │  %13.6e  │\n', ...
        fval_matlab, fval_custom);
    
    % 3. 迭代次数
    iter_matlab = get_iterations(output_matlab);
    iter_custom = get_iterations(output_custom);
    fprintf('│ 迭代次数                  │  %13d  │  %13d  │\n', ...
        iter_matlab, iter_custom);
    
    % 4. 函数评估次数
    funcCount_matlab = get_funcCount(output_matlab);
    funcCount_custom = get_funcCount(output_custom);
    fprintf('│ 函数评估次数              │  %13d  │  %13d  │\n', ...
        funcCount_matlab, funcCount_custom);
    
    % 5. 退出标志
    fprintf('│ 退出标志                  │  %13d  │  %13d  │\n', ...
        exitflag_matlab, exitflag_custom);
    
    fprintf('└───────────────────────────┴─────────────────┴─────────────────┘\n');
    
    %% 4. 解的差异分析
    fprintf('\n');
    fprintf('┌───────────────────────────────────────────────────────────────┐\n');
    fprintf('│                      解的差异分析                             │\n');
    fprintf('└───────────────────────────────────────────────────────────────┘\n');
    fprintf('\n');
    
    delta_diff = delta_matlab - delta_custom;
    delta_deg_diff = rad2deg(delta_diff);
    
    fprintf('各飞机角度调整量差异 (度):\n');
    fprintf('  飞机ID │ MATLAB  │  自定义  │  差异    \n');
    fprintf('─────────┼─────────┼──────────┼──────────\n');
    for i = 1:length(delta_matlab)
        fprintf('    %d    │ %7.4f │ %8.4f │ %8.4f\n', ...
            i, rad2deg(delta_matlab(i)), rad2deg(delta_custom(i)), delta_deg_diff(i));
    end
    fprintf('\n');
    
    % 统计指标
    fprintf('差异统计:\n');
    fprintf('  最大绝对差异: %.6f 度\n', max(abs(delta_deg_diff)));
    fprintf('  均方根差异:   %.6f 度\n', sqrt(mean(delta_deg_diff.^2)));
    fprintf('  L2 范数差异:  %.6e\n', norm(delta_diff));
    
    %% 5. 性能评价
    fprintf('\n');
    fprintf('┌───────────────────────────────────────────────────────────────┐\n');
    fprintf('│                      性能评价                                 │\n');
    fprintf('└───────────────────────────────────────────────────────────────┘\n');
    fprintf('\n');
    
    % 速度对比
    speedup = time_matlab / time_custom;
    if speedup > 1
        fprintf('自定义求解器速度优势: %.2fx 倍于 MATLAB fmincon\n', speedup);
    else
        fprintf('MATLAB fmincon 速度优势: %.2fx 倍于自定义求解器\n', 1/speedup);
    end
    
    % 精度对比
    obj_diff = abs(fval_matlab - fval_custom);
    obj_rel_diff = obj_diff / max(abs(fval_matlab), 1e-10);
    fprintf('目标函数值相对差异: %.4e\n', obj_rel_diff);
    
    if obj_rel_diff < 1e-4
        fprintf('两种方法得到的解质量基本一致\n');
    elseif obj_rel_diff < 1e-2
        fprintf('两种方法得到的解有轻微差异\n');
    else
        fprintf('两种方法得到的解差异较大\n');
    end
    
    % 收敛性对比
    fprintf('\n收敛性:\n');
    if exitflag_matlab > 0
        fprintf('  ✓ MATLAB fmincon 成功收敛\n');
    else
        fprintf('  ✗ MATLAB fmincon 未能收敛\n');
    end
    
    if exitflag_custom > 0
        fprintf('  ✓ 自定义 SQP 成功收敛\n');
    else
        fprintf('  ✗ 自定义 SQP 未能收敛\n');
    end
    
    fprintf('\n');
    fprintf('═══════════════════════════════════════════════════════════════\n');
    fprintf('对比分析完成\n');
    fprintf('═══════════════════════════════════════════════════════════════\n');
    fprintf('\n');

end

%% =========================================================================
%  辅助函数
% =========================================================================

function iter = get_iterations(output)
    if isfield(output, 'iterations')
        iter = output.iterations;
    else
        iter = 0;
    end
end

function count = get_funcCount(output)
    if isfield(output, 'funcCount')
        count = output.funcCount;
    elseif isfield(output, 'funccount')
        count = output.funccount;
    else
        count = 0;
    end
end
