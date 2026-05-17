function result = extendedKalmanFilterCA_RangeBearing(measurements, filterCfg)
%EXTENDEDKALMANFILTERCA_RANGEBEARING 基于 CA 状态模型的距离-方位 EKF。
%   RESULT = EXTENDEDKALMANFILTERCA_RANGEBEARING(MEASUREMENTS, FILTERCFG)
%   与 EKF_range_bearing 类似，只是状态从 4 维 CV 扩展为 6 维 CA：
%       [x; vx; ax; y; vy; ay]
%
%   当前项目主流程未直接使用该函数，但它保留了 CA 状态下处理雷达非线性
%   观测的完整实现，便于扩展实验或后续对比。

validateattributes(filterCfg.dt, {'numeric'}, {'scalar', 'real', 'finite', 'positive'});

% 状态传播采用 CA 模型，观测仍为距离-方位雷达量测。
model = buildCAModel(filterCfg.dt, filterCfg.sigmaJerk, 1.0);
model.R = diag([filterCfg.rangeNoiseSigma^2, filterCfg.bearingNoiseSigma^2]);

sensorPosition = filterCfg.sensorPosition(:);
[xPosterior, PPosterior] = resolveFilterInitialization(measurements, filterCfg, "ca_rangebearing");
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
        [zPredicted, H] = nonlinearMeasurementModel(xPrior, sensorPosition);
        innovation = measurements.z(:, k) - zPredicted;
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
result.position = stateEstimate([1, 4], :);
result.velocity = stateEstimate([2, 5], :);
result.acceleration = stateEstimate([3, 6], :);
result.positionStateIndices = [1, 4];
result.velocityStateIndices = [2, 5];
result.time = measurements.time;
result.validMask = validMask;
result.sensorPosition = sensorPosition;
result.modelName = "EKF-CA-RangeBearing";
result.divergenceFlag = divergenceFlag;
result.divergenceStep = divergenceStep;
result.initialStateEstimate = x0;
result.initialCovariance = P0;
end

function [zPredicted, H] = nonlinearMeasurementModel(stateVector, sensorPosition)
%NONLINEARMEASUREMENTMODEL CA 状态下的雷达观测模型与雅可比矩阵。
%   6 维状态中只有位置分量 x 和 y 会进入距离-方位观测方程。
dx = stateVector(1) - sensorPosition(1);
dy = stateVector(4) - sensorPosition(2);
rangeSquared = max(dx^2 + dy^2, 1e-8);
rangeValue = sqrt(rangeSquared);

zPredicted = [rangeValue;
              atan2(dy, dx)];

H = zeros(2, 6);
H(1, 1) = dx / rangeValue;
H(1, 4) = dy / rangeValue;
H(2, 1) = -dy / rangeSquared;
H(2, 4) = dx / rangeSquared;
end
