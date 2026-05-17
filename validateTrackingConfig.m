function validateTrackingConfig(cfg)
%VALIDATETRACKINGCONFIG 检查配置结构体是否满足仿真与滤波的基本要求。
%   本函数在任何实际计算前执行，用于尽早发现以下问题：
%   1. 仿真步长、仿真长度非法；
%   2. 测量噪声、过程噪声或初始标准差为非正值；
%   3. 初始状态维数与滤波器状态维数不匹配；
%   4. 测量采样周期与仿真步长不兼容。

if ~isfield(cfg, "simulation")
    error("Configuration must include a simulation section.");
end

if cfg.simulation.dt <= 0
    error("Simulation sample time dt must be positive.");
end

if cfg.simulation.numSteps < 100
    error("Simulation numSteps must be at least 100.");
end

% 逐个场景做独立检查，避免某一场景配置问题被其他场景掩盖。
scenarioNames = fieldnames(cfg.scenarios);
for idx = 1:numel(scenarioNames)
    validateScenario(cfg.scenarios.(scenarioNames{idx}), scenarioNames{idx}, cfg.simulation.dt);
end

if cfg.analysis.monteCarloRuns < 1
    error("Monte Carlo run count must be positive.");
end
end

function validateScenario(scenarioCfg, scenarioName, simulationDt)
%VALIDATESCENARIO 检查单个场景中的量测配置、雷达配置和滤波器配置。
if isfield(scenarioCfg, "measurement")
    if scenarioCfg.measurement.sigmaPosition <= 0
        error("Scenario %s has non-positive position measurement sigma.", scenarioName);
    end
    validateSamplePeriod(scenarioCfg.measurement, scenarioName, "measurement", simulationDt);
end

if isfield(scenarioCfg, "radarMeasurement")
    if scenarioCfg.radarMeasurement.sigmaRange <= 0 || scenarioCfg.radarMeasurement.sigmaBearing <= 0
        error("Scenario %s has non-positive radar noise parameters.", scenarioName);
    end
    if ~isfield(scenarioCfg.radarMeasurement, "sensorPosition") || ...
            numel(scenarioCfg.radarMeasurement.sensorPosition) ~= 2
        error("Scenario %s radarMeasurement sensorPosition must be a 2-element vector.", scenarioName);
    end
    validateSamplePeriod(scenarioCfg.radarMeasurement, scenarioName, "radarMeasurement", simulationDt);
end

% 统一遍历所有可能的滤波器配置，逐项验证数值合法性。
filterNames = {"cvFilter", "caFilter", "ekfFilter", "projectedCvFilter"};
for idx = 1:numel(filterNames)
    filterName = filterNames{idx};
    if ~isfield(scenarioCfg, filterName)
        continue;
    end

    filterCfg = scenarioCfg.(filterName);

    if isfield(filterCfg, "dt") && filterCfg.dt <= 0
        error("Scenario %s filter %s has non-positive dt.", scenarioName, filterName);
    end

    numericFields = {"measurementNoiseSigma", "rangeNoiseSigma", "bearingNoiseSigma", ...
        "initialPositionStd", "initialVelocityStd", "initialAccelerationStd", ...
        "sigmaAcceleration", "sigmaJerk"};
    for fieldIdx = 1:numel(numericFields)
        fieldName = numericFields{fieldIdx};
        if isfield(filterCfg, fieldName) && filterCfg.(fieldName) <= 0
            error("Scenario %s filter %s has non-positive %s.", scenarioName, filterName, fieldName);
        end
    end

    if isfield(filterCfg, "stateDimension") && ...
            (~isscalar(filterCfg.stateDimension) || filterCfg.stateDimension < 1)
        error("Scenario %s filter %s has invalid stateDimension.", scenarioName, filterName);
    end

    if isfield(filterCfg, "initializationMode")
        initializationMode = lower(string(filterCfg.initializationMode));
        if ~any(initializationMode == ["measurement", "explicit"])
            error("Scenario %s filter %s has unsupported initializationMode %s.", ...
                scenarioName, filterName, filterCfg.initializationMode);
        end
    end

    % 期望状态维数来自显式 stateDimension，若缺失则由滤波器类型推断。
    expectedDimension = resolveExpectedDimension(filterName, filterCfg);

    if isfield(filterCfg, "initialStateEstimate") && ~isempty(filterCfg.initialStateEstimate) ...
            && numel(filterCfg.initialStateEstimate) ~= expectedDimension
        error("Scenario %s filter %s initialStateEstimate size mismatch. Expected %d values.", ...
            scenarioName, filterName, expectedDimension);
    end

    if isfield(filterCfg, "initialStateStdVector") && ~isempty(filterCfg.initialStateStdVector)
        if numel(filterCfg.initialStateStdVector) ~= expectedDimension
            error("Scenario %s filter %s initialStateStdVector size mismatch. Expected %d values.", ...
                scenarioName, filterName, expectedDimension);
        end
        if ~all(isfinite(filterCfg.initialStateStdVector)) || any(filterCfg.initialStateStdVector <= 0)
            error("Scenario %s filter %s initialStateStdVector must be finite and positive.", ...
                scenarioName, filterName);
        end
    end
end
end

function validateSamplePeriod(measurementCfg, scenarioName, measurementKind, simulationDt)
%VALIDATESAMPLEPERIOD 检查量测采样周期是否为仿真步长的正整数倍。
if ~isfield(measurementCfg, "samplePeriod")
    return;
end

samplePeriod = measurementCfg.samplePeriod;
if ~isscalar(samplePeriod) || ~isfinite(samplePeriod) || samplePeriod <= 0
    error("Scenario %s %s samplePeriod must be a finite positive scalar.", scenarioName, measurementKind);
end

multiple = samplePeriod / simulationDt;
if abs(multiple - round(multiple)) > 1e-9
    error("Scenario %s %s samplePeriod must be an integer multiple of simulation dt.", ...
        scenarioName, measurementKind);
end
end

function expectedDimension = resolveExpectedDimension(filterName, filterCfg)
%RESOLVEEXPECTEDDIMENSION 解析滤波器的状态维数。
%   若配置中已经给出 stateDimension，则优先采用；
%   否则根据滤波器类别使用课程作业中的默认维数：
%   CV / 投影 CV / EKF 为 4 维，CA 为 6 维。
if isfield(filterCfg, "stateDimension") && ~isempty(filterCfg.stateDimension)
    expectedDimension = double(filterCfg.stateDimension);
    return;
end

switch filterName
    case {"cvFilter", "projectedCvFilter", "ekfFilter"}
        expectedDimension = 4;
    case "caFilter"
        expectedDimension = 6;
    otherwise
        expectedDimension = 4;
end
end
