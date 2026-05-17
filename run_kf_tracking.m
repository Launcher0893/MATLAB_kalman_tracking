clear;
clc;
close all;

%RUN_KF_TRACKING 课程主控脚本：一键运行任务 9 的完整仿真与分析流程。
%   本脚本面向课程作业提交场景，负责完成以下工作：
%   1. 读取项目默认配置，并在本文件中集中覆盖用户希望调整的参数。
%   2. 依次运行主案例、对比实验和 Monte Carlo 重复仿真。
%   3. 生成主案例图、非线性观测图以及各类对比分析图。
%   4. 在命令行输出核心指标摘要，并在需要时导出图表与结果文件。
%
%   运行方式：
%   1. 将 MATLAB 当前目录切换到项目根目录。
%   2. 直接运行本脚本即可完成一次完整实验。
%   3. 如需修改实验参数，只建议编辑下方
%      "User Editable Parameters" 区域中的配置覆盖项。
%
%   主执行链路：
%   getDefaultConfig
%       -> synchronizeTrackingConfig
%       -> validateTrackingConfig
%       -> runMainTrackingCase
%       -> runComparisonExperiments
%       -> runMonteCarloExperiments
%       -> plotTrackingResults / plotExtendedResults
%       -> exportResultsBundle

% 将项目根目录加入搜索路径，保证所有函数文件都能被直接调用。
projectRoot = fileparts(mfilename("fullpath"));
addpath(projectRoot);

% 先读取统一默认配置，再在本脚本中覆盖用户需要调整的关键参数。
cfg = getDefaultConfig();

% -------------------- User Editable Parameters --------------------
% 随机种子决定轨迹噪声、量测噪声和 Monte Carlo 结果的可复现性。
cfg.randomSeed = 20260429;

% 仿真步长与采样点数共同决定总仿真时长。
cfg.simulation.dt = 1.0;
cfg.simulation.numSteps = 150;

% 主案例：真实目标采用 CV 模型，线性位置观测，比较 CV-KF 与 CA-KF。
cfg.scenarios.mainCase.truthModel.type = "CV";
cfg.scenarios.mainCase.measurement.sigmaPosition = 5.0;
cfg.scenarios.mainCase.measurement.samplePeriod = cfg.simulation.dt;
cfg.scenarios.mainCase.cvFilter.sigmaAcceleration = 0.25;
cfg.scenarios.mainCase.cvFilter.initializationMode = "measurement";
cfg.scenarios.mainCase.cvFilter.initialStateEstimate = [0; 0; 0; 0];
cfg.scenarios.mainCase.cvFilter.initialStateStdVector = [18.0; 8.0; 18.0; 8.0];
cfg.scenarios.mainCase.caFilter.initializationMode = "measurement";
cfg.scenarios.mainCase.caFilter.initialStateEstimate = [0; 0; 0; 0; 0; 0];
cfg.scenarios.mainCase.caFilter.initialStateStdVector = [18.0; 8.0; 1.0; 18.0; 8.0; 1.0];

% 模型失配案例：真实目标采用 CA 模型，观测仍为线性位置观测。
cfg.scenarios.modelMismatch.measurement.sigmaPosition = 8.0;
cfg.scenarios.modelMismatch.measurement.samplePeriod = cfg.simulation.dt;
cfg.scenarios.modelMismatch.cvFilter.initializationMode = "measurement";
cfg.scenarios.modelMismatch.cvFilter.initialStateEstimate = [0; 0; 0; 0];
cfg.scenarios.modelMismatch.cvFilter.initialStateStdVector = [20.0; 12.0; 20.0; 12.0];
cfg.scenarios.modelMismatch.caFilter.initializationMode = "measurement";
cfg.scenarios.modelMismatch.caFilter.initialStateEstimate = [0; 0; 0; 0; 0; 0];
cfg.scenarios.modelMismatch.caFilter.initialStateStdVector = [20.0; 12.0; 1.5; 20.0; 12.0; 1.5];

% 非线性观测案例：真实目标采用 CV 模型，雷达输出距离-方位量测。
cfg.scenarios.nonlinearObservation.measurement.sigmaPosition = 5.0;
cfg.scenarios.nonlinearObservation.measurement.samplePeriod = cfg.simulation.dt;
cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaRange = 14.0;
cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaBearingDeg = 2.0;
cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaBearing = ...
    deg2rad(cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaBearingDeg);
cfg.scenarios.nonlinearObservation.radarMeasurement.samplePeriod = cfg.simulation.dt;
cfg.scenarios.nonlinearObservation.projectedMeasurementNoiseSigma = 16.0;
cfg.scenarios.nonlinearObservation.projectedCvFilter.initializationMode = "measurement";
cfg.scenarios.nonlinearObservation.projectedCvFilter.initialStateEstimate = [0; 0; 0; 0];
cfg.scenarios.nonlinearObservation.projectedCvFilter.initialStateStdVector = [18.0; 8.0; 18.0; 8.0];
cfg.scenarios.nonlinearObservation.ekfFilter.initializationMode = "measurement";
cfg.scenarios.nonlinearObservation.ekfFilter.initialStateEstimate = [0; 0; 0; 0];
cfg.scenarios.nonlinearObservation.ekfFilter.initialStateStdVector = [16.0; 7.0; 16.0; 7.0];

% Monte Carlo 重复次数越大，统计指标越稳定，但运行时间也越长。
cfg.monteCarlo.numRuns = 50;

% 是否导出结果、是否按时间戳归档输出目录。
cfg.output.exportEnabled = true;
cfg.output.archiveByTimestamp = false;
% ----------------------------------------------------------------

% 同步派生参数并做输入检查，避免配置修改后出现前后不一致。
cfg = synchronizeTrackingConfig(cfg);
validateTrackingConfig(cfg);

% 运行三类分析流程。
mainResults = runMainTrackingCase(cfg);
comparisonResults = runComparisonExperiments(cfg);
monteCarloResults = runMonteCarloExperiments(cfg);

% 绘制课程报告中最常用的两组图：主案例结果图与非线性观测结果图。
plotTrackingResults(mainResults.mainCase, cfg);
plotExtendedResults(comparisonResults.nonlinearObservation, cfg);

% 命令行输出主案例摘要，便于快速查看是否满足技术指标要求。
fprintf("\n=== Task 9 Baseline Summary ===\n");
fprintf("Main case truth model: %s\n", cfg.scenarios.mainCase.truthModel.type);
fprintf("Main CV-KF position RMSE: %.3f m\n", mainResults.cvMetrics.positionRMSE);
fprintf("Main measurement RMSE: %.3f m\n", mainResults.cvMetrics.measurementRMSE);
fprintf("Main CV-KF velocity RMSE: %.3f m/s\n", mainResults.cvMetrics.velocityRMSE);

% 命令行输出多场景对比摘要，便于快速核对模型失配和非线性观测表现。
fprintf("\n=== Comparison Snapshot ===\n");
fprintf("Model mismatch CA truth => CV-KF / CA-KF RMSE = %.3f / %.3f m\n", ...
    comparisonResults.modelMismatch.cvMetrics.positionRMSE, comparisonResults.modelMismatch.caMetrics.positionRMSE);
fprintf("Nonlinear radar => projected CV-KF / EKF RMSE = %.3f / %.3f m\n", ...
    comparisonResults.nonlinearObservation.projectedCvMetrics.positionRMSE, ...
    comparisonResults.nonlinearObservation.ekfMetrics.positionRMSE);
fprintf("Noise sensitivity (sigma = %.1f / %.1f / %.1f m) => CA RMSE = %.3f / %.3f / %.3f m\n", ...
    comparisonResults.noiseLevels(1), comparisonResults.noiseLevels(2), comparisonResults.noiseLevels(3), ...
    comparisonResults.noiseRMSE(1), comparisonResults.noiseRMSE(2), comparisonResults.noiseRMSE(3));
fprintf("Initial covariance scale (%.1f / %.1f / %.1f) => CA RMSE = %.3f / %.3f / %.3f m\n", ...
    comparisonResults.p0Scales(1), comparisonResults.p0Scales(2), comparisonResults.p0Scales(3), ...
    comparisonResults.p0RMSE(1), comparisonResults.p0RMSE(2), comparisonResults.p0RMSE(3));
fprintf("Process noise sigma_j (%.2f / %.2f / %.2f) => CA RMSE = %.3f / %.3f / %.3f m\n", ...
    comparisonResults.qSigmas(1), comparisonResults.qSigmas(2), comparisonResults.qSigmas(3), ...
    comparisonResults.qRMSE(1), comparisonResults.qRMSE(2), comparisonResults.qRMSE(3));

% 命令行输出 Monte Carlo 摘要，用于说明统计稳定性。
fprintf("\n=== Monte Carlo Snapshot ===\n");
fprintf("Main CV-KF mean RMSE over %d runs: %.3f m\n", monteCarloResults.numRuns, monteCarloResults.meanRMSE_MainCV);
fprintf("Mismatch CA-KF mean RMSE over %d runs: %.3f m\n", monteCarloResults.numRuns, monteCarloResults.meanRMSE_MismatchCA);
fprintf("Nonlinear EKF mean RMSE over %d runs: %.3f m\n", monteCarloResults.numRuns, monteCarloResults.meanRMSE_NonlinearEKF);

% 将各模块结果汇总成统一结构体，供结果导出函数集中处理。
summaryStruct.cfg = cfg;
summaryStruct.mainMetrics = struct("cv", mainResults.cvMetrics, "ca", mainResults.caMetrics);
summaryStruct.mainResults = mainResults;
summaryStruct.comparisonResults = comparisonResults;
summaryStruct.monteCarloResults = monteCarloResults;

% 若启用导出，则统一保存图片、MAT 文件、文本摘要和 CSV 指标表。
if cfg.output.exportEnabled
    exportResultsBundle(summaryStruct, cfg.output);
    fprintf("Export root: %s\n", cfg.output.outputDir);
end
