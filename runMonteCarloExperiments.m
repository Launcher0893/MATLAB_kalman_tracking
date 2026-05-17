function monteCarloResults = runMonteCarloExperiments(cfg)
%RUNMONTECARLOEXPERIMENTS 执行 Monte Carlo 重复试验以进行统计分析。
%   MONTECARLORESULTS = RUNMONTECARLOEXPERIMENTS(CFG) 按照配置中给定的
%   重复次数，在主案例、模型失配案例和非线性观测案例上多次独立运行，
%   统计各滤波器位置 RMSE 的均值、标准差和均值收敛过程。

cfg = synchronizeTrackingConfig(cfg);
numRuns = cfg.monteCarlo.numRuns;
rmseMainCV = zeros(numRuns, 1);
rmseMismatchCV = zeros(numRuns, 1);
rmseMismatchCA = zeros(numRuns, 1);
rmseNonlinearEKF = zeros(numRuns, 1);
ekfDivergenceCount = 0;
fontName = cfg.plotStyle.fontName;

for runIdx = 1:numRuns
    % 每轮使用不同随机种子，保证各次试验独立。
    rng(cfg.monteCarlo.baseSeed + runIdx);

    % 每轮独立运行三个核心场景。
    mainCase = runTrackingScenario(cfg.scenarios.mainCase, cfg.simulation, "linear_main");
    mismatchCase = runTrackingScenario(cfg.scenarios.modelMismatch, cfg.simulation, "model_mismatch");
    nonlinearCase = runTrackingScenario(cfg.scenarios.nonlinearObservation, cfg.simulation, "nonlinear_observation");

    rmseMainCV(runIdx) = computeTrackingMetrics(mainCase.truth, mainCase.cvResult, "CV-KF main").positionRMSE;
    rmseMismatchCV(runIdx) = computeTrackingMetrics(mismatchCase.truth, mismatchCase.cvResult, "CV-KF mismatch").positionRMSE;
    rmseMismatchCA(runIdx) = computeTrackingMetrics(mismatchCase.truth, mismatchCase.caResult, "CA-KF match").positionRMSE;
    nonlinearMetrics = computeTrackingMetrics(nonlinearCase.truth, nonlinearCase.ekfResult, "EKF nonlinear");
    rmseNonlinearEKF(runIdx) = nonlinearMetrics.positionRMSE;
    ekfDivergenceCount = ekfDivergenceCount + double(nonlinearMetrics.divergenceFlag);
end

% 统计滑动均值与最终均值之间的偏差，用于观察 Monte Carlo 是否收敛稳定。
runningMeanMismatchCA = cumsum(rmseMismatchCA) ./ (1:numRuns)';
runningMeanNonlinearEKF = cumsum(rmseNonlinearEKF) ./ (1:numRuns)';
meanRMSE_MismatchCA = mean(rmseMismatchCA);
meanRMSE_NonlinearEKF = mean(rmseNonlinearEKF);
runningMeanGapMismatchCA = abs(runningMeanMismatchCA - meanRMSE_MismatchCA);
runningMeanGapNonlinearEKF = abs(runningMeanNonlinearEKF - meanRMSE_NonlinearEKF);

% 绘制 RMSE 分布箱线图与均值收敛曲线。
fig = figure("Name", "Monte Carlo RMSE 分布", "Color", "w", "Tag", "monte_carlo_rmse_distribution");
tiledlayout(1, 2);

nexttile;
groupValues = categorical([ones(numRuns, 1); 2 * ones(numRuns, 1); 3 * ones(numRuns, 1); 4 * ones(numRuns, 1)], ...
    [1, 2, 3, 4], {'主案例 CV-KF', '失配 CV-KF', '匹配 CA-KF', '非线性 EKF'});
boxchart(groupValues, [rmseMainCV; rmseMismatchCV; rmseMismatchCA; rmseNonlinearEKF]);
grid on;
ylabel("位置 RMSE (m)");
title(sprintf("Monte Carlo RMSE 分布 (%d 次)", numRuns));

nexttile;
plot(1:numRuns, runningMeanGapMismatchCA, "r-o", "LineWidth", 1.5, ...
    "MarkerSize", 4, "MarkerFaceColor", "r");
hold on;
plot(1:numRuns, runningMeanGapNonlinearEKF, "m-s", "LineWidth", 1.5, ...
    "MarkerSize", 4, "MarkerFaceColor", "m");
yline(0, "k:", "LineWidth", 1.0);
grid on;
xlabel("实验序号");
ylabel("|运行均值 - 最终均值| (m)");
title("Monte Carlo 均值收敛");
legend("CA-KF 与最终均值之差", "EKF 与最终均值之差", "Location", "northeast");

applyFigureFont(fig, fontName);

% 汇总所有 Monte Carlo 统计结果，供导出和 GUI 直接使用。
monteCarloResults.numRuns = numRuns;
monteCarloResults.rmseMainCV = rmseMainCV;
monteCarloResults.rmseMismatchCV = rmseMismatchCV;
monteCarloResults.rmseMismatchCA = rmseMismatchCA;
monteCarloResults.rmseNonlinearEKF = rmseNonlinearEKF;
monteCarloResults.meanRMSE_MainCV = mean(rmseMainCV);
monteCarloResults.meanRMSE_MismatchCV = mean(rmseMismatchCV);
monteCarloResults.meanRMSE_MismatchCA = meanRMSE_MismatchCA;
monteCarloResults.meanRMSE_NonlinearEKF = meanRMSE_NonlinearEKF;
monteCarloResults.stdRMSE_MainCV = std(rmseMainCV);
monteCarloResults.stdRMSE_MismatchCV = std(rmseMismatchCV);
monteCarloResults.stdRMSE_MismatchCA = std(rmseMismatchCA);
monteCarloResults.stdRMSE_NonlinearEKF = std(rmseNonlinearEKF);
monteCarloResults.ekfDivergenceCount = ekfDivergenceCount;
monteCarloResults.runningMeanMismatchCA = runningMeanMismatchCA;
monteCarloResults.runningMeanNonlinearEKF = runningMeanNonlinearEKF;
monteCarloResults.runningMeanGapMismatchCA = runningMeanGapMismatchCA;
monteCarloResults.runningMeanGapNonlinearEKF = runningMeanGapNonlinearEKF;

% 保留旧接口别名，兼容可能引用 meanRMSE_CV / CA / EKF 的代码。
monteCarloResults.meanRMSE_CV = monteCarloResults.meanRMSE_MainCV;
monteCarloResults.meanRMSE_CA = monteCarloResults.meanRMSE_MismatchCA;
monteCarloResults.meanRMSE_EKF = monteCarloResults.meanRMSE_NonlinearEKF;
monteCarloResults.stdRMSE_CV = monteCarloResults.stdRMSE_MainCV;
monteCarloResults.stdRMSE_CA = monteCarloResults.stdRMSE_MismatchCA;
monteCarloResults.stdRMSE_EKF = monteCarloResults.stdRMSE_NonlinearEKF;
end

function applyFigureFont(fig, fontName)
%APPLYFIGUREFONT 将整幅图中的字体统一设置为指定字体。
set(findall(fig, "-property", "FontName"), "FontName", fontName);
end
