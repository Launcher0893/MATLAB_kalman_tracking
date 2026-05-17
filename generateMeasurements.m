function measurements = generateMeasurements(truth, measurementCfg)
%GENERATEMEASUREMENTS 生成带高斯白噪声的线性位置量测。
%   MEASUREMENTS = GENERATEMEASUREMENTS(TRUTH, MEASUREMENTCFG) 在真实二维位置
%   序列上叠加零均值高斯白噪声，并根据 samplePeriod 构造稀疏采样。
%
%   输出结构中同时保留：
%   1. zFull：每个仿真时刻都有值的完整量测；
%   2. z：只在有效采样时刻保留量测，其余位置用 NaN 标记；
%   3. validMask：说明哪些时刻发生了真实量测更新。

numSteps = numel(truth.time);

switch lower(measurementCfg.type)
    case "position2d"
        % 线性观测模型直接观测二维位置，因此观测噪声协方差是 2x2 对角阵。
        R = (measurementCfg.sigmaPosition ^ 2) * eye(2);
        noise = chol(R, "lower") * randn(2, numSteps);
        zFull = truth.position + noise;
    otherwise
        error("Unsupported measurement type: %s", measurementCfg.type);
end

% 若用户没有显式给出量测周期，则默认等于仿真步长。
if isfield(measurementCfg, "samplePeriod")
    requestedSamplePeriod = measurementCfg.samplePeriod;
else
    requestedSamplePeriod = truth.time(min(2, numSteps)) - truth.time(1);
end

% 构造有效量测时刻掩码，模拟传感器低频采样或丢帧场景。
[validMask, effectiveSamplePeriod, sampleStep] = ...
    buildMeasurementSchedule(truth.time, requestedSamplePeriod);
z = zFull;
z(:, ~validMask) = NaN;

measurements.z = z;
measurements.zFull = zFull;
measurements.R = R;
measurements.time = truth.time;
measurements.type = measurementCfg.type;
measurements.sigmaPosition = measurementCfg.sigmaPosition;
measurements.validMask = validMask;
measurements.samplePeriod = effectiveSamplePeriod;
measurements.sampleStep = sampleStep;
end
