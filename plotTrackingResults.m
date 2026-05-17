function plotTrackingResults(mainCase, cfg)
%PLOTTRACKINGRESULTS 绘制主案例线性跟踪结果图。
%   本函数输出两类图：
%   1. 轨迹对比图：真实轨迹、量测点、CV-KF 与 CA-KF 估计；
%   2. 误差诊断图：位置误差、x 方向误差、创新以及速度估计。

lineWidth = cfg.plotStyle.lineWidth;
truth = mainCase.truth;
measurements = mainCase.measurements;
cvResult = mainCase.cvResult;
caResult = mainCase.caResult;
cvMetrics = mainCase.cvMetrics;
caMetrics = mainCase.caMetrics;
fontName = cfg.plotStyle.fontName;
validMeasurementMask = measurements.validMask;

% 图 1：主案例二维轨迹对比。
figure("Name", "主案例线性跟踪结果", "Color", "w", "Tag", "main_linear_tracking_result");
plot(truth.position(1, :), truth.position(2, :), "k-", "LineWidth", lineWidth + 0.4);
hold on;
scatter(measurements.z(1, validMeasurementMask), measurements.z(2, validMeasurementMask), 12, [0.72, 0.72, 0.72], "filled");
plot(cvResult.position(1, :), cvResult.position(2, :), "b-", "LineWidth", lineWidth);
plot(caResult.position(1, :), caResult.position(2, :), "r--", "LineWidth", lineWidth);
grid on;
axis equal;
xlabel("x 位置 (m)", "FontName", fontName);
ylabel("y 位置 (m)", "FontName", fontName);
title("主案例：CV 真值与线性位置观测", "FontName", fontName);
legend("真实轨迹", "量测点", "CV-KF", "CA-KF", "Location", "southwest");
set(gca, "FontName", fontName);

% 图 2：主案例误差诊断图，使用四个子图展示不同维度的性能。
figure("Name", "主案例误差诊断", "Color", "w", "Tag", "main_linear_error_diagnostics");
tiledlayout(2, 2);

% 子图 1：位置误差范数。
nexttile;
plot(truth.time, vecnorm(cvResult.position - truth.position, 2, 1), "b-", "LineWidth", lineWidth);
hold on;
plot(truth.time, vecnorm(caResult.position - truth.position, 2, 1), "r--", "LineWidth", lineWidth);
grid on;
xlabel("时间 (s)", "FontName", fontName);
ylabel("位置误差范数 (m)", "FontName", fontName);
title("位置误差随时间变化", "FontName", fontName);
legend(sprintf("CV-KF RMSE = %.2f m", cvMetrics.positionRMSE), ...
    sprintf("CA-KF RMSE = %.2f m", caMetrics.positionRMSE), "Location", "best");
set(gca, "FontName", fontName);

% 子图 2：x 方向误差，便于观察估计偏差与量测误差的差异。
nexttile;
plot(truth.time(validMeasurementMask), measurements.z(1, validMeasurementMask) - truth.position(1, validMeasurementMask), ...
    "Color", [0.7, 0.7, 0.7], "LineWidth", 1.0);
hold on;
plot(truth.time, cvResult.position(1, :) - truth.position(1, :), "b-", "LineWidth", lineWidth);
plot(truth.time, caResult.position(1, :) - truth.position(1, :), "r--", "LineWidth", lineWidth);
grid on;
xlabel("时间 (s)", "FontName", fontName);
ylabel("x 方向误差 (m)", "FontName", fontName);
title("x 方向估计误差", "FontName", fontName);
legend("量测误差", "CV-KF", "CA-KF", "Location", "best");
set(gca, "FontName", fontName);

% 子图 3：创新范数，可用于观察滤波器对量测的修正强弱。
nexttile;
plot(truth.time, vecnorm(fillmissing(cvResult.innovationHistory, "constant", 0), 2, 1), "b-", "LineWidth", lineWidth);
hold on;
plot(truth.time, vecnorm(fillmissing(caResult.innovationHistory, "constant", 0), 2, 1), "r--", "LineWidth", lineWidth);
grid on;
xlabel("时间 (s)", "FontName", fontName);
ylabel("创新范数", "FontName", fontName);
title("创新对比", "FontName", fontName);
legend("CV-KF", "CA-KF", "Location", "best");
set(gca, "FontName", fontName);

% 子图 4：速度估计对比，说明滤波器能否从位置量测中恢复速度状态。
nexttile;
plot(truth.time, truth.velocity(1, :), "k-", "LineWidth", lineWidth);
hold on;
plot(truth.time, cvResult.velocity(1, :), "b-", "LineWidth", lineWidth);
plot(truth.time, caResult.velocity(1, :), "r--", "LineWidth", lineWidth);
grid on;
xlabel("时间 (s)", "FontName", fontName);
ylabel("x 方向速度 (m/s)", "FontName", fontName);
title("速度估计对比", "FontName", fontName);
legend("真实速度", "CV-KF", "CA-KF", "Location", "southeast");
set(gca, "FontName", fontName);
end
