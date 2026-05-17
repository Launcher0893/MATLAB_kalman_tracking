function [stateEstimate, predictedState, covarianceHistory, innovationCovarianceHistory] = ...
    applyDivergenceFallback(stateEstimate, predictedState, covarianceHistory, innovationCovarianceHistory, divergenceStep)
%APPLYDIVERGENCEFALLBACK 在滤波发散后冻结输出历史。
%   当滤波过程中检测到协方差非正定或状态出现非有限值时，后续结果已经不再
%   可信。为了避免绘图、统计和导出阶段因 NaN / 空数据直接失败，本函数将
%   divergenceStep 之后的历史全部填充为“最后一个有效时刻”的结果。

numSteps = size(stateEstimate, 2);
lastValidStep = max(divergenceStep - 1, 1);

if divergenceStep > numSteps || lastValidStep < 1
    return;
end

% 将最后一个有效时刻的结果复制到后续全部时刻，保证后处理可继续运行。
stateEstimate(:, divergenceStep:end) = stateEstimate(:, lastValidStep);
predictedState(:, divergenceStep:end) = predictedState(:, lastValidStep);
covarianceHistory(:, :, divergenceStep:end) = repmat( ...
    covarianceHistory(:, :, lastValidStep), 1, 1, numSteps - divergenceStep + 1);
innovationCovarianceHistory(:, :, divergenceStep:end) = repmat( ...
    innovationCovarianceHistory(:, :, lastValidStep), 1, 1, numSteps - divergenceStep + 1);
end
