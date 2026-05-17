function result = kalman_filter_CV(measurements, filterCfg)
%KALMAN_FILTER_CV 基于匀速模型执行线性卡尔曼滤波。
%   RESULT = KALMAN_FILTER_CV(MEASUREMENTS, FILTERCFG) 面向二维位置量测，
%   使用 CV 状态模型 [x; vx; y; vy] 完成：
%   1. 模型矩阵构造；
%   2. 初始状态与协方差解析；
%   3. 线性 KF 递推；
%   4. 将状态估计拆分为位置、速度等便于后处理的字段。

% 根据 dt、过程噪声和量测噪声构造线性状态空间模型。
model = buildCVModel(filterCfg.dt, filterCfg.sigmaAcceleration, filterCfg.measurementNoiseSigma);

% 初值既支持显式给定，也支持根据首个有效量测自动生成。
[x0, P0] = resolveFilterInitialization(measurements, filterCfg, "cv_linear");

% 线性 KF 的递推核心复用公共实现。
result = runKalmanFilterLinear(measurements, model, x0, P0);

% 从完整状态向量中提取更直观的物理量，供绘图和指标计算使用。
result.position = result.stateEstimate([1, 3], :);
result.velocity = result.stateEstimate([2, 4], :);
result.positionStateIndices = [1, 3];
result.velocityStateIndices = [2, 4];
result.modelName = "CV";
result.model = model;
result.initialStateEstimate = x0;
result.initialCovariance = P0;
end
