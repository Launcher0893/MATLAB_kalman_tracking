function comparisonResults = runComparisonExperiments(cfg)
%RUNCOMPARISONEXPERIMENTS 执行课程要求的全部对比实验。
%   COMPARISONRESULTS = RUNCOMPARISONEXPERIMENTS(CFG) 统一组织以下实验：
%   1. 模型失配实验；
%   2. 非线性观测实验；
%   3. 测量噪声敏感性实验；
%   4. 初始协方差敏感性实验；
%   5. 过程噪声敏感性实验。
%
%   所有实验结果会被整理成统一结构体，既供命令行摘要输出使用，
%   也供导出模块和 GUI 面板统一消费。

cfg = synchronizeTrackingConfig(cfg);

% 使用与主案例不同的随机种子偏移，避免完全复用同一组噪声序列。
rng(cfg.randomSeed + 1);

comparisonResults.modelMismatch = runModelMismatchExperiment(cfg);
comparisonResults.nonlinearObservation = runNonlinearObservationExperiment(cfg);
comparisonResults.noiseSweep = runNoiseSensitivityExperiment(cfg);
comparisonResults.p0Sweep = runInitialCovarianceExperiment(cfg);
comparisonResults.qSweep = runProcessNoiseExperiment(cfg);

% 提取最常用的摘要字段，方便主脚本和导出模块直接引用。
comparisonResults.noiseLevels = comparisonResults.noiseSweep.levels;
comparisonResults.noiseRMSE = comparisonResults.noiseSweep.caRmse;
comparisonResults.p0Scales = comparisonResults.p0Sweep.scales;
comparisonResults.p0RMSE = comparisonResults.p0Sweep.caRmse;
comparisonResults.qSigmas = comparisonResults.qSweep.sigmas;
comparisonResults.qRMSE = comparisonResults.qSweep.caRmse;
comparisonResults.baseCVMetrics = comparisonResults.modelMismatch.cvMetrics;
comparisonResults.baseCAMetrics = comparisonResults.modelMismatch.caMetrics;
end

function result = runModelMismatchExperiment(cfg)
%RUNMODELMISMATCHEXPERIMENT 执行模型失配实验。
%   真实目标采用 CA 模型，同时用 CV-KF 和 CA-KF 进行跟踪，
%   用于说明模型匹配程度对滤波误差和滞后效应的影响。
scenarioResult = runTrackingScenario(cfg.scenarios.modelMismatch, cfg.simulation, "model_mismatch");
sigmaPosition = cfg.scenarios.modelMismatch.measurement.sigmaPosition;
fontName = cfg.plotStyle.fontName;

% 为收敛统计附加统一阈值设置。
scenarioResult.cvResult.settlingThreshold = cfg.analysis.settlingFactor * sigmaPosition;
scenarioResult.cvResult.settlingWindow = cfg.analysis.settlingWindow;
scenarioResult.caResult.settlingThreshold = cfg.analysis.settlingFactor * sigmaPosition;
scenarioResult.caResult.settlingWindow = cfg.analysis.settlingWindow;
scenarioResult.cvMetrics = computeTrackingMetrics(scenarioResult.truth, scenarioResult.cvResult, "CV-KF mismatch");
scenarioResult.caMetrics = computeTrackingMetrics(scenarioResult.truth, scenarioResult.caResult, "CA-KF match");

fig = figure("Name", "模型失配对比", "Color", "w", "Tag", "model_mismatch_comparison");
tiledlayout(2, 2);

% 子图 1：轨迹对比。
nexttile;
plot(scenarioResult.truth.position(1, :), scenarioResult.truth.position(2, :), "k-", "LineWidth", 2.0);
hold on;
scatter(scenarioResult.measurements.z(1, :), scenarioResult.measurements.z(2, :), 10, [0.75, 0.75, 0.75], "filled");
plot(scenarioResult.cvResult.position(1, :), scenarioResult.cvResult.position(2, :), "b--", "LineWidth", 1.6);
plot(scenarioResult.caResult.position(1, :), scenarioResult.caResult.position(2, :), "r-", "LineWidth", 1.6);
grid on;
axis equal;
xlabel("x 位置 (m)");
ylabel("y 位置 (m)");
title("CA 真值下 CV-KF 与 CA-KF 轨迹对比");
legend("真实轨迹", "量测点", "CV-KF 失配", "CA-KF 匹配", "Location", "best");

% 子图 2：位置 RMSE 柱状图。
nexttile;
bar(categorical(["CV-KF 失配", "CA-KF 匹配"]), ...
    [scenarioResult.cvMetrics.positionRMSE, scenarioResult.caMetrics.positionRMSE]);
grid on;
ylabel("位置 RMSE (m)");
title("模型失配条件下的位置 RMSE");

% 子图 3：位置误差随时间变化。
nexttile;
plot(scenarioResult.truth.time, vecnorm(scenarioResult.cvResult.position - scenarioResult.truth.position, 2, 1), ...
    "b--", "LineWidth", 1.6);
hold on;
plot(scenarioResult.truth.time, vecnorm(scenarioResult.caResult.position - scenarioResult.truth.position, 2, 1), ...
    "r-", "LineWidth", 1.6);
grid on;
xlabel("时间 (s)");
ylabel("位置误差范数 (m)");
title("位置误差随时间变化");
legend("CV-KF 失配", "CA-KF 匹配", "Location", "best");

% 子图 4：速度估计对比。
nexttile;
plot(scenarioResult.truth.time, scenarioResult.truth.velocity(1, :), "k-", "LineWidth", 1.8);
hold on;
plot(scenarioResult.truth.time, scenarioResult.cvResult.velocity(1, :), "b--", "LineWidth", 1.6);
plot(scenarioResult.truth.time, scenarioResult.caResult.velocity(1, :), "r-", "LineWidth", 1.6);
grid on;
xlabel("时间 (s)");
ylabel("x 方向速度 (m/s)");
title("模型失配条件下的速度估计");
legend("真实速度", "CV-KF 失配", "CA-KF 匹配", "Location", "best");

applyFigureFont(fig, fontName);
result = scenarioResult;
end

function result = runNonlinearObservationExperiment(cfg)
%RUNNONLINEAROBSERVATIONEXPERIMENT 执行非线性观测实验。
%   对同一条 CV 真值轨迹，比较：
%   1. 线性位置观测下的 CV-KF 理想基线；
%   2. 雷达量测投影为直角坐标后再做 CV-KF；
%   3. 直接处理距离-方位量测的 EKF。
scenarioResult = runTrackingScenario(cfg.scenarios.nonlinearObservation, cfg.simulation, "nonlinear_observation");
settlingThreshold = cfg.analysis.settlingFactor * cfg.scenarios.nonlinearObservation.measurement.sigmaPosition;
fontName = cfg.plotStyle.fontName;

scenarioResult.linearCvResult.settlingThreshold = settlingThreshold;
scenarioResult.linearCvResult.settlingWindow = cfg.analysis.settlingWindow;
scenarioResult.projectedCvResult.settlingThreshold = settlingThreshold;
scenarioResult.projectedCvResult.settlingWindow = cfg.analysis.settlingWindow;
scenarioResult.ekfResult.settlingThreshold = settlingThreshold;
scenarioResult.ekfResult.settlingWindow = cfg.analysis.settlingWindow;
scenarioResult.linearCvMetrics = computeTrackingMetrics(scenarioResult.truth, scenarioResult.linearCvResult, "CV-KF linear baseline");
scenarioResult.projectedCvMetrics = computeTrackingMetrics(scenarioResult.truth, scenarioResult.projectedCvResult, "CV-KF projected radar");
scenarioResult.ekfMetrics = computeTrackingMetrics(scenarioResult.truth, scenarioResult.ekfResult, "EKF range-bearing");

fig = figure("Name", "非线性观测对比", "Color", "w", "Tag", "nonlinear_observation_comparison");
tiledlayout(2, 2);

% 子图 1：轨迹对比。
nexttile;
plot(scenarioResult.truth.position(1, :), scenarioResult.truth.position(2, :), "k-", "LineWidth", 2.0);
hold on;
scatter(scenarioResult.radarMeasurements.cartesianMeasurement(1, :), scenarioResult.radarMeasurements.cartesianMeasurement(2, :), ...
    14, [0.85, 0.45, 0.20], "filled");
plot(scenarioResult.linearCvResult.position(1, :), scenarioResult.linearCvResult.position(2, :), "g-", "LineWidth", 1.4);
plot(scenarioResult.projectedCvResult.position(1, :), scenarioResult.projectedCvResult.position(2, :), "b--", "LineWidth", 1.6);
plot(scenarioResult.ekfResult.position(1, :), scenarioResult.ekfResult.position(2, :), "m-", "LineWidth", 1.6);
scatter(scenarioResult.radarMeasurements.sensorPosition(1), scenarioResult.radarMeasurements.sensorPosition(2), 55, "kd", "filled");
grid on;
axis equal;
xlabel("x 位置 (m)");
ylabel("y 位置 (m)");
title("线性基线、投影近似与 EKF 对比");
legend("真实轨迹", "雷达投影量测", "CV-KF 线性基线", ...
    "投影量测 CV-KF", "距离-方位 EKF", "雷达位置", "Location", "best");

% 子图 2：位置 RMSE 柱状图。
nexttile;
bar(categorical(["线性基线 CV-KF", "投影量测 CV-KF", "EKF"]), ...
    [scenarioResult.linearCvMetrics.positionRMSE, ...
     scenarioResult.projectedCvMetrics.positionRMSE, ...
     scenarioResult.ekfMetrics.positionRMSE]);
grid on;
ylabel("位置 RMSE (m)");
title("非线性观测条件下的位置 RMSE");

% 子图 3：位置误差随时间变化。
nexttile;
plot(scenarioResult.truth.time, vecnorm(scenarioResult.linearCvResult.position - scenarioResult.truth.position, 2, 1), ...
    "g-", "LineWidth", 1.4);
hold on;
plot(scenarioResult.truth.time, vecnorm(scenarioResult.projectedCvResult.position - scenarioResult.truth.position, 2, 1), ...
    "b--", "LineWidth", 1.6);
plot(scenarioResult.truth.time, vecnorm(scenarioResult.ekfResult.position - scenarioResult.truth.position, 2, 1), ...
    "m-", "LineWidth", 1.6);
grid on;
xlabel("时间 (s)");
ylabel("位置误差范数 (m)");
title("雷达观测条件下的误差对比");
legend("CV-KF 线性基线", "投影量测 CV-KF", "EKF", "Location", "best");

% 子图 4：雷达方位角与 EKF 方位创新。
nexttile;
plot(scenarioResult.truth.time, rad2deg(scenarioResult.radarMeasurements.z(2, :)), "Color", [0.85, 0.45, 0.20], "LineWidth", 1.0);
hold on;
plot(scenarioResult.truth.time, rad2deg(scenarioResult.ekfResult.innovationHistory(2, :)), "m-", "LineWidth", 1.6);
grid on;
xlabel("时间 (s)");
ylabel("方位角 / 创新 (deg)");
title("雷达方位角与 EKF 创新");
legend("测量方位角", "EKF 方位创新", "Location", "best");

applyFigureFont(fig, fontName);
result = scenarioResult;
end

function result = runNoiseSensitivityExperiment(cfg)
%RUNNOISESENSITIVITYEXPERIMENT 分析测量噪声变化对跟踪性能的影响。
baseScenario = cfg.scenarios.modelMismatch;
baseTruth = generateTargetTrajectory(baseScenario.truthModel, cfg.simulation);
levels = cfg.analysis.noiseLevels;
caRmse = zeros(size(levels));
measurementRmse = zeros(size(levels));
fontName = cfg.plotStyle.fontName;

for idx = 1:numel(levels)
    localScenario = baseScenario;
    localScenario.measurement.sigmaPosition = levels(idx);
    localScenario.caFilter.measurementNoiseSigma = levels(idx);
    localScenario.caFilter.initialStateStdVector = [ ...
        localScenario.caFilter.initialPositionStd; ...
        localScenario.caFilter.initialVelocityStd; ...
        localScenario.caFilter.initialAccelerationStd; ...
        localScenario.caFilter.initialPositionStd; ...
        localScenario.caFilter.initialVelocityStd; ...
        localScenario.caFilter.initialAccelerationStd];
    measurements = generateMeasurements(baseTruth, localScenario.measurement);
    caResult = attachMeasurementData(kalman_filter_CA(measurements, localScenario.caFilter), measurements);
    caResult.settlingThreshold = cfg.analysis.settlingFactor * levels(idx);
    caResult.settlingWindow = cfg.analysis.settlingWindow;
    metrics = computeTrackingMetrics(baseTruth, caResult, sprintf("CA-KF sigma=%.1f", levels(idx)));
    caRmse(idx) = metrics.positionRMSE;
    measurementRmse(idx) = metrics.measurementRMSE;
end

fig = figure("Name", "测量噪声敏感性", "Color", "w", "Tag", "measurement_noise_sensitivity");
plot(levels, measurementRmse, "o-", "Color", [0.45, 0.45, 0.45], "LineWidth", 1.4, "MarkerFaceColor", [0.7, 0.7, 0.7]);
hold on;
plot(levels, caRmse, "s-r", "LineWidth", 1.6, "MarkerFaceColor", "r");
grid on;
xlabel("测量噪声 sigma (m)");
ylabel("RMSE (m)");
title("测量噪声敏感性");
legend("量测 RMSE", "CA-KF RMSE", "Location", "northwest");

applyFigureFont(fig, fontName);
result.levels = levels;
result.caRmse = caRmse;
result.measurementRmse = measurementRmse;
end

function result = runInitialCovarianceExperiment(cfg)
%RUNINITIALCOVARIANCEEXPERIMENT 分析初始协方差大小对收敛过程的影响。
baseScenario = cfg.scenarios.modelMismatch;
truth = generateTargetTrajectory(baseScenario.truthModel, cfg.simulation);
measurements = generateMeasurements(truth, baseScenario.measurement);
scales = cfg.analysis.p0Scales;
caRmse = zeros(size(scales));
settlingSteps = zeros(size(scales));
fontName = cfg.plotStyle.fontName;

for idx = 1:numel(scales)
    localScenario = baseScenario;
    localScenario.caFilter.initialPositionStd = baseScenario.caFilter.initialPositionStd * scales(idx);
    localScenario.caFilter.initialVelocityStd = baseScenario.caFilter.initialVelocityStd * scales(idx);
    localScenario.caFilter.initialAccelerationStd = baseScenario.caFilter.initialAccelerationStd * scales(idx);
    localScenario.caFilter.initialStateStdVector = [ ...
        localScenario.caFilter.initialPositionStd; ...
        localScenario.caFilter.initialVelocityStd; ...
        localScenario.caFilter.initialAccelerationStd; ...
        localScenario.caFilter.initialPositionStd; ...
        localScenario.caFilter.initialVelocityStd; ...
        localScenario.caFilter.initialAccelerationStd];
    caResult = attachMeasurementData(kalman_filter_CA(measurements, localScenario.caFilter), measurements);
    caResult.settlingThreshold = cfg.analysis.settlingFactor * baseScenario.measurement.sigmaPosition;
    caResult.settlingWindow = cfg.analysis.settlingWindow;
    metrics = computeTrackingMetrics(truth, caResult, sprintf("CA-KF P0 scale=%.2f", scales(idx)));
    caRmse(idx) = metrics.positionRMSE;
    settlingSteps(idx) = metrics.settlingStep;
end

fig = figure("Name", "初始协方差敏感性", "Color", "w", "Tag", "initial_covariance_sensitivity");
yyaxis left;
plot(scales, caRmse, "s-b", "LineWidth", 1.6, "MarkerFaceColor", "b");
ylabel("位置 RMSE (m)");
yyaxis right;
plot(scales, settlingSteps, "d-k", "LineWidth", 1.6, "MarkerFaceColor", "k");
ylabel("收敛步数");
grid on;
xlabel("初始协方差缩放倍数");
title("初始协方差敏感性");

applyFigureFont(fig, fontName);
result.scales = scales;
result.caRmse = caRmse;
result.settlingSteps = settlingSteps;
end

function result = runProcessNoiseExperiment(cfg)
%RUNPROCESSNOISEEXPERIMENT 分析过程噪声大小对平滑性与收敛速度的影响。
baseScenario = cfg.scenarios.modelMismatch;
truth = generateTargetTrajectory(baseScenario.truthModel, cfg.simulation);
measurements = generateMeasurements(truth, baseScenario.measurement);
sigmas = cfg.analysis.qSigmas;
caRmse = zeros(size(sigmas));
settlingSteps = zeros(size(sigmas));
fontName = cfg.plotStyle.fontName;

for idx = 1:numel(sigmas)
    localScenario = baseScenario;
    localScenario.caFilter.sigmaJerk = sigmas(idx);
    localScenario.caFilter.initialStateStdVector = [ ...
        localScenario.caFilter.initialPositionStd; ...
        localScenario.caFilter.initialVelocityStd; ...
        localScenario.caFilter.initialAccelerationStd; ...
        localScenario.caFilter.initialPositionStd; ...
        localScenario.caFilter.initialVelocityStd; ...
        localScenario.caFilter.initialAccelerationStd];
    caResult = attachMeasurementData(kalman_filter_CA(measurements, localScenario.caFilter), measurements);
    caResult.settlingThreshold = cfg.analysis.settlingFactor * baseScenario.measurement.sigmaPosition;
    caResult.settlingWindow = cfg.analysis.settlingWindow;
    metrics = computeTrackingMetrics(truth, caResult, sprintf("CA-KF sigma_j=%.2f", sigmas(idx)));
    caRmse(idx) = metrics.positionRMSE;
    settlingSteps(idx) = metrics.settlingStep;
end

fig = figure("Name", "过程噪声敏感性", "Color", "w", "Tag", "process_noise_sensitivity");
yyaxis left;
plot(sigmas, caRmse, "d-k", "LineWidth", 1.6, "MarkerFaceColor", "k");
ylabel("位置 RMSE (m)");
yyaxis right;
plot(sigmas, settlingSteps, "o-m", "LineWidth", 1.6, "MarkerFaceColor", "m");
ylabel("收敛步数");
grid on;
xlabel("过程噪声 sigma_j");
title("过程噪声敏感性");

applyFigureFont(fig, fontName);
result.sigmas = sigmas;
result.caRmse = caRmse;
result.settlingSteps = settlingSteps;
end

function applyFigureFont(fig, fontName)
%APPLYFIGUREFONT 将整幅图中的字体统一设置为指定字体。
set(findall(fig, "-property", "FontName"), "FontName", fontName);
end
