function result = EKF_range_bearing(measurements, filterCfg)
%EKF_RANGE_BEARING 基于距离-方位量测执行扩展卡尔曼滤波。
%   RESULT = EKF_RANGE_BEARING(MEASUREMENTS, FILTERCFG) 针对二维 CV 状态模型，
%   处理雷达距离-方位非线性观测：
%       z = [range; bearing]
%
%   该函数完整实现 EKF 的预测与更新流程，并在每个时刻记录：
%   - 状态估计与预测值
%   - 协方差历史
%   - 创新与创新协方差
%   - 卡尔曼增益
%   - 发散标记

validateattributes(filterCfg.dt, {'numeric'}, {'scalar', 'real', 'finite', 'positive'});

% EKF 的状态传播仍采用线性 CV 模型，非线性只体现在观测方程上。
model = buildCVModel(filterCfg.dt, filterCfg.sigmaAcceleration, 1.0);
model.R = diag([filterCfg.rangeNoiseSigma^2, filterCfg.bearingNoiseSigma^2]);

sensorPosition = filterCfg.sensorPosition(:);
[xPosterior, PPosterior] = resolveFilterInitialization(measurements, filterCfg, "cv_rangebearing");
x0 = xPosterior;
P0 = PPosterior;

numSteps = size(measurements.z, 2);
stateDim = size(model.F, 1);
measurementDim = size(measurements.z, 1);
identityMatrix = eye(stateDim);

stateEstimate = zeros(stateDim, numSteps);
predictedState = zeros(stateDim, numSteps);
covarianceHistory = zeros(stateDim, stateDim, numSteps);
innovationHistory = NaN(measurementDim, numSteps);
gainHistory = zeros(stateDim, measurementDim, numSteps);
innovationCovarianceHistory = NaN(measurementDim, measurementDim, numSteps);
divergenceFlag = false;
divergenceStep = NaN;

if isfield(measurements, "validMask") && ~isempty(measurements.validMask)
    validMask = logical(measurements.validMask);
else
    validMask = all(isfinite(measurements.z), 1);
end

for k = 1:numSteps
    if k == 1
        xPrior = xPosterior;
        PPrior = PPosterior;
    else
        % 预测步骤：状态传播是线性的，因此与普通 CV-KF 相同。
        xPrior = model.F * xPosterior;
        PPrior = model.F * PPosterior * model.F' + model.Q;
    end

    if ~isFinitePositiveDefinite(PPrior)
        divergenceFlag = true;
        divergenceStep = k;
        break;
    end

    predictedState(:, k) = xPrior;

    if validMask(k)
        % 观测预测与雅可比计算：这是 EKF 区别于线性 KF 的关键。
        [zPredicted, H] = nonlinearMeasurementModel(xPrior, sensorPosition);
        innovation = measurements.z(:, k) - zPredicted;
        % 方位角是周期量，创新必须回卷到 [-pi, pi]。
        innovation(2) = wrapToPiLocal(innovation(2));

        innovationCovariance = H * PPrior * H' + model.R;
        innovationCovariance = (innovationCovariance + innovationCovariance') / 2;
        if ~isFinitePositiveDefinite(innovationCovariance)
            divergenceFlag = true;
            divergenceStep = k;
            break;
        end

        kalmanGain = PPrior * H' / innovationCovariance;
        xPosterior = xPrior + kalmanGain * innovation;
        PPosterior = (identityMatrix - kalmanGain * H) * PPrior * ...
            (identityMatrix - kalmanGain * H)' + kalmanGain * model.R * kalmanGain';
        PPosterior = (PPosterior + PPosterior') / 2;

        if ~all(isfinite(xPosterior)) || ~isFinitePositiveDefinite(PPosterior)
            divergenceFlag = true;
            divergenceStep = k;
            break;
        end

        innovationHistory(:, k) = innovation;
        gainHistory(:, :, k) = kalmanGain;
        innovationCovarianceHistory(:, :, k) = innovationCovariance;
    else
        % 没有量测时只做预测，不做校正。
        xPosterior = xPrior;
        PPosterior = PPrior;
    end

    stateEstimate(:, k) = xPosterior;
    covarianceHistory(:, :, k) = PPosterior;
end

if divergenceFlag
    [stateEstimate, predictedState, covarianceHistory, innovationCovarianceHistory] = ...
        applyDivergenceFallback(stateEstimate, predictedState, covarianceHistory, innovationCovarianceHistory, divergenceStep);
end

result.stateEstimate = stateEstimate;
result.predictedState = predictedState;
result.covarianceHistory = covarianceHistory;
result.innovationHistory = innovationHistory;
result.gainHistory = gainHistory;
result.innovationCovarianceHistory = innovationCovarianceHistory;
result.position = stateEstimate([1, 3], :);
result.velocity = stateEstimate([2, 4], :);
result.positionStateIndices = [1, 3];
result.velocityStateIndices = [2, 4];
result.time = measurements.time;
result.validMask = validMask;
result.sensorPosition = sensorPosition;
result.modelName = "EKF-CV-RangeBearing";
result.divergenceFlag = divergenceFlag;
result.divergenceStep = divergenceStep;
result.initialStateEstimate = x0;
result.initialCovariance = P0;
end

function [zPredicted, H] = nonlinearMeasurementModel(stateVector, sensorPosition)
%NONLINEARMEASUREMENTMODEL 雷达距离-方位观测模型及其雅可比矩阵。
%   对 CV 状态 [x; vx; y; vy]，雷达只观测位置分量。
dx = stateVector(1) - sensorPosition(1);
dy = stateVector(3) - sensorPosition(2);
rangeSquared = max(dx^2 + dy^2, 1e-8);
rangeValue = sqrt(rangeSquared);

zPredicted = [rangeValue;
              atan2(dy, dx)];

H = zeros(2, 4);
H(1, 1) = dx / rangeValue;
H(1, 3) = dy / rangeValue;
H(2, 1) = -dy / rangeSquared;
H(2, 3) = dx / rangeSquared;
end
