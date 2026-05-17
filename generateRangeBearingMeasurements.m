function measurements = generateRangeBearingMeasurements(truth, measurementCfg)
%GENERATERANGEBEARINGMEASUREMENTS 生成雷达距离-方位非线性量测。
%   MEASUREMENTS = GENERATERANGEBEARINGMEASUREMENTS(TRUTH, MEASUREMENTCFG)
%   将真实目标位置从直角坐标转换到雷达极坐标系，并叠加高斯白噪声。
%
%   输出同时保留：
%   1. zFull：完整的距离-方位量测；
%   2. z：按采样周期抽样并对缺失时刻填充 NaN 的量测；
%   3. cartesianMeasurement / cartesianMeasurementFull：用于投影近似法的等效直角坐标量测；
%   4. trueMeasurement：无噪声的真实距离-方位值。

sensorPosition = measurementCfg.sensorPosition(:);
dx = truth.position(1, :) - sensorPosition(1);
dy = truth.position(2, :) - sensorPosition(2);

% 无噪声的真实雷达量测：距离和方位角。
trueRange = hypot(dx, dy);
trueBearing = atan2(dy, dx);

% 在距离与方位角上叠加高斯白噪声。
measuredRange = trueRange + measurementCfg.sigmaRange * randn(1, numel(trueRange));
measuredBearing = wrapToPiLocal(trueBearing + measurementCfg.sigmaBearing * randn(1, numel(trueBearing)));

% 将带噪极坐标量测重新投影到直角坐标，供“投影后线性 KF”使用。
cartesianMeasurementFull = [sensorPosition(1) + measuredRange .* cos(measuredBearing);
                            sensorPosition(2) + measuredRange .* sin(measuredBearing)];

if isfield(measurementCfg, "samplePeriod")
    requestedSamplePeriod = measurementCfg.samplePeriod;
else
    requestedSamplePeriod = truth.time(min(2, numel(truth.time))) - truth.time(1);
end

[validMask, effectiveSamplePeriod, sampleStep] = ...
    buildMeasurementSchedule(truth.time, requestedSamplePeriod);

% 对没有量测更新的时刻用 NaN 占位，以模拟低频量测场景。
z = [measuredRange; measuredBearing];
z(:, ~validMask) = NaN;
cartesianMeasurement = cartesianMeasurementFull;
cartesianMeasurement(:, ~validMask) = NaN;

measurements.z = z;
measurements.zFull = [measuredRange; measuredBearing];
measurements.cartesianMeasurement = cartesianMeasurement;
measurements.cartesianMeasurementFull = cartesianMeasurementFull;
measurements.trueMeasurement = [trueRange; trueBearing];
measurements.sensorPosition = sensorPosition;
measurements.R = diag([measurementCfg.sigmaRange^2, measurementCfg.sigmaBearing^2]);
measurements.time = truth.time;
measurements.type = measurementCfg.type;
measurements.validMask = validMask;
measurements.samplePeriod = effectiveSamplePeriod;
measurements.sampleStep = sampleStep;
end
