function cfg = getDefaultConfig()
%GETDEFAULTCONFIG 构造项目的统一默认配置结构体。
%   CFG = GETDEFAULTCONFIG() 将课程作业所需的全部默认参数集中到一个结构体中，
%   包括：
%   1. 仿真时间步长与采样点数；
%   2. 主案例、模型失配案例、非线性观测案例的真实运动与量测参数；
%   3. CV / CA / EKF 滤波器参数；
%   4. 对比实验、Monte Carlo、绘图和导出设置。
%
%   这样做的目的，是让脚本入口和 GUI 都从同一份“配置真源”出发，
%   用户只需在外层覆盖少量参数，就能保证不同模块的参数含义一致。

cfg.randomSeed = 20260429;

% 默认输出目录优先放在项目根目录下；若当前目录不可写，则回退到 D:\tmp。
projectRoot = fileparts(mfilename("fullpath"));
defaultOutputDir = fullfile(projectRoot, "outputs");
if ~canWriteDirectory(defaultOutputDir)
    defaultOutputDir = fullfile("D:\tmp", "task09_kalman_tracking_outputs");
end

% 仿真基础参数：二维平面、离散时间、固定步长。
cfg.simulation.dt = 1.0;
cfg.simulation.numSteps = 150;

% 分析参数：用于灵敏度实验、收敛统计和主案例达标判据。
cfg.analysis.noiseLevels = [1.0, 5.0, 10.0];
cfg.analysis.p0Scales = [0.25, 1.0, 4.0];
cfg.analysis.qSigmas = [0.03, 0.12, 0.30];
cfg.analysis.settlingWindow = 5;
cfg.analysis.settlingFactor = 2.0;
cfg.analysis.mainRmseFactor = 2.0;
cfg.analysis.monteCarloRuns = 50;

% 统一定义雷达默认位置及噪声，供多个场景复用。
defaultSensorPosition = [-50; -60];
defaultRangeSigma = 6.0;
defaultBearingSigmaDeg = 0.5;
defaultBearingSigma = deg2rad(defaultBearingSigmaDeg);

% -------------------- 主案例：CV 真值 + 线性位置观测 --------------------
% 该案例主要用于展示模型匹配时 CV-KF 与 CA-KF 的基本跟踪表现。
cfg.scenarios.mainCase.truthModel.type = "CV";
cfg.scenarios.mainCase.truthModel.initialState = [0; 1.6; 0; 0.9];
cfg.scenarios.mainCase.truthModel.processNoiseSigma = 0.08;

cfg.scenarios.mainCase.measurement.type = "position2d";
cfg.scenarios.mainCase.measurement.sigmaPosition = 5.0;
cfg.scenarios.mainCase.measurement.samplePeriod = cfg.simulation.dt;

cfg.scenarios.mainCase.radarMeasurement.type = "rangebearing";
cfg.scenarios.mainCase.radarMeasurement.sensorPosition = defaultSensorPosition;
cfg.scenarios.mainCase.radarMeasurement.sigmaRange = defaultRangeSigma;
cfg.scenarios.mainCase.radarMeasurement.sigmaBearingDeg = defaultBearingSigmaDeg;
cfg.scenarios.mainCase.radarMeasurement.sigmaBearing = defaultBearingSigma;
cfg.scenarios.mainCase.radarMeasurement.samplePeriod = cfg.simulation.dt;

% CV 滤波器状态定义：[x; vx; y; vy]
cfg.scenarios.mainCase.cvFilter.dt = cfg.simulation.dt;
cfg.scenarios.mainCase.cvFilter.sigmaAcceleration = 0.25;
cfg.scenarios.mainCase.cvFilter.measurementNoiseSigma = cfg.scenarios.mainCase.measurement.sigmaPosition;
cfg.scenarios.mainCase.cvFilter.initialPositionStd = 18.0;
cfg.scenarios.mainCase.cvFilter.initialVelocityStd = 8.0;
cfg.scenarios.mainCase.cvFilter.initializationMode = "measurement";
cfg.scenarios.mainCase.cvFilter.initialStateEstimate = [0; 0; 0; 0];
cfg.scenarios.mainCase.cvFilter.initialStateStdVector = [18.0; 8.0; 18.0; 8.0];
cfg.scenarios.mainCase.cvFilter.stateDimension = 4;

% CA 滤波器状态定义：[x; vx; ax; y; vy; ay]
cfg.scenarios.mainCase.caFilter.dt = cfg.simulation.dt;
cfg.scenarios.mainCase.caFilter.sigmaJerk = 0.08;
cfg.scenarios.mainCase.caFilter.measurementNoiseSigma = cfg.scenarios.mainCase.measurement.sigmaPosition;
cfg.scenarios.mainCase.caFilter.initialPositionStd = 18.0;
cfg.scenarios.mainCase.caFilter.initialVelocityStd = 8.0;
cfg.scenarios.mainCase.caFilter.initialAccelerationStd = 1.0;
cfg.scenarios.mainCase.caFilter.initializationMode = "measurement";
cfg.scenarios.mainCase.caFilter.initialStateEstimate = [0; 0; 0; 0; 0; 0];
cfg.scenarios.mainCase.caFilter.initialStateStdVector = [18.0; 8.0; 1.0; 18.0; 8.0; 1.0];
cfg.scenarios.mainCase.caFilter.stateDimension = 6;

% EKF 使用 CV 状态，但观测模型改为雷达距离-方位量测。
cfg.scenarios.mainCase.ekfFilter.dt = cfg.simulation.dt;
cfg.scenarios.mainCase.ekfFilter.sigmaAcceleration = 0.25;
cfg.scenarios.mainCase.ekfFilter.initialPositionStd = 22.0;
cfg.scenarios.mainCase.ekfFilter.initialVelocityStd = 10.0;
cfg.scenarios.mainCase.ekfFilter.rangeNoiseSigma = defaultRangeSigma;
cfg.scenarios.mainCase.ekfFilter.bearingNoiseSigma = defaultBearingSigma;
cfg.scenarios.mainCase.ekfFilter.sensorPosition = defaultSensorPosition;
cfg.scenarios.mainCase.ekfFilter.initializationMode = "measurement";
cfg.scenarios.mainCase.ekfFilter.initialStateEstimate = [0; 0; 0; 0];
cfg.scenarios.mainCase.ekfFilter.initialStateStdVector = [22.0; 10.0; 22.0; 10.0];
cfg.scenarios.mainCase.ekfFilter.stateDimension = 4;

% -------------------- 模型失配案例：CA 真值，比较 CV-KF 与 CA-KF --------------------
% 用于展示真实目标存在加速度时，失配的 CV-KF 会出现误差增大和滞后。
cfg.scenarios.modelMismatch.truthModel.type = "CA";
cfg.scenarios.modelMismatch.truthModel.initialState = [0; 1.2; 0.14; 0; 0.7; -0.09];
cfg.scenarios.modelMismatch.truthModel.processNoiseSigma = 0.03;

cfg.scenarios.modelMismatch.measurement.type = "position2d";
cfg.scenarios.modelMismatch.measurement.sigmaPosition = 8.0;
cfg.scenarios.modelMismatch.measurement.samplePeriod = cfg.simulation.dt;

cfg.scenarios.modelMismatch.cvFilter.dt = cfg.simulation.dt;
cfg.scenarios.modelMismatch.cvFilter.sigmaAcceleration = 0.12;
cfg.scenarios.modelMismatch.cvFilter.measurementNoiseSigma = cfg.scenarios.modelMismatch.measurement.sigmaPosition;
cfg.scenarios.modelMismatch.cvFilter.initialPositionStd = 20.0;
cfg.scenarios.modelMismatch.cvFilter.initialVelocityStd = 12.0;
cfg.scenarios.modelMismatch.cvFilter.initializationMode = "measurement";
cfg.scenarios.modelMismatch.cvFilter.initialStateEstimate = [0; 0; 0; 0];
cfg.scenarios.modelMismatch.cvFilter.initialStateStdVector = [20.0; 12.0; 20.0; 12.0];
cfg.scenarios.modelMismatch.cvFilter.stateDimension = 4;

cfg.scenarios.modelMismatch.caFilter.dt = cfg.simulation.dt;
cfg.scenarios.modelMismatch.caFilter.sigmaJerk = 0.18;
cfg.scenarios.modelMismatch.caFilter.measurementNoiseSigma = cfg.scenarios.modelMismatch.measurement.sigmaPosition;
cfg.scenarios.modelMismatch.caFilter.initialPositionStd = 20.0;
cfg.scenarios.modelMismatch.caFilter.initialVelocityStd = 12.0;
cfg.scenarios.modelMismatch.caFilter.initialAccelerationStd = 1.5;
cfg.scenarios.modelMismatch.caFilter.initializationMode = "measurement";
cfg.scenarios.modelMismatch.caFilter.initialStateEstimate = [0; 0; 0; 0; 0; 0];
cfg.scenarios.modelMismatch.caFilter.initialStateStdVector = [20.0; 12.0; 1.5; 20.0; 12.0; 1.5];
cfg.scenarios.modelMismatch.caFilter.stateDimension = 6;

% -------------------- 非线性观测案例：雷达距离-方位量测 --------------------
% 用于比较：
% 1. 理想线性位置观测下的 CV-KF 基线；
% 2. 将雷达量测投影为直角坐标后再做 CV-KF；
% 3. 直接基于距离-方位观测的 EKF。
cfg.scenarios.nonlinearObservation.truthModel.type = "CV";
cfg.scenarios.nonlinearObservation.truthModel.initialState = [0; 1.6; 0; 0.9];
cfg.scenarios.nonlinearObservation.truthModel.processNoiseSigma = 0.10;

cfg.scenarios.nonlinearObservation.measurement.type = "position2d";
cfg.scenarios.nonlinearObservation.measurement.sigmaPosition = 5.0;
cfg.scenarios.nonlinearObservation.measurement.samplePeriod = cfg.simulation.dt;

cfg.scenarios.nonlinearObservation.radarMeasurement.type = "rangebearing";
cfg.scenarios.nonlinearObservation.radarMeasurement.sensorPosition = [-140; -20];
cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaRange = 14.0;
cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaBearingDeg = 2.0;
cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaBearing = deg2rad(2.0);
cfg.scenarios.nonlinearObservation.radarMeasurement.samplePeriod = cfg.simulation.dt;

% 投影近似法会把极坐标量测转为直角坐标量测，再用线性 KF 处理。
cfg.scenarios.nonlinearObservation.projectedMeasurementNoiseSigma = 16.0;

cfg.scenarios.nonlinearObservation.cvFilter.dt = cfg.simulation.dt;
cfg.scenarios.nonlinearObservation.cvFilter.sigmaAcceleration = 0.18;
cfg.scenarios.nonlinearObservation.cvFilter.measurementNoiseSigma = cfg.scenarios.nonlinearObservation.measurement.sigmaPosition;
cfg.scenarios.nonlinearObservation.cvFilter.initialPositionStd = 18.0;
cfg.scenarios.nonlinearObservation.cvFilter.initialVelocityStd = 8.0;
cfg.scenarios.nonlinearObservation.cvFilter.initializationMode = "measurement";
cfg.scenarios.nonlinearObservation.cvFilter.initialStateEstimate = [0; 0; 0; 0];
cfg.scenarios.nonlinearObservation.cvFilter.initialStateStdVector = [18.0; 8.0; 18.0; 8.0];
cfg.scenarios.nonlinearObservation.cvFilter.stateDimension = 4;

cfg.scenarios.nonlinearObservation.projectedCvFilter = cfg.scenarios.nonlinearObservation.cvFilter;
cfg.scenarios.nonlinearObservation.projectedCvFilter.measurementNoiseSigma = ...
    cfg.scenarios.nonlinearObservation.projectedMeasurementNoiseSigma;

cfg.scenarios.nonlinearObservation.ekfFilter.dt = cfg.simulation.dt;
cfg.scenarios.nonlinearObservation.ekfFilter.sigmaAcceleration = 0.08;
cfg.scenarios.nonlinearObservation.ekfFilter.initialPositionStd = 16.0;
cfg.scenarios.nonlinearObservation.ekfFilter.initialVelocityStd = 7.0;
cfg.scenarios.nonlinearObservation.ekfFilter.rangeNoiseSigma = ...
    cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaRange;
cfg.scenarios.nonlinearObservation.ekfFilter.bearingNoiseSigma = ...
    cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaBearing;
cfg.scenarios.nonlinearObservation.ekfFilter.sensorPosition = ...
    cfg.scenarios.nonlinearObservation.radarMeasurement.sensorPosition;
cfg.scenarios.nonlinearObservation.ekfFilter.initializationMode = "measurement";
cfg.scenarios.nonlinearObservation.ekfFilter.initialStateEstimate = [0; 0; 0; 0];
cfg.scenarios.nonlinearObservation.ekfFilter.initialStateStdVector = [16.0; 7.0; 16.0; 7.0];
cfg.scenarios.nonlinearObservation.ekfFilter.stateDimension = 4;

% 顶层别名字段只用于兼容旧接口；新代码应优先使用 scenarios.* 结构。
cfg.truthModel = cfg.scenarios.mainCase.truthModel;
cfg.measurement = cfg.scenarios.mainCase.measurement;
cfg.radarMeasurement = cfg.scenarios.mainCase.radarMeasurement;
cfg.cvFilter = cfg.scenarios.mainCase.cvFilter;
cfg.caFilter = cfg.scenarios.mainCase.caFilter;
cfg.ekfFilter = cfg.scenarios.mainCase.ekfFilter;

% Monte Carlo 设置：统一用基础种子偏移出每次独立实验的随机流。
cfg.monteCarlo.numRuns = cfg.analysis.monteCarloRuns;
cfg.monteCarlo.baseSeed = 9100;

% 导出设置：控制是否输出图片、文本摘要、MAT 文件和 CSV 指标表。
cfg.output.exportEnabled = true;
cfg.output.outputDir = defaultOutputDir;
cfg.output.figureResolution = 220;
cfg.output.archiveByTimestamp = true;
cfg.output.latestSummaryAtRoot = true;
cfg.output.runDirNameFormat = "run_%s";

% 绘图风格：课程提交版默认使用中文标题与微软雅黑字体。
cfg.plotStyle.lineWidth = 1.6;
cfg.plotStyle.markerSize = 18;
cfg.plotStyle.useEnglishOnly = false;
cfg.plotStyle.language = "zh";
cfg.plotStyle.fontName = "Microsoft YaHei";
end

function tf = canWriteDirectory(targetDir)
%CANWRITEDIRECTORY 检查目录是否存在且当前 MATLAB 进程具备写权限。
%   若目录不存在，本函数会尝试创建目录；若目录存在，则通过写入临时探针
%   文件的方式检查是否可写。
tf = true;
if ~exist(targetDir, "dir")
    [status, ~] = mkdir(targetDir);
    tf = logical(status);
    return;
end

probeFile = fullfile(targetDir, ".write_probe.tmp");
[fid, ~] = fopen(probeFile, "w");
if fid < 0
    tf = false;
    return;
end
fclose(fid);
delete(probeFile);
end
