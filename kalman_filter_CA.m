function result = kalman_filter_CA(measurements, filterCfg)
%KALMAN_FILTER_CA 基于匀加速模型执行线性卡尔曼滤波。
%   RESULT = KALMAN_FILTER_CA(MEASUREMENTS, FILTERCFG) 面向二维位置量测，
%   使用 CA 状态模型 [x; vx; ax; y; vy; ay] 完成：
%   1. 模型矩阵构造；
%   2. 初始状态与协方差解析；
%   3. 线性 KF 递推；
%   4. 提取位置、速度、加速度估计。

% 根据 dt、jerk 噪声和量测噪声构造 CA 状态空间模型。
model = buildCAModel(filterCfg.dt, filterCfg.sigmaJerk, filterCfg.measurementNoiseSigma);

% 初值可由首个有效量测自动生成，也可由用户显式指定。
[x0, P0] = resolveFilterInitialization(measurements, filterCfg, "ca_linear");

result = runKalmanFilterLinear(measurements, model, x0, P0);

% 便于后续计算和绘图，将 6 维状态拆分成物理量字段。
result.position = result.stateEstimate([1, 4], :);
result.velocity = result.stateEstimate([2, 5], :);
result.acceleration = result.stateEstimate([3, 6], :);
result.positionStateIndices = [1, 4];
result.velocityStateIndices = [2, 5];
result.modelName = "CA";
result.model = model;
result.initialStateEstimate = x0;
result.initialCovariance = P0;
end
