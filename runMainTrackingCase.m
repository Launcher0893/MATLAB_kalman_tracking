function results = runMainTrackingCase(cfg)
%RUNMAINTRACKINGCASE 执行课程作业中的主案例分析。
%   RESULTS = RUNMAINTRACKINGCASE(CFG) 会完成：
%   1. 固定随机种子，保证结果可复现；
%   2. 同步并校验配置；
%   3. 运行主案例场景；
%   4. 设置收敛阈值并重新整理主案例指标。

% 固定随机种子，使主案例结果在不同运行中保持一致。
rng(cfg.randomSeed);
cfg = synchronizeTrackingConfig(cfg);
validateTrackingConfig(cfg);

% 主案例的轨迹、量测和滤波结果统一交给场景调度函数完成。
mainCase = runTrackingScenario(cfg.scenarios.mainCase, cfg.simulation, "linear_main");

% 收敛阈值通常按量测噪声标准差的倍数设置，便于做收敛速度分析。
mainCase.cvResult.settlingThreshold = ...
    cfg.analysis.settlingFactor * cfg.scenarios.mainCase.measurement.sigmaPosition;
mainCase.cvResult.settlingWindow = cfg.analysis.settlingWindow;
mainCase.caResult.settlingThreshold = ...
    cfg.analysis.settlingFactor * cfg.scenarios.mainCase.measurement.sigmaPosition;
mainCase.caResult.settlingWindow = cfg.analysis.settlingWindow;

% 重新计算指标，使其包含 settlingThreshold / settlingWindow 的附加分析。
mainCase.cvMetrics = computeTrackingMetrics(mainCase.truth, mainCase.cvResult, "CV-KF");
mainCase.caMetrics = computeTrackingMetrics(mainCase.truth, mainCase.caResult, "CA-KF");

results.mainCase = mainCase;
results.truth = mainCase.truth;
results.measurements = mainCase.measurements;
results.cvResult = mainCase.cvResult;
results.caResult = mainCase.caResult;
results.cvMetrics = mainCase.cvMetrics;
results.caMetrics = mainCase.caMetrics;
end
