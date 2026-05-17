function plotExtendedResults(nonlinearCase, cfg)
%PLOTEXTENDEDRESULTS 绘制非线性观测扩展结果图。
%   本函数输出两类图：
%   1. 非线性观测总览图：展示线性基线、投影近似和 EKF 的轨迹对比；
%   2. EKF 诊断图：展示距离/方位角观测以及对应创新。

lineWidth = cfg.plotStyle.lineWidth;
truth = nonlinearCase.truth;
radarMeasurements = nonlinearCase.radarMeasurements;
linearCvResult = nonlinearCase.linearCvResult;
projectedCvResult = nonlinearCase.projectedCvResult;
ekfResult = nonlinearCase.ekfResult;
linearCvMetrics = nonlinearCase.linearCvMetrics;
projectedCvMetrics = nonlinearCase.projectedCvMetrics;
ekfMetrics = nonlinearCase.ekfMetrics;
fontName = cfg.plotStyle.fontName;
validRadarMask = radarMeasurements.validMask;

% 图 1：非线性观测总览。
figure("Name", "非线性观测结果总览", "Color", "w", "Tag", "nonlinear_observation_summary");
plot(truth.position(1, :), truth.position(2, :), "k-", "LineWidth", lineWidth + 0.4);
hold on;
scatter(radarMeasurements.cartesianMeasurement(1, validRadarMask), radarMeasurements.cartesianMeasurement(2, validRadarMask), 14, ...
    [0.85, 0.45, 0.20], "filled");
plot(linearCvResult.position(1, :), linearCvResult.position(2, :), "g-", "LineWidth", lineWidth);
plot(projectedCvResult.position(1, :), projectedCvResult.position(2, :), "b--", "LineWidth", lineWidth);
plot(ekfResult.position(1, :), ekfResult.position(2, :), "m-", "LineWidth", lineWidth);
scatter(radarMeasurements.sensorPosition(1), radarMeasurements.sensorPosition(2), 60, "kd", "filled");
grid on;
axis equal;
xlabel("x 位置 (m)", "FontName", fontName);
ylabel("y 位置 (m)", "FontName", fontName);
title("非线性观测：线性基线、投影近似与 EKF 对比", "FontName", fontName);
legend("真实轨迹", "雷达投影量测", ...
    sprintf("线性基线 CV-KF RMSE = %.2f m", linearCvMetrics.positionRMSE), ...
    sprintf("投影近似 CV-KF RMSE = %.2f m", projectedCvMetrics.positionRMSE), ...
    sprintf("EKF RMSE = %.2f m", ekfMetrics.positionRMSE), ...
    "雷达位置", "Location", "northwest");
set(gca, "FontName", fontName);

% 图 2：EKF 诊断图。
figure("Name", "EKF 诊断图", "Color", "w", "Tag", "ekf_diagnostics");
tiledlayout(2, 2);

% 子图 1：距离观测。
nexttile;
plot(truth.time, radarMeasurements.trueMeasurement(1, :), "k-", "LineWidth", lineWidth);
hold on;
plot(truth.time(validRadarMask), radarMeasurements.z(1, validRadarMask), "Color", [0.85, 0.45, 0.20], "LineWidth", 1.0);
grid on;
xlabel("时间 (s)", "FontName", fontName);
ylabel("距离 (m)", "FontName", fontName);
title("距离观测", "FontName", fontName);
legend("真实距离", "测量距离", "Location", "best");
set(gca, "FontName", fontName);

% 子图 2：方位角观测。
nexttile;
plot(truth.time, rad2deg(radarMeasurements.trueMeasurement(2, :)), "k-", "LineWidth", lineWidth);
hold on;
plot(truth.time(validRadarMask), rad2deg(radarMeasurements.z(2, validRadarMask)), "Color", [0.85, 0.45, 0.20], "LineWidth", 1.0);
grid on;
xlabel("时间 (s)", "FontName", fontName);
ylabel("方位角 (deg)", "FontName", fontName);
title("方位角观测", "FontName", fontName);
legend("真实方位角", "测量方位角", "Location", "best");
set(gca, "FontName", fontName);

% 子图 3：距离创新。
nexttile;
plot(truth.time, fillmissing(ekfResult.innovationHistory(1, :), "constant", 0), "m-", "LineWidth", lineWidth);
grid on;
xlabel("时间 (s)", "FontName", fontName);
ylabel("距离创新 (m)", "FontName", fontName);
title("EKF 距离创新", "FontName", fontName);
set(gca, "FontName", fontName);

% 子图 4：方位角创新。
nexttile;
plot(truth.time, rad2deg(fillmissing(ekfResult.innovationHistory(2, :), "constant", 0)), "m-", "LineWidth", lineWidth);
grid on;
xlabel("时间 (s)", "FontName", fontName);
ylabel("方位角创新 (deg)", "FontName", fontName);
title("EKF 方位创新", "FontName", fontName);
set(gca, "FontName", fontName);
end
