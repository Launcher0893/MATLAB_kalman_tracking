function scenarioResult = runTrackingScenario(scenarioCfg, simCfg, mode)
%RUNTRACKINGSCENARIO 执行一个完整的目标跟踪场景。
%   SCENARIORESULT = RUNTRACKINGSCENARIO(SCENARIOCFG, SIMCFG, MODE) 是项目中的
%   场景调度核心。它根据 MODE 选择线性主案例、模型失配案例或非线性雷达案例，
%   并串联完成：
%   1. 真实轨迹生成；
%   2. 量测仿真；
%   3. KF / EKF 跟踪；
%   4. 指标计算与结果组织。

arguments
    scenarioCfg (1, 1) struct
    simCfg (1, 1) struct
    mode (1, 1) string
end

% 先根据真实运动模型生成目标轨迹，再按不同场景配置生成量测。
truth = generateTargetTrajectory(scenarioCfg.truthModel, simCfg);

switch lower(mode)
    case "linear_main"
        % 主案例：线性位置观测下比较 CV-KF 与 CA-KF。
        measurements = generateMeasurements(truth, scenarioCfg.measurement);
        cvResult = attachMeasurementData(kalman_filter_CV(measurements, scenarioCfg.cvFilter), measurements);
        caResult = attachMeasurementData(kalman_filter_CA(measurements, scenarioCfg.caFilter), measurements);

        scenarioResult.truth = truth;
        scenarioResult.measurements = measurements;
        scenarioResult.cvResult = cvResult;
        scenarioResult.caResult = caResult;
        scenarioResult.cvMetrics = computeTrackingMetrics(truth, cvResult, "CV-KF");
        scenarioResult.caMetrics = computeTrackingMetrics(truth, caResult, "CA-KF");

    case "model_mismatch"
        % 模型失配案例：真实目标为 CA，但同时用 CV-KF 和 CA-KF 跟踪。
        measurements = generateMeasurements(truth, scenarioCfg.measurement);
        cvResult = attachMeasurementData(kalman_filter_CV(measurements, scenarioCfg.cvFilter), measurements);
        caResult = attachMeasurementData(kalman_filter_CA(measurements, scenarioCfg.caFilter), measurements);

        scenarioResult.truth = truth;
        scenarioResult.measurements = measurements;
        scenarioResult.cvResult = cvResult;
        scenarioResult.caResult = caResult;
        scenarioResult.cvMetrics = computeTrackingMetrics(truth, cvResult, "CV-KF mismatch");
        scenarioResult.caMetrics = computeTrackingMetrics(truth, caResult, "CA-KF match");

    case "nonlinear_observation"
        % 非线性观测案例包含三条对照链：
        % 1. 直接位置观测下的线性 CV-KF 基线；
        % 2. 将雷达量测投影到直角坐标后再使用 CV-KF；
        % 3. 直接使用距离-方位量测的 EKF。
        linearMeasurements = generateMeasurements(truth, scenarioCfg.measurement);
        radarMeasurements = generateRangeBearingMeasurements(truth, scenarioCfg.radarMeasurement);

        % projectedMeasurements 表示“投影近似法”的等效线性量测。
        projectedMeasurements = linearMeasurements;
        projectedMeasurements.z = radarMeasurements.cartesianMeasurement;
        projectedMeasurements.zFull = radarMeasurements.cartesianMeasurementFull;
        projectedMeasurements.R = (scenarioCfg.projectedMeasurementNoiseSigma ^ 2) * eye(2);
        projectedMeasurements.validMask = radarMeasurements.validMask;
        projectedMeasurements.samplePeriod = radarMeasurements.samplePeriod;
        projectedMeasurements.sampleStep = radarMeasurements.sampleStep;

        linearCvResult = attachMeasurementData( ...
            kalman_filter_CV(linearMeasurements, scenarioCfg.cvFilter), ...
            linearMeasurements);
        projectedCvResult = attachMeasurementData( ...
            kalman_filter_CV(projectedMeasurements, scenarioCfg.projectedCvFilter), ...
            projectedMeasurements, radarMeasurements.cartesianMeasurement);
        ekfResult = attachMeasurementData( ...
            EKF_range_bearing(radarMeasurements, scenarioCfg.ekfFilter), ...
            radarMeasurements, radarMeasurements.cartesianMeasurement);

        scenarioResult.truth = truth;
        scenarioResult.linearMeasurements = linearMeasurements;
        scenarioResult.radarMeasurements = radarMeasurements;
        scenarioResult.projectedMeasurements = projectedMeasurements;
        scenarioResult.linearCvResult = linearCvResult;
        scenarioResult.projectedCvResult = projectedCvResult;
        scenarioResult.ekfResult = ekfResult;
        scenarioResult.linearCvMetrics = computeTrackingMetrics(truth, linearCvResult, "CV-KF linear baseline");
        scenarioResult.projectedCvMetrics = computeTrackingMetrics(truth, projectedCvResult, "CV-KF projected radar");
        scenarioResult.ekfMetrics = computeTrackingMetrics(truth, ekfResult, "EKF range-bearing");

    otherwise
        error("Unsupported scenario mode: %s", mode);
end
end
