function metrics = computeTrackingMetrics(truth, estimate, label)
%COMPUTETRACKINGMETRICS 计算跟踪精度与一致性指标。
%   METRICS = COMPUTETRACKINGMETRICS(TRUTH, ESTIMATE, LABEL) 根据真实轨迹
%   与滤波估计结果，计算课程报告中常用的指标，包括：
%   1. 位置 RMSE、速度 RMSE；
%   2. 量测 RMSE；
%   3. 创新均值、创新方差；
%   4. 3σ 覆盖率；
%   5. NIS 均值；
%   6. 收敛步数与发散标记。

positionError = estimate.position - truth.position;
positionErrorNorm = vecnorm(positionError, 2, 1);

% -------------------- 位置误差统计 --------------------
metrics.label = label;
metrics.positionRMSE = sqrt(mean(sum(positionError .^ 2, 1)));
metrics.positionRMSE_total = metrics.positionRMSE;
metrics.positionRMSE_X = sqrt(mean(positionError(1, :) .^ 2));
metrics.positionRMSE_Y = sqrt(mean(positionError(2, :) .^ 2));
metrics.meanAbsError = mean(vecnorm(positionError, 2, 1));
metrics.cumulativePositionError = sum(positionErrorNorm);
metrics.maxPositionError = max(positionErrorNorm);

% -------------------- 速度误差统计 --------------------
if isfield(estimate, "velocity") && ~isempty(truth.velocity)
    velocityError = estimate.velocity - truth.velocity;
    metrics.velocityRMSE = sqrt(mean(sum(velocityError .^ 2, 1)));
    metrics.velocityRMSE_total = metrics.velocityRMSE;
else
    metrics.velocityRMSE = NaN;
    metrics.velocityRMSE_total = NaN;
end

% -------------------- 创新统计 --------------------
if isfield(estimate, "innovationHistory")
    innovationNorm = vecnorm(estimate.innovationHistory, 2, 1);
    validInnovationMask = all(isfinite(estimate.innovationHistory), 1);
    metrics.innovationMean = mean(innovationNorm(validInnovationMask), "omitnan");
    metrics.innovationStd = std(innovationNorm(validInnovationMask), "omitnan");
    if any(validInnovationMask)
        metrics.innovationMeanVec = mean(estimate.innovationHistory(:, validInnovationMask), 2, "omitnan");
    else
        metrics.innovationMeanVec = NaN(measurementsDimension(estimate), 1);
    end
    if nnz(validInnovationMask) >= 2
        metrics.innovationCov = cov(estimate.innovationHistory(:, validInnovationMask).');
    else
        metrics.innovationCov = NaN(measurementsDimension(estimate), measurementsDimension(estimate));
    end
else
    metrics.innovationMean = NaN;
    metrics.innovationStd = NaN;
    metrics.innovationMeanVec = NaN;
    metrics.innovationCov = NaN;
end

% -------------------- 量测 RMSE --------------------
measurementResidual = truth.position - truth.position;
% 优先使用等效直角坐标量测，以便线性量测与雷达量测可以统一比较。
if isfield(estimate, "measurementUsedCartesian")
    measurementResidual = estimate.measurementUsedCartesian - truth.position;
elseif isfield(estimate, "measurementUsed") && all(size(estimate.measurementUsed) == size(truth.position))
    measurementResidual = estimate.measurementUsed - truth.position;
end
validMeasurementMask = all(isfinite(measurementResidual), 1);
if any(validMeasurementMask)
    metrics.measurementRMSE = sqrt(mean(sum(measurementResidual(:, validMeasurementMask) .^ 2, 1), "omitnan"));
else
    metrics.measurementRMSE = NaN;
end

% -------------------- 3σ 覆盖率 --------------------
if isfield(estimate, "covarianceHistory") && ~isempty(estimate.covarianceHistory) ...
        && isfield(estimate, "positionStateIndices")
    [metrics.coverage3SigmaX, metrics.coverage3SigmaY] = ...
        computeCoverage3Sigma(positionError, estimate.covarianceHistory, estimate.positionStateIndices);
else
    metrics.coverage3SigmaX = NaN;
    metrics.coverage3SigmaY = NaN;
end

% -------------------- NIS 统计 --------------------
if isfield(estimate, "innovationHistory") && isfield(estimate, "innovationCovarianceHistory") ...
        && ~isempty(estimate.innovationCovarianceHistory)
    metrics.nisMean = computeNISMean(estimate.innovationHistory, estimate.innovationCovarianceHistory);
else
    metrics.nisMean = NaN;
end

% -------------------- 发散信息 --------------------
if isfield(estimate, "divergenceFlag")
    metrics.divergenceFlag = logical(estimate.divergenceFlag);
else
    metrics.divergenceFlag = false;
end

if isfield(estimate, "divergenceStep")
    metrics.divergenceStep = estimate.divergenceStep;
else
    metrics.divergenceStep = NaN;
end

% -------------------- 收敛步数统计 --------------------
if isfield(estimate, "settlingThreshold")
    threshold = estimate.settlingThreshold;
else
    threshold = 2 * max(1.0, metrics.measurementRMSE / sqrt(2));
end

if isfield(estimate, "settlingWindow")
    settlingWindow = estimate.settlingWindow;
else
    settlingWindow = 5;
end

% 收敛步数定义为：首次连续 settlingWindow 步误差均低于阈值的起始索引。
metrics.settlingStep = computeSettlingStep(positionErrorNorm, threshold, settlingWindow);
end

function [coverageX, coverageY] = computeCoverage3Sigma(positionError, covarianceHistory, positionStateIndices)
%COMPUTECOVERAGE3SIGMA 计算位置误差落入 ±3σ 区间的覆盖率。
numSteps = size(positionError, 2);
sigmaX = zeros(1, numSteps);
sigmaY = zeros(1, numSteps);

for idx = 1:numSteps
    sigmaX(idx) = sqrt(max(covarianceHistory(positionStateIndices(1), positionStateIndices(1), idx), 0));
    sigmaY(idx) = sqrt(max(covarianceHistory(positionStateIndices(2), positionStateIndices(2), idx), 0));
end

coverageX = mean(abs(positionError(1, :)) <= 3 * sigmaX);
coverageY = mean(abs(positionError(2, :)) <= 3 * sigmaY);
end

function nisMean = computeNISMean(innovationHistory, innovationCovarianceHistory)
%COMPUTENISMEAN 计算归一化创新平方（NIS）的均值。
%   NIS 常用于检验创新与创新协方差是否匹配，是滤波器一致性的常用指标。
numSteps = size(innovationHistory, 2);
nisValues = NaN(1, numSteps);
for idx = 1:numSteps
    innovation = innovationHistory(:, idx);
    innovationCovariance = innovationCovarianceHistory(:, :, idx);
    if all(isfinite(innovation), "all") && all(isfinite(innovationCovariance), "all") && ...
            rcond(innovationCovariance) > 1e-12
        nisValues(idx) = innovation' * (innovationCovariance \ innovation);
    end
end
nisMean = mean(nisValues, "omitnan");
end

function settlingStep = computeSettlingStep(positionErrorNorm, threshold, settlingWindow)
%COMPUTESETTLINGSTEP 计算误差首次稳定进入阈值范围的时刻。
settlingStep = NaN;
if numel(positionErrorNorm) < settlingWindow
    return;
end

for idx = 1:(numel(positionErrorNorm) - settlingWindow + 1)
    if all(positionErrorNorm(idx:(idx + settlingWindow - 1)) < threshold)
        settlingStep = idx;
        return;
    end
end
end

function dim = measurementsDimension(estimate)
%MEASUREMENTSDIMENSION 返回创新向量维数，用于构造占位 NaN。
if isfield(estimate, "innovationHistory") && ~isempty(estimate.innovationHistory)
    dim = size(estimate.innovationHistory, 1);
else
    dim = 1;
end
end
