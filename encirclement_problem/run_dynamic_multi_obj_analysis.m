%% 辅助函数：根据优先级顺序和速度生成/查找热启动文件名
function fname = get_warmstart_file(priority_order, speed_kmh)
    % priority_order: 1x3 数组，如 [1 2 3]
    % speed_kmh: 整数速度
    order_str = sprintf('%d%d%d', priority_order);
    fname = sprintf('results/feasible/feasible_%d_%s.mat', speed_kmh, order_str);
end

%% 辅助函数：按命名规则保存热启动文件
function save_warmstart_file(priority_order, speed_kmh, result)
    order_str = sprintf('%d%d%d', priority_order);
    fname = sprintf('results/feasible/feasible_%d_%s.mat', speed_kmh, order_str);
    if isfield(result, 'final_sol')
        final_sol = result.final_sol;
        save(fname, 'result', 'final_sol', '-v7.3');
    else
        save(fname, 'result', '-v7.3');
    end
end
%% 改进多目标优化 - 速度与优先级敏感性分析
clear; clc; warning off;

% === 参数设置 ===
crime_start_node = 32;   % 案发点 ID
filename = 'document//cumcm2011B附件2_全市六区交通网路和平台设置的数据表.xls';

% 速度范围设置 (km/h 转换为 m/min)
speed_kmh_range = 60:10:180;  % 60, 70, 80, ..., 180 km/h
speed_mmin_range = speed_kmh_range * 1000 / 60;  % 转换为 m/min

% 三种优先级顺序
priority_configs = {
    [1, 2, 3], '时间_警力_范围';   % 1. 时间优先
    [3, 2, 1], '范围_警力_时间';   % 2. 范围优先
    [2, 1, 3], '警力_时间_范围'    % 3. 警力优先
};

num_priorities = size(priority_configs, 1);
num_speeds = length(speed_kmh_range);
max_speed_kmh = max(speed_kmh_range);
fprintf('\n========================================\n');
fprintf('改进多目标优化敏感性分析\n');
fprintf('速度范围: %d - %d km/h\n', speed_kmh_range(1), speed_kmh_range(end));
fprintf('优先级方案数: %d\n', num_priorities);
fprintf('========================================\n\n');

%% 循环测试所有组合
all_results = cell(num_priorities, 1);

for p_idx = 1:num_priorities
    priority_order = priority_configs{p_idx, 1};
    priority_name = priority_configs{p_idx, 2};
    
    fprintf('\n>>> 优先级方案 %d/%d: %s <<<\n', p_idx, num_priorities, priority_name);
    fprintf('    优先级顺序: [%d, %d, %d]\n', priority_order(1), priority_order(2), priority_order(3));
    fprintf('    (%s -> %s -> %s)\n', ...
            get_obj_name(priority_order(1)), ...
            get_obj_name(priority_order(2)), ...
            get_obj_name(priority_order(3)));
    
    speed_results = cell(num_speeds, 1);
    
    for s_idx = 1:num_speeds
        suspect_speed = speed_mmin_range(s_idx);
        current_speed_kmh = speed_kmh_range(s_idx);
        
        fprintf('  [速度 %d/%d] %d km/h (%.1f m/min) ... ', ...
                s_idx, num_speeds, current_speed_kmh, suspect_speed);
        
        try
            % 智能热启动：查找对应优先级顺序和速度的热启动文件
            pre_warm_file = get_warmstart_file(priority_order, current_speed_kmh-10);
            warm_file = get_warmstart_file(priority_order, current_speed_kmh);
            use_warm = false;
            if exist(warm_file, 'file') 
                S = load(warm_file);
            elseif exist(pre_warm_file, 'file')
                S = load(pre_warm_file);
            e;lse
                S = struct();
            end

            if isfield(S, 'final_sol')
                init_sol = S.final_sol;
                use_warm = true;
            elseif isfield(S, 'sol')
                init_sol = S.sol;
                use_warm = true;
            else
                init_sol = struct();
            end

            if use_warm
                fprintf('【主控】热启动：已加载%s的final_sol用于初始点\n', warm_file);
                result = solve_dynamic_multi_obj_function(crime_start_node, suspect_speed, priority_order, filename, init_sol);
            else
                fprintf('【主控】未使用热启动\n');
                result = solve_dynamic_multi_obj_function(crime_start_node, suspect_speed, priority_order, filename);
                % 若无热启动文件，自动保存
                save_warmstart_file(priority_order, current_speed_kmh, result);
            end
            % 自动补全调度表字段
            if isfield(result, 'dispatch_log') && istable(result.dispatch_log)
                if ~ismember('平台名称', result.dispatch_log.Properties.VariableNames)
                    result.dispatch_log.('平台名称') = repmat({''}, height(result.dispatch_log), 1);
                end
                if ~ismember('封锁路口', result.dispatch_log.Properties.VariableNames)
                    result.dispatch_log.('封锁路口') = NaN(height(result.dispatch_log), 1);
                end
            end
            % 可行性分析
            try
                check_feasibility(result, filename);
                result.feasibility_status = '可行';
                result.feasibility_msg = '';
            catch ME2
                result.feasibility_status = '不可行';
                result.feasibility_msg = ME2.message;
                fprintf('  [可行性分析失败] %s\n', ME2.message);
            end
            speed_results{s_idx} = result;
            fprintf('完成 | 时间:%.2f min | 警力:%d 人 | 范围:%d 路口\n', ...
                    result.total_time, result.num_police, result.num_controlled);
            save_warmstart_file(priority_order, current_speed_kmh, result);
        catch ME
            fprintf('失败: %s\n', ME.message);
            % 保存失败信息
            result.speed_kmh = current_speed_kmh;
            result.speed_mmin = suspect_speed;
            result.priority_order = priority_order;
            result.total_time = NaN;
            result.num_police = NaN;
            result.num_controlled = NaN;
            result.control_ratio = NaN;
            result.dispatch_log = table();
            result.controlled_nodes = [];
            result.exitflag = -1;
            result.error_msg = ME.message;
            result.feasibility_status = '不可行';
            result.feasibility_msg = ME.message;
            speed_results{s_idx} = result;
        end
    end
    
    all_results{p_idx} = speed_results;
end

%% 导出结果到Excel
fprintf('\n>>> 开始导出结果到Excel...\n');


output_dir = fullfile('results', 'dynamic_multi_obj');
if ~exist(output_dir, 'dir'), mkdir(output_dir); end

for p_idx = 1:num_priorities
    priority_order = priority_configs{p_idx, 1};
    priority_name = priority_configs{p_idx, 2};
    speed_results = all_results{p_idx};
    output_file_p = fullfile(output_dir, sprintf('改进多目标_%s.xlsx', priority_name));
    fprintf('  处理优先级方案: %s\n', priority_name);
    Speed_kmh = [];
    Total_Time = [];
    Num_Police = [];
    Num_Controlled = [];
    Control_Ratio = [];
    Speed_Range = {};
    Speed_Range_Start = [];
    Speed_Range_End = [];
    merged_results = {};
    merged_idx = 1;
    for i = 1:length(speed_results)
        current = speed_results{i};
        if i > 1
            previous = speed_results{i-1};
            is_same = (abs(current.total_time - previous.total_time) < 1e-4) && ...
                      (current.num_police == previous.num_police) && ...
                      (current.num_controlled == previous.num_controlled) && ...
                      isequal(current.controlled_nodes, previous.controlled_nodes);
            if is_same
                Speed_Range_End(merged_idx-1) = current.speed_kmh;
                continue;
            end
        end
        Speed_kmh = [Speed_kmh; current.speed_kmh];
        Total_Time = [Total_Time; current.total_time];
        Num_Police = [Num_Police; current.num_police];
        Num_Controlled = [Num_Controlled; current.num_controlled];
        Control_Ratio = [Control_Ratio; current.control_ratio];
        Speed_Range_Start = [Speed_Range_Start; current.speed_kmh];
        Speed_Range_End = [Speed_Range_End; current.speed_kmh];
        merged_results{merged_idx} = current;
        merged_idx = merged_idx + 1;
    end
    for i = 1:length(Speed_Range_Start)
        if Speed_Range_Start(i) == Speed_Range_End(i)
            Speed_Range{i} = sprintf('%d', Speed_Range_Start(i));
        else
            Speed_Range{i} = sprintf('%d-%d', Speed_Range_Start(i), Speed_Range_End(i));
        end
    end
    Priority_Order_Str = repmat({sprintf('[%d,%d,%d]', priority_order(1), priority_order(2), priority_order(3))}, ...
                                length(Speed_kmh), 1);
    Feasibility_Status = cell(length(merged_results),1);
    Feasibility_Msg = cell(length(merged_results),1);
    for i = 1:length(merged_results)
        Feasibility_Status{i} = merged_results{i}.feasibility_status;
        Feasibility_Msg{i} = merged_results{i}.feasibility_msg;
    end
    summary_table_export = table(Priority_Order_Str, Speed_Range', Speed_kmh, Total_Time, Num_Police, ...
                          Num_Controlled, Control_Ratio, Feasibility_Status, Feasibility_Msg, ...
        'VariableNames', {'优先级顺序', '速度范围_kmh', '起始速度_kmh', '围捕总时间_min', ...
                          '出动警力数', '活动路口数', '活动范围占比_%', '可行性', '可行性说明'});
    writetable(summary_table_export, output_file_p, 'Sheet', '汇总结果');
    for i = 1:length(merged_results)
        result = merged_results{i};
        speed_label = strrep(Speed_Range{i}, '-', '_');
        sheet_name_dispatch = sprintf('%s_kmh_调度详细表', speed_label);
        if ~isempty(result.dispatch_log)
            dispatch_log = result.dispatch_log;
            % 保留调度表核心列
            if ismember('平台名称', dispatch_log.Properties.VariableNames)
                export_dispatch = dispatch_log(:, {'平台名称', '封锁路口', '警到达_min', '罪动态_min', '罪静态_min', '阻断增益_min'});
            else
                export_dispatch = dispatch_log;
            end
            writetable(export_dispatch, output_file_p, 'Sheet', sheet_name_dispatch);
        else
            fail_table = table({'无调度数据'}, {'求解失败或无可行解'}, ...
                'VariableNames', {'状态', '详情'});
            writetable(fail_table, output_file_p, 'Sheet', sheet_name_dispatch);
        end
        sheet_name_nodes = sprintf('%s_kmh_活动路口', speed_label);
        controlled_ids = result.controlled_nodes;
        if ~isempty(controlled_ids)
            node_table = table(controlled_ids, 'VariableNames', {'活动路口ID'});
            writetable(node_table, output_file_p, 'Sheet', sheet_name_nodes);
        else
            empty_table = table({''}, 'VariableNames', {'活动路口ID'});
            writetable(empty_table, output_file_p, 'Sheet', sheet_name_nodes);
        end
    end
    fprintf('    -> 已保存: %s (共 %d 组不同结果)\n', output_file_p, length(merged_results));
end

%% 生成对比汇总表
fprintf('\n>>> 生成三种优先级方案对比表...\n');

% 提取每个优先级方案在相同速度下的结果
comparison_data = [];

for s_idx = 1:num_speeds
    speed_kmh = speed_kmh_range(s_idx);
    row_data = [speed_kmh];
    
    for p_idx = 1:num_priorities
        result = all_results{p_idx}{s_idx};
        row_data = [row_data, result.total_time, result.num_police, result.num_controlled];
    end
    
    comparison_data = [comparison_data; row_data];
end

% 创建对比表
var_names = {'速度_kmh'};
for p_idx = 1:num_priorities
    p_name = priority_configs{p_idx, 2};
    var_names = [var_names, ...
                 {sprintf('%s_时间', p_name)}, ...
                 {sprintf('%s_警力', p_name)}, ...
                 {sprintf('%s_范围', p_name)}];
end

comparison_table = array2table(comparison_data, 'VariableNames', var_names);

% 写入对比表
comparison_file = 'results/改进多目标优化_三种方案对比.xlsx';
writetable(comparison_table, comparison_file, 'Sheet', '速度对比');

fprintf('    -> 已保存对比表: %s\n', comparison_file);

fprintf('\n>>> 导出完成！\n');
fprintf('========================================\n');

% 显示汇总
disp(' ');
disp('========== 分析完成 ==========');
fprintf('共测试: %d 种优先级方案 × %d 个速度 = %d 次优化\n', ...
        num_priorities, num_speeds, num_priorities * num_speeds);
fprintf('生成文件:\n');
for p_idx = 1:num_priorities
    fprintf('  - 改进多目标_%s.xlsx\n', priority_configs{p_idx, 2});
end
fprintf('  - 改进多目标优化_三种方案对比.xlsx\n');

%% 辅助函数
function name = get_obj_name(obj_type)
    switch obj_type
        case 1, name = '最小化时间';
        case 2, name = '最小化警力';
        case 3, name = '最小化范围';
        otherwise, name = '未知';
    end
end
