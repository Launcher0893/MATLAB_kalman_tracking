function [x0, P0] = resolveFilterInitialization(measurements, filterCfg, initializationKind)
%RESOLVEFILTERINITIALIZATION 构造 KF / EKF 的初始状态与初始协方差。
%   [X0, P0] = RESOLVEFILTERINITIALIZATION(MEASUREMENTS, FILTERCFG, KIND)
%   支持两种初始化方式：
%   1. measurement：由首个有效量测自动构造初始位置，速度/加速度置零；
%   2. explicit：完全采用配置中给定的初始状态估计。
%
%   initializationKind 用来区分不同滤波器的状态维数与量测解释方式：
%   - cv_linear
%   - ca_linear
%   - cv_rangebearing
%   - ca_rangebearing

initializationMode = "measurement";
if isfield(filterCfg, "initializationMode") && strlength(string(filterCfg.initializationMode)) > 0
    initializationMode = lower(string(filterCfg.initializationMode));
end

% 先解析状态维数和每一维状态的标准差，再构造 P0。
stateDimension = resolveStateDimension(filterCfg, initializationKind);
stateStdVector = resolveInitialStateStdVector(filterCfg, stateDimension);

switch initializationMode
    case "measurement"
        % measurement 模式下，初始位置由首个有效量测给出，其余状态量置零。
        measurement0 = getFirstValidMeasurement(measurements);
        x0 = buildMeasurementBasedState(measurement0, filterCfg, initializationKind);

    case "explicit"
        if ~isfield(filterCfg, "initialStateEstimate") || isempty(filterCfg.initialStateEstimate)
            error("Filter configuration is missing initialStateEstimate for explicit initialization.");
        end
        x0 = filterCfg.initialStateEstimate(:);

    otherwise
        error("Unsupported initialization mode: %s", initializationMode);
end

% 检查初始状态维数，防止后续矩阵乘法出现隐蔽错误。
if numel(x0) ~= stateDimension
    error("Initial state dimension mismatch for %s. Expected %d entries, got %d.", ...
        initializationKind, stateDimension, numel(x0));
end

% 初始协方差矩阵采用对角形式，表示不同状态分量初始独立。
P0 = diag(stateStdVector .^ 2);
end

function x0 = buildMeasurementBasedState(measurement0, filterCfg, initializationKind)
%BUILDMEASUREMENTBASEDSTATE 根据首个有效量测构造初始状态。
%   线性量测下 measurement0 是二维位置；
%   雷达量测下 measurement0 是 [距离; 方位角]，需要先还原成直角坐标位置。
switch initializationKind
    case "cv_linear"
        x0 = [measurement0(1); 0; measurement0(2); 0];

    case "ca_linear"
        x0 = [measurement0(1); 0; 0; measurement0(2); 0; 0];

    case "cv_rangebearing"
        sensorPosition = filterCfg.sensorPosition(:);
        initialPosition = sensorPosition + [measurement0(1) * cos(measurement0(2)); ...
                                            measurement0(1) * sin(measurement0(2))];
        x0 = [initialPosition(1); 0; initialPosition(2); 0];

    case "ca_rangebearing"
        sensorPosition = filterCfg.sensorPosition(:);
        initialPosition = sensorPosition + [measurement0(1) * cos(measurement0(2)); ...
                                            measurement0(1) * sin(measurement0(2))];
        x0 = [initialPosition(1); 0; 0; initialPosition(2); 0; 0];

    otherwise
        error("Unsupported initialization kind: %s", initializationKind);
end
end

function measurement0 = getFirstValidMeasurement(measurements)
%GETFIRSTVALIDMEASUREMENT 获取量测序列中第一个有效量测向量。
if isfield(measurements, "validMask") && ~isempty(measurements.validMask)
    validIndex = find(measurements.validMask, 1, "first");
else
    validIndex = find(all(isfinite(measurements.z), 1), 1, "first");
end

if isempty(validIndex)
    error("Measurements do not contain any valid samples for initialization.");
end

measurement0 = measurements.z(:, validIndex);
if ~all(isfinite(measurement0))
    error("First valid measurement contains non-finite values.");
end
end

function stateStdVector = resolveInitialStateStdVector(filterCfg, stateDimension)
%RESOLVEINITIALSTATESTDVECTOR 解析初始状态标准差向量。
%   优先使用显式给定的 initialStateStdVector；
%   若未给定，则根据位置、速度、加速度标准差拼接成完整向量。
if isfield(filterCfg, "initialStateStdVector") && ~isempty(filterCfg.initialStateStdVector)
    stateStdVector = filterCfg.initialStateStdVector(:);
else
    switch stateDimension
        case 4
            stateStdVector = [filterCfg.initialPositionStd; filterCfg.initialVelocityStd; ...
                              filterCfg.initialPositionStd; filterCfg.initialVelocityStd];
        case 6
            stateStdVector = [filterCfg.initialPositionStd; filterCfg.initialVelocityStd; filterCfg.initialAccelerationStd; ...
                              filterCfg.initialPositionStd; filterCfg.initialVelocityStd; filterCfg.initialAccelerationStd];
        otherwise
            error("Unsupported state dimension: %d", stateDimension);
    end
end

if numel(stateStdVector) ~= stateDimension
    error("initialStateStdVector length mismatch. Expected %d entries, got %d.", ...
        stateDimension, numel(stateStdVector));
end
end

function stateDimension = resolveStateDimension(filterCfg, initializationKind)
%RESOLVESTATEDIMENSION 解析当前滤波器的状态维数。
if isfield(filterCfg, "stateDimension") && ~isempty(filterCfg.stateDimension)
    stateDimension = double(filterCfg.stateDimension);
    return;
end

switch initializationKind
    case {"cv_linear", "cv_rangebearing"}
        stateDimension = 4;
    case {"ca_linear", "ca_rangebearing"}
        stateDimension = 6;
    otherwise
        error("Unsupported initialization kind: %s", initializationKind);
end
end
