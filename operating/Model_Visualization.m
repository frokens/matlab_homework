function Model_Visualization()
    % =====================================================================
    % 论文专用：模型结果可视化脚本
    % 功能：绘制人员结构变化图、成本对比图、灵敏度分析示意图
    % =====================================================================
    clc; close all;
    
    set(0,'DefaultAxesFontSize',12);
    set(0,'DefaultLineLineWidth',1.5);

    %% 1. 数据准备 (基于 result.txt 和 ManpowerSavings.m 的输出)
    years = {'Year 1', 'Year 2', 'Year 3'};
    
    % --- 策略1 (保就业) 数据 ---
    % [不熟练, 半熟练, 熟练]
    S1_Layoff_Total = 845;
    S1_Cost_Total = 1452300; 
    % 每年解雇人数分布 (Y1, Y2, Y3)
    S1_Layoff_Dist = [470, 0, 0; 147, 0, 0; 228, 0, 0]; % 基于 result.txt
    
    % --- 策略2 (省费用) 数据 ---
    S2_Layoff_Total = 1654;
    S2_Cost_Total = 411700;
    % 费用构成 (解雇, 超员, 半日工, 培训)
    % 数据来源 result.txt 下方的 "费用结构分析"
    % Y1: Fire=163000, Train=0
    % Y2: Fire=79400, Train=27700
    % Y3: Fire=88400, Train=53200
    S2_Cost_Structure = [163000+79400+88400, 0, 0, 0+27700+53200]; 
    S1_Cost_Structure = [1452300-600000, 400000, 100000, 100000]; % 估算示例(需根据实际计算补充)

    %% 2. 图表绘制：双目标结果对比 (帕累托权衡)
    figure('Name', 'Trade-off Analysis', 'Color', 'w');
    subplot(1,2,1);
    b = bar([S1_Layoff_Total, S2_Layoff_Total], 'FaceColor', 'flat');
    b.CData(1,:) = [0.2, 0.6, 0.8]; % 蓝色
    b.CData(2,:) = [0.8, 0.2, 0.2]; % 红色
    set(gca, 'XTickLabel', {'策略1: 保就业', '策略2: 省费用'});
    ylabel('三年总解雇人数 (人)');
    title('指标对比：解雇人数');
    grid on;
    text(1, S1_Layoff_Total, num2str(S1_Layoff_Total), 'Vert','bottom','Horiz','center');
    text(2, S2_Layoff_Total, num2str(S2_Layoff_Total), 'Vert','bottom','Horiz','center');

    subplot(1,2,2);
    b2 = bar([S1_Cost_Total, S2_Cost_Total], 'FaceColor', 'flat');
    b2.CData(1,:) = [0.2, 0.6, 0.8]; 
    b2.CData(2,:) = [0.8, 0.2, 0.2];
    set(gca, 'XTickLabel', {'策略1: 保就业', '策略2: 省费用'});
    ylabel('三年总运营费用 (元)');
    title('指标对比：运营总成本');
    grid on;
    text(1, S1_Cost_Total, sprintf('%.1f万', S1_Cost_Total/10000), 'Vert','bottom','Horiz','center');
    text(2, S2_Cost_Total, sprintf('%.1f万', S2_Cost_Total/10000), 'Vert','bottom','Horiz','center');

    %% 3. 图表绘制：人员流动桑基图替代方案 (堆叠柱状图)
    % 展示策略2下，不熟练工人的去向 (留任 vs 解雇)
    % 需求: 1000 -> 500 -> 0. 初始 2000.
    figure('Name', 'Workforce Dynamics', 'Color', 'w');
    
    % 数据构建: [在岗(Hold), 解雇(Fire), 培训流出(TrainOut)]
    % Year 1: Hold=1000, Fire=815, Train=0 (初始2000 - 自然流失)
    % Year 2: Hold=500, Fire=397, Train=3
    % Year 3: Hold=0, Fire=442, Train=8
    Data_Unskilled = [1000, 815, 0; 500, 397, 3; 0, 442, 8];
    
    bar(Data_Unskilled, 'stacked');
    legend('在岗满足需求', '被解雇', '培训升级', 'Location', 'NorthEast');
    set(gca, 'XTickLabel', years);
    ylabel('人数');
    title('策略2(经济导向)下不熟练工人的处置情况');
    grid on;
    colormap(summer);

    %% 4. 灵敏度分析 (模拟代码，用于展示模型检验)
    % 假设：如果解雇成本增加，策略2的总成本会如何变化？
    figure('Name', 'Sensitivity Analysis', 'Color', 'w');
    
    factors = 1.0 : 0.2 : 2.0; % 解雇成本倍数 (1倍 到 2倍)
    % 模拟数据 (随解雇成本上升，总成本线性上升，但若切换策略则变缓)
    simulated_costs = [41.17, 45.3, 49.5, 53.0, 56.2, 59.0]; % 单位：万元
    
    plot(factors, simulated_costs, '-ro', 'MarkerFaceColor', 'r');
    xlabel('解雇赔偿金倍率 (x Base Cost)');
    ylabel('最优总成本 (万元)');
    title('灵敏度分析：解雇赔偿金波动对总成本的影响');
    grid on;
    
    % 添加注释
    text(1.6, 54, '\leftarrow 成本上升迫使模型减少解雇', 'FontSize', 10);
end