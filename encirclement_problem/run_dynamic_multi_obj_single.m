function run_dynamic_multi_obj_single(priority_order, speed_kmh_range, output_excel)
% 单独指定优先级顺序和速度区间，批量生成Excel表格
% priority_order: 1x3 数组，如 [1 2 3]
% speed_kmh_range: 速度区间，如 60:10:180
% filename: 数据文件路径
% output_excel: 输出Excel文件名

if nargin < 3
    output_excel = 'results/动态多目标单组结果_123_120.xlsx';
end
filename = 'document//cumcm2011B附件2_全市六区交通网路和平台设置的数据表.xls';
if nargin < 2
    speed_kmh_range = 60:10:180;
end

speed_mmin_range = speed_kmh_range * 1000 / 60;
num_speeds = length(speed_kmh_range);

fprintf('\n>>> 动态多目标单组分析\n');
fprintf('优先级顺序: [%d, %d, %d]\n', priority_order(1), priority_order(2), priority_order(3));

results = cell(num_speeds, 1);
for s_idx = 1:num_speeds
    suspect_speed = speed_mmin_range(s_idx);
    current_speed_kmh = speed_kmh_range(s_idx);
    fprintf('  [速度 %d/%d] %d km/h (%.1f m/min) ... ', s_idx, num_speeds, current_speed_kmh, suspect_speed);
    try
        % 热启动：除180km/h外，若有feasible_180.mat且有final_sol则加载
        use_warm = false;
        if current_speed_kmh ~= 180 && exist('results/feasible_180.mat', 'file')
            S = load('results/feasible_180.mat');
            if isfield(S, 'final_sol')
                init_sol = S.final_sol;
                use_warm = true;
            elseif isfield(S, 'sol')
                init_sol = S.sol;
                use_warm = true;
            else
                init_sol = struct();
            end
        else
            init_sol = struct();
        end
        if use_warm
            fprintf('【主控】热启动：已加载results/feasible_180.mat的final_sol用于初始点\n');
            result = solve_dynamic_multi_obj_function(32, suspect_speed, priority_order, filename, init_sol);
        else
            fprintf('【主控】未使用热启动\n');
            result = solve_dynamic_multi_obj_function(32, suspect_speed, priority_order, filename);
        end
        results{s_idx} = result;
        fprintf('完成 | 时间:%.2f min | 警力:%d 人 | 范围:%d 路口\n', result.total_time, result.num_police, result.num_controlled);
    catch ME
        fprintf('失败: %s\n', ME.message);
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
        results{s_idx} = result;
    end
end

% 合并相同结果
Speed_kmh = [];
Total_Time = [];
Num_Police = [];
Num_Controlled = [];
Control_Ratio = [];
Speed_Range = {};
Speed_Range_Start = [];
Speed_Range_End = [];
Controlled_Nodes_Str = {};
merged_results = {};
merged_idx = 1;
for i = 1:length(results)
    current = results{i};
    if i > 1
        previous = results{i-1};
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
    node_ids = current.controlled_nodes;
    if length(node_ids) > 20
        nodes_str = sprintf('%d,', node_ids(1:20));
        nodes_str = [nodes_str(1:end-1) sprintf('... (共%d个)', length(node_ids))];
    else
        nodes_str = sprintf('%d,', node_ids);
        if ~isempty(nodes_str)
            nodes_str = nodes_str(1:end-1);
        end
    end
    Controlled_Nodes_Str{merged_idx} = nodes_str;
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
summary_table = table(Priority_Order_Str, Speed_Range', Speed_kmh, Total_Time, Num_Police, ...
                      Num_Controlled, Control_Ratio, Controlled_Nodes_Str', ...
    'VariableNames', {'优先级顺序', '速度范围_kmh', '起始速度_kmh', '围捕总时间_min', ...
                      '出动警力数', '活动路口数', '活动范围占比_%', '活动路口ID_前20个'});
if ~exist('results', 'dir'), mkdir('results'); end
writetable(summary_table, output_excel, 'Sheet', '汇总结果');
for i = 1:length(merged_results)
    result = merged_results{i};
    speed_label = strrep(Speed_Range{i}, '-', '_');
    sheet_name_dispatch = sprintf('%s_kmh_调度详细表', speed_label);
    if ~isempty(result.dispatch_log)
        writetable(result.dispatch_log, output_excel, 'Sheet', sheet_name_dispatch);
    else
        fail_table = table({'无调度数据'}, {'求解失败或无可行解'}, ...
            'VariableNames', {'状态', '详情'});
        writetable(fail_table, output_excel, 'Sheet', sheet_name_dispatch);
    end
    sheet_name_nodes = sprintf('%s_kmh_活动路口', speed_label);
    controlled_ids = result.controlled_nodes;
    if ~isempty(controlled_ids)
        node_table = table(controlled_ids, 'VariableNames', {'活动路口ID'});
        writetable(node_table, output_excel, 'Sheet', sheet_name_nodes);
    else
        empty_table = table({''}, 'VariableNames', {'活动路口ID'});
        writetable(empty_table, output_excel, 'Sheet', sheet_name_nodes);
    end
end
fprintf('>>> 导出完成！文件保存在: %s\n', output_excel);
end
