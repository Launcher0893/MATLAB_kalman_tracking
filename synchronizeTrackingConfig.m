function cfg = synchronizeTrackingConfig(cfg)
%SYNCHRONIZETRACKINGCONFIG 同步用户修改后的派生配置字段。
%   该函数用于在脚本入口和 GUI 入口中统一修正配置之间的依赖关系，确保：
%   1. 测量采样周期与仿真步长保持可兼容关系；
%   2. 各滤波器的 dt 与当前仿真步长一致；
%   3. 量测噪声、雷达噪声和传感器位置同步传播到滤波器配置；
%   4. 顶层兼容字段和 Monte Carlo 配置与 scenarios.* 配置保持一致。

cfg = syncMainCase(cfg);
cfg = syncModelMismatch(cfg);
cfg = syncNonlinearObservation(cfg);

% 兼容旧版接口：将主案例配置镜像到顶层字段。
cfg.truthModel = cfg.scenarios.mainCase.truthModel;
cfg.measurement = cfg.scenarios.mainCase.measurement;
cfg.radarMeasurement = cfg.scenarios.mainCase.radarMeasurement;
cfg.cvFilter = cfg.scenarios.mainCase.cvFilter;
cfg.caFilter = cfg.scenarios.mainCase.caFilter;
cfg.ekfFilter = cfg.scenarios.mainCase.ekfFilter;

% 让分析模块中的 Monte Carlo 次数与 monteCarlo 子结构保持同步。
cfg.analysis.monteCarloRuns = cfg.monteCarlo.numRuns;
end

function cfg = syncMainCase(cfg)
%SYNCMAINCASE 同步主案例中的量测周期和滤波器参数。
cfg.scenarios.mainCase.measurement.samplePeriod = resolveSamplePeriod( ...
    cfg.scenarios.mainCase.measurement, cfg.simulation.dt);
cfg.scenarios.mainCase.radarMeasurement.samplePeriod = resolveSamplePeriod( ...
    cfg.scenarios.mainCase.radarMeasurement, cfg.simulation.dt);

cfg.scenarios.mainCase.cvFilter.dt = cfg.simulation.dt;
cfg.scenarios.mainCase.cvFilter.measurementNoiseSigma = ...
    cfg.scenarios.mainCase.measurement.sigmaPosition;

cfg.scenarios.mainCase.caFilter.dt = cfg.simulation.dt;
cfg.scenarios.mainCase.caFilter.measurementNoiseSigma = ...
    cfg.scenarios.mainCase.measurement.sigmaPosition;

cfg.scenarios.mainCase.ekfFilter.dt = cfg.simulation.dt;
cfg.scenarios.mainCase.ekfFilter.rangeNoiseSigma = ...
    cfg.scenarios.mainCase.radarMeasurement.sigmaRange;
cfg.scenarios.mainCase.ekfFilter.bearingNoiseSigma = ...
    cfg.scenarios.mainCase.radarMeasurement.sigmaBearing;
cfg.scenarios.mainCase.ekfFilter.sensorPosition = ...
    cfg.scenarios.mainCase.radarMeasurement.sensorPosition;
end

function cfg = syncModelMismatch(cfg)
%SYNCMODELMISMATCH 同步模型失配案例中的线性量测和滤波器参数。
cfg.scenarios.modelMismatch.measurement.samplePeriod = resolveSamplePeriod( ...
    cfg.scenarios.modelMismatch.measurement, cfg.simulation.dt);

cfg.scenarios.modelMismatch.cvFilter.dt = cfg.simulation.dt;
cfg.scenarios.modelMismatch.cvFilter.measurementNoiseSigma = ...
    cfg.scenarios.modelMismatch.measurement.sigmaPosition;

cfg.scenarios.modelMismatch.caFilter.dt = cfg.simulation.dt;
cfg.scenarios.modelMismatch.caFilter.measurementNoiseSigma = ...
    cfg.scenarios.modelMismatch.measurement.sigmaPosition;
end

function cfg = syncNonlinearObservation(cfg)
%SYNCNONLINEAROBSERVATION 同步非线性观测案例的线性基线、投影近似和 EKF 参数。
cfg.scenarios.nonlinearObservation.measurement.samplePeriod = resolveSamplePeriod( ...
    cfg.scenarios.nonlinearObservation.measurement, cfg.simulation.dt);
cfg.scenarios.nonlinearObservation.radarMeasurement.samplePeriod = resolveSamplePeriod( ...
    cfg.scenarios.nonlinearObservation.radarMeasurement, cfg.simulation.dt);

cfg.scenarios.nonlinearObservation.cvFilter.dt = cfg.simulation.dt;
cfg.scenarios.nonlinearObservation.cvFilter.measurementNoiseSigma = ...
    cfg.scenarios.nonlinearObservation.measurement.sigmaPosition;

cfg.scenarios.nonlinearObservation.projectedCvFilter.dt = cfg.simulation.dt;
cfg.scenarios.nonlinearObservation.projectedCvFilter.measurementNoiseSigma = ...
    cfg.scenarios.nonlinearObservation.projectedMeasurementNoiseSigma;

cfg.scenarios.nonlinearObservation.ekfFilter.dt = cfg.simulation.dt;
cfg.scenarios.nonlinearObservation.ekfFilter.rangeNoiseSigma = ...
    cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaRange;
cfg.scenarios.nonlinearObservation.ekfFilter.bearingNoiseSigma = ...
    cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaBearing;
cfg.scenarios.nonlinearObservation.ekfFilter.sensorPosition = ...
    cfg.scenarios.nonlinearObservation.radarMeasurement.sensorPosition;
end

function samplePeriod = resolveSamplePeriod(measurementCfg, defaultDt)
%RESOLVESAMPLEPERIOD 解析量测采样周期；若用户未设置，则默认等于仿真步长。
if isfield(measurementCfg, "samplePeriod") && ~isempty(measurementCfg.samplePeriod)
    samplePeriod = measurementCfg.samplePeriod;
else
    samplePeriod = defaultDt;
end
end
