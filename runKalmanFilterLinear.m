function result = runKalmanFilterLinear(measurements, model, x0, P0)
%RUNKALMANFILTERLINEAR 执行线性卡尔曼滤波的递推主循环。
%   RESULT = RUNKALMANFILTERLINEAR(MEASUREMENTS, MODEL, X0, P0)
%   根据给定的状态空间模型与初值，逐时刻执行标准线性 KF 的五个步骤：
%   1. 状态预测；
%   2. 协方差预测；
%   3. 卡尔曼增益计算；
%   4. 状态更新；
%   5. 协方差更新。
%
%   若某个时刻没有量测，则仅执行预测，不进行更新；
%   若检测到协方差失去正定性或状态出现非有限值，则触发发散保护。

z = measurements.z;
numSteps = size(z, 2);
stateDim = size(model.F, 1);
measurementDim = size(model.H, 1);

% 预分配历史量，便于后续绘图、指标统计与导出。
stateEstimate = zeros(stateDim, numSteps);
predictedState = zeros(stateDim, numSteps);
covarianceHistory = zeros(stateDim, stateDim, numSteps);
innovationHistory = NaN(measurementDim, numSteps);
gainHistory = zeros(stateDim, measurementDim, numSteps);
innovationCovarianceHistory = NaN(measurementDim, measurementDim, numSteps);

% xPosterior / PPosterior 表示上一时刻更新后的后验估计。
xPosterior = x0;
PPosterior = P0;
identityMatrix = eye(stateDim);
divergenceFlag = false;
divergenceStep = NaN;

% validMask 指示哪些时刻有有效量测；没有量测时只做时间更新。
if isfield(measurements, "validMask") && ~isempty(measurements.validMask)
    validMask = logical(measurements.validMask);
else
    validMask = all(isfinite(z), 1);
end

for k = 1:numSteps
    if k == 1
        % 第一个时刻直接采用初始后验，不额外做一次外推。
        xPrior = xPosterior;
        PPrior = PPosterior;
    else
        % 时间更新：按照状态转移矩阵预测下一时刻状态与协方差。
        xPrior = model.F * xPosterior;
        PPrior = model.F * PPosterior * model.F' + model.Q;
    end

    % 数值计算后协方差可能略微失去对称性，先对称化再做正定性检查。
    PPrior = (PPrior + PPrior') / 2;
    if ~isFinitePositiveDefinite(PPrior)
        divergenceFlag = true;
        divergenceStep = k;
        break;
    end

    predictedState(:, k) = xPrior;

    if validMask(k)
        % 量测更新：
        % innovation = 实际量测 - 预测量测
        innovation = z(:, k) - model.H * xPrior;
        innovationCovariance = model.H * PPrior * model.H' + model.R;
        innovationCovariance = (innovationCovariance + innovationCovariance') / 2;

        if ~isFinitePositiveDefinite(innovationCovariance)
            divergenceFlag = true;
            divergenceStep = k;
            break;
        end

        % 标准卡尔曼增益公式。
        kalmanGain = PPrior * model.H' / innovationCovariance;

        % 状态更新：根据创新修正先验估计。
        xPosterior = xPrior + kalmanGain * innovation;

        % 采用 Joseph 形式更新协方差，数值稳定性比简化公式更好。
        PPosterior = (identityMatrix - kalmanGain * model.H) * PPrior * ...
            (identityMatrix - kalmanGain * model.H)' + kalmanGain * model.R * kalmanGain';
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
        % 若当前没有量测，则后验估计直接等于先验估计。
        xPosterior = xPrior;
        PPosterior = PPrior;
    end

    stateEstimate(:, k) = xPosterior;
    covarianceHistory(:, :, k) = PPosterior;
end

% 一旦发散，后续时刻将冻结在最后一个有效结果，避免后处理阶段崩溃。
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
result.time = measurements.time;
result.validMask = validMask;
result.divergenceFlag = divergenceFlag;
result.divergenceStep = divergenceStep;
end
