% 保存180km/h速度下的可行解
priority_order = [2 1 3];
speed_kmh = 180;
suspect_speed = speed_kmh * 1000 / 60;
filename = 'document//cumcm2011B附件2_全市六区交通网路和平台设置的数据表.xls';


result_180 = solve_dynamic_multi_obj_function(32, suspect_speed, priority_order, filename);

% 若result_180中有final_sol字段，则单独保存final_sol用于热启动
if isfield(result_180, 'final_sol')
	final_sol = result_180.final_sol;
	save('results/feasible_180_213.mat', 'result_180', 'final_sol', '-v7.3');
else
	save('results/feasible_180_213.mat', 'result_180', '-v7.3');
end

% 也可导出调度表和活动路口ID
writetable(result_180.dispatch_log, 'results/feasible_180_dispatch.xlsx', 'Sheet', '调度详细表');
node_table = table(result_180.controlled_nodes, 'VariableNames', {'活动路口ID'});
writetable(node_table, 'results/feasible_180_dispatch.xlsx', 'Sheet', '活动路口');
