function summaryStruct = exportResultsBundle(summaryStruct, outputCfg)
%EXPORTRESULTSBUNDLE 导出图表、摘要文件和指标表。
%   SUMMARYSTRUCT = EXPORTRESULTSBUNDLE(SUMMARYSTRUCT, OUTPUTCFG) 负责将
%   当前运行产生的图形和关键统计结果整理为适合课程提交的文件集合：
%   1. 所有指定图的 PNG / FIG 文件；
%   2. 汇总 MAT 文件；
%   3. 可直接插入报告的文本摘要；
%   4. Monte Carlo 和实验指标 CSV 表。

if ~exist(outputCfg.outputDir, "dir")
    mkdir(outputCfg.outputDir);
end

% 根据配置决定是否按时间戳建立独立的运行归档目录。
runOutputDir = outputCfg.outputDir;
runStamp = datestr(now, "yyyymmdd_HHMMSS");
if isfield(outputCfg, "archiveByTimestamp") && outputCfg.archiveByTimestamp
    if isfield(outputCfg, "runDirNameFormat")
        runDirName = sprintf(char(outputCfg.runDirNameFormat), runStamp);
    else
        runDirName = "run_" + runStamp;
    end
    runOutputDir = fullfile(outputCfg.outputDir, char(runDirName));
    if ~exist(runOutputDir, "dir")
        mkdir(runOutputDir);
    end
end

% exportInfo 用于记录本次导出的运行标识和导出详情。
summaryStruct.exportInfo.runStamp = runStamp;
summaryStruct.exportInfo.runOutputDir = runOutputDir;
summaryStruct.exportInfo.figureTagsRequested = allowedExportFigureTags();
summaryStruct.exportInfo.exportedFigureSlugs = strings(0, 1);
summaryStruct.exportInfo.failedFigureSlugs = strings(0, 1);
summaryStruct.exportInfo.failedFigureMessages = strings(0, 1);

% 收集当前 MATLAB 会话中允许导出的全部图窗。
figures = collectExportFigures();
summaryStruct.exportInfo.figureTagsFound = strings(numel(figures), 1);
summaryStruct.exportInfo.figureNamesFound = strings(numel(figures), 1);
for idx = 1:numel(figures)
    fig = figures(idx);
    summaryStruct.exportInfo.figureTagsFound(idx) = string(get(fig, "Tag"));
    summaryStruct.exportInfo.figureNamesFound(idx) = string(get(fig, "Name"));
end

% 逐张图导出 PNG 和 FIG；若单张图失败，记录错误而不中断整体导出。
exportedCount = 0;
for idx = 1:numel(figures)
    fig = figures(idx);
    safeName = resolveFigureSlug(fig, idx);
    pngPath = fullfile(runOutputDir, sprintf("%02d_%s.png", idx, safeName));
    figPath = fullfile(runOutputDir, sprintf("%02d_%s.fig", idx, safeName));
    try
        exportgraphics(fig, pngPath, "Resolution", outputCfg.figureResolution);
        savefig(fig, figPath);
        exportedCount = exportedCount + 1;
        summaryStruct.exportInfo.exportedFigureSlugs(end + 1, 1) = safeName; %#ok<AGROW>
    catch err
        summaryStruct.exportInfo.failedFigureSlugs(end + 1, 1) = safeName; %#ok<AGROW>
        summaryStruct.exportInfo.failedFigureMessages(end + 1, 1) = ...
            string(sprintf("%s: %s", safeName, err.message)); %#ok<AGROW>
    end
end
summaryStruct.exportInfo.exportedFigureCount = exportedCount;
summaryStruct.exportInfo.failedFigureCount = numel(summaryStruct.exportInfo.failedFigureSlugs);

% 保存结构化 MAT 文件，便于后续复盘或二次分析。
summaryPath = fullfile(runOutputDir, "summary.mat");
save(summaryPath, "summaryStruct");

% 输出可直接阅读的文本摘要，编码显式指定为 UTF-8。
txtPath = fullfile(runOutputDir, "summary.txt");
fid = fopen(txtPath, "w", "n", "UTF-8");
if fid < 0
    error("Failed to create summary file: %s", txtPath);
end

cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>
mainCasePassText = logicalToStatusText( ...
    summaryStruct.mainMetrics.cv.positionRMSE <= ...
    summaryStruct.cfg.analysis.mainRmseFactor * summaryStruct.cfg.scenarios.mainCase.measurement.sigmaPosition);

fprintf(fid, "Task 9 Kalman tracking summary\n");
fprintf(fid, "Generated at: %s\n", datestr(now, 31));
fprintf(fid, "Output directory: %s\n\n", runOutputDir);

fprintf(fid, "[Configuration Snapshot]\n");
fprintf(fid, "Simulation dt / steps: %.4f s / %d\n", summaryStruct.cfg.simulation.dt, summaryStruct.cfg.simulation.numSteps);
fprintf(fid, "Main position measurement samplePeriod: %.4f s\n", summaryStruct.cfg.scenarios.mainCase.measurement.samplePeriod);
fprintf(fid, "Mismatch position measurement samplePeriod: %.4f s\n", summaryStruct.cfg.scenarios.modelMismatch.measurement.samplePeriod);
fprintf(fid, "Nonlinear linear-baseline samplePeriod: %.4f s\n", summaryStruct.cfg.scenarios.nonlinearObservation.measurement.samplePeriod);
fprintf(fid, "Nonlinear radar samplePeriod: %.4f s\n\n", summaryStruct.cfg.scenarios.nonlinearObservation.radarMeasurement.samplePeriod);

fprintf(fid, "[Main Case]\n");
fprintf(fid, "CV position RMSE: %.4f m\n", summaryStruct.mainMetrics.cv.positionRMSE);
fprintf(fid, "CA position RMSE: %.4f m\n", summaryStruct.mainMetrics.ca.positionRMSE);
fprintf(fid, "CV velocity RMSE: %.4f m/s\n", summaryStruct.mainMetrics.cv.velocityRMSE);
fprintf(fid, "Position measurement RMSE: %.4f m\n", summaryStruct.mainMetrics.cv.measurementRMSE);
fprintf(fid, "RMSE criterion (<= %.1f*sigma_R): %s\n\n", ...
    summaryStruct.cfg.analysis.mainRmseFactor, mainCasePassText);

% 写入各滤波器的初始化参数，便于报告中说明实验设置。
writeFilterInitializationSummary(fid, "Main CV-KF", summaryStruct.cfg.scenarios.mainCase.cvFilter);
writeFilterInitializationSummary(fid, "Main CA-KF", summaryStruct.cfg.scenarios.mainCase.caFilter);
writeFilterInitializationSummary(fid, "Projected CV-KF", summaryStruct.cfg.scenarios.nonlinearObservation.projectedCvFilter);
writeFilterInitializationSummary(fid, "Range-bearing EKF", summaryStruct.cfg.scenarios.nonlinearObservation.ekfFilter);
fprintf(fid, "\n");

fprintf(fid, "[Comparison Experiments]\n");
fprintf(fid, "Measurement noise levels: %s\n", mat2str(summaryStruct.comparisonResults.noiseLevels, 4));
fprintf(fid, "CA RMSE under varying R: %s\n", mat2str(summaryStruct.comparisonResults.noiseRMSE, 4));
fprintf(fid, "Initial covariance scales: %s\n", mat2str(summaryStruct.comparisonResults.p0Scales, 4));
fprintf(fid, "CA RMSE under varying P0: %s\n", mat2str(summaryStruct.comparisonResults.p0RMSE, 4));
fprintf(fid, "Process-noise sigma_j values: %s\n", mat2str(summaryStruct.comparisonResults.qSigmas, 4));
fprintf(fid, "CA RMSE under varying Q: %s\n", mat2str(summaryStruct.comparisonResults.qRMSE, 4));
fprintf(fid, "Model mismatch CV/CA RMSE: %.4f / %.4f m\n", ...
    summaryStruct.comparisonResults.modelMismatch.cvMetrics.positionRMSE, ...
    summaryStruct.comparisonResults.modelMismatch.caMetrics.positionRMSE);
fprintf(fid, "Nonlinear projected CV / EKF RMSE: %.4f / %.4f m\n\n", ...
    summaryStruct.comparisonResults.nonlinearObservation.projectedCvMetrics.positionRMSE, ...
    summaryStruct.comparisonResults.nonlinearObservation.ekfMetrics.positionRMSE);

fprintf(fid, "[Monte Carlo]\n");
fprintf(fid, "Runs: %d\n", summaryStruct.monteCarloResults.numRuns);
fprintf(fid, "Main CV mean/std RMSE: %.4f / %.4f m\n", ...
    summaryStruct.monteCarloResults.meanRMSE_MainCV, summaryStruct.monteCarloResults.stdRMSE_MainCV);
fprintf(fid, "Mismatch CA mean/std RMSE: %.4f / %.4f m\n", ...
    summaryStruct.monteCarloResults.meanRMSE_MismatchCA, summaryStruct.monteCarloResults.stdRMSE_MismatchCA);
fprintf(fid, "Nonlinear EKF mean/std RMSE: %.4f / %.4f m\n", ...
    summaryStruct.monteCarloResults.meanRMSE_NonlinearEKF, summaryStruct.monteCarloResults.stdRMSE_NonlinearEKF);
fprintf(fid, "EKF divergence count: %d\n", summaryStruct.monteCarloResults.ekfDivergenceCount);

% 导出 Monte Carlo 明细表，保留每轮试验的 RMSE。
monteCarloTable = table((1:summaryStruct.monteCarloResults.numRuns).', ...
    summaryStruct.monteCarloResults.rmseMainCV(:), ...
    summaryStruct.monteCarloResults.rmseMismatchCV(:), ...
    summaryStruct.monteCarloResults.rmseMismatchCA(:), ...
    summaryStruct.monteCarloResults.rmseNonlinearEKF(:), ...
    'VariableNames', {'run_index', 'rmse_main_cv', 'rmse_mismatch_cv', 'rmse_mismatch_ca', 'rmse_nonlinear_ekf'});
writetable(monteCarloTable, fullfile(runOutputDir, "monte_carlo_rmse.csv"));

% 导出实验摘要指标表，便于直接插入报告或做二次制图。
metricsTable = buildExperimentMetricsTable(summaryStruct, runOutputDir);
writetable(metricsTable, fullfile(runOutputDir, "experiment_metrics.csv"));

% latestSummaryAtRoot 为 true 时，再将本次运行结果同步一份到输出根目录。
if isfield(outputCfg, "latestSummaryAtRoot") && outputCfg.latestSummaryAtRoot
    rootSummaryTxt = fullfile(outputCfg.outputDir, "summary.txt");
    rootSummaryMat = fullfile(outputCfg.outputDir, "summary.mat");
    rootMonteCarloCsv = fullfile(outputCfg.outputDir, "monte_carlo_rmse.csv");
    rootMetricsCsv = fullfile(outputCfg.outputDir, "experiment_metrics.csv");

    if ~strcmpi(txtPath, rootSummaryTxt)
        copyfile(txtPath, rootSummaryTxt);
    end
    if ~strcmpi(summaryPath, rootSummaryMat)
        copyfile(summaryPath, rootSummaryMat);
    end
    if ~strcmpi(fullfile(runOutputDir, "monte_carlo_rmse.csv"), rootMonteCarloCsv)
        copyfile(fullfile(runOutputDir, "monte_carlo_rmse.csv"), rootMonteCarloCsv);
    end
    if ~strcmpi(fullfile(runOutputDir, "experiment_metrics.csv"), rootMetricsCsv)
        copyfile(fullfile(runOutputDir, "experiment_metrics.csv"), rootMetricsCsv);
    end
end
end

function metricsTable = buildExperimentMetricsTable(summaryStruct, runOutputDir)
%BUILDEXPERIMENTMETRICSTABLE 将主要场景指标整理为统一表格。
rowData = {
    "main_case", "CV-KF", summaryStruct.mainMetrics.cv;
    "main_case", "CA-KF", summaryStruct.mainMetrics.ca;
    "model_mismatch", "CV-KF mismatch", summaryStruct.comparisonResults.modelMismatch.cvMetrics;
    "model_mismatch", "CA-KF match", summaryStruct.comparisonResults.modelMismatch.caMetrics;
    "nonlinear_observation", "CV-KF projected radar", summaryStruct.comparisonResults.nonlinearObservation.projectedCvMetrics;
    "nonlinear_observation", "EKF range-bearing", summaryStruct.comparisonResults.nonlinearObservation.ekfMetrics
    };

numRows = size(rowData, 1);
runFolder = strings(numRows, 1);
scenario = strings(numRows, 1);
filterName = strings(numRows, 1);
positionRmse = zeros(numRows, 1);
velocityRmse = zeros(numRows, 1);
measurementRmse = zeros(numRows, 1);
settlingStep = zeros(numRows, 1);
coverage3SigmaX = zeros(numRows, 1);
coverage3SigmaY = zeros(numRows, 1);
nisMean = zeros(numRows, 1);
diverged = false(numRows, 1);

for idx = 1:numRows
    runFolder(idx) = string(runOutputDir);
    scenario(idx) = rowData{idx, 1};
    filterName(idx) = rowData{idx, 2};
    metrics = rowData{idx, 3};
    positionRmse(idx) = metrics.positionRMSE;
    velocityRmse(idx) = metrics.velocityRMSE;
    measurementRmse(idx) = metrics.measurementRMSE;
    settlingStep(idx) = metrics.settlingStep;
    coverage3SigmaX(idx) = metrics.coverage3SigmaX;
    coverage3SigmaY(idx) = metrics.coverage3SigmaY;
    nisMean(idx) = metrics.nisMean;
    diverged(idx) = metrics.divergenceFlag;
end

metricsTable = table(runFolder, scenario, filterName, positionRmse, velocityRmse, measurementRmse, ...
    settlingStep, coverage3SigmaX, coverage3SigmaY, nisMean, diverged, ...
    'VariableNames', {'run_folder', 'scenario', 'filter_name', 'position_rmse', 'velocity_rmse', ...
    'measurement_rmse', 'settling_step', 'coverage_3sigma_x', 'coverage_3sigma_y', 'nis_mean', 'diverged'});
end

function figures = collectExportFigures()
%COLLECTEXPORTFIGURES 收集当前会话中允许导出的图窗句柄。
allFigures = flipud(findall(groot, "Type", "figure"));
allowedTags = allowedExportFigureTags();
figures = gobjects(0);

for idx = 1:numel(allFigures)
    fig = allFigures(idx);
    figTag = string(get(fig, "Tag"));
    if any(figTag == allowedTags)
        figures(end + 1, 1) = fig; %#ok<AGROW>
    end
end
end

function tags = allowedExportFigureTags()
%ALLOWEDEXPORTFIGURETAGS 定义允许导出的图窗 Tag 白名单。
tags = [
    "model_mismatch_comparison"
    "nonlinear_observation_comparison"
    "measurement_noise_sensitivity"
    "initial_covariance_sensitivity"
    "process_noise_sensitivity"
    "monte_carlo_rmse_distribution"
    "main_linear_tracking_result"
    "main_linear_error_diagnostics"
    "nonlinear_observation_summary"
    "ekf_diagnostics"
    ];
end

function slug = resolveFigureSlug(fig, idx)
%RESOLVEFIGURESLUG 为图窗生成安全的导出文件名。
tagValue = sanitizeSlug(string(get(fig, "Tag")));
if strlength(tagValue) > 0
    slug = tagValue;
    return;
end

figureName = string(get(fig, "Name"));
slug = mapFigureNameToSlug(figureName);
if strlength(slug) > 0
    return;
end

slug = sanitizeSlug(figureName);
if strlength(slug) == 0
    slug = string(sprintf("figure_%02d", idx));
end
end

function slug = mapFigureNameToSlug(figureName)
%MAPFIGURENAMETOSLUG 将常用中英文图名映射为稳定的英文 slug。
switch string(figureName)
    case {"任务9 卡尔曼滤波目标跟踪 GUI", "Task 9 Kalman Tracking GUI"}
        slug = "task_9_kalman_tracking_gui";
    case {"模型失配对比", "Model mismatch comparison"}
        slug = "model_mismatch_comparison";
    case {"非线性观测对比", "Nonlinear observation comparison"}
        slug = "nonlinear_observation_comparison";
    case {"测量噪声敏感性", "Measurement noise sensitivity"}
        slug = "measurement_noise_sensitivity";
    case {"初始协方差敏感性", "Initial covariance sensitivity"}
        slug = "initial_covariance_sensitivity";
    case {"过程噪声敏感性", "Process noise sensitivity"}
        slug = "process_noise_sensitivity";
    case {"Monte Carlo RMSE 分布", "Monte Carlo RMSE distribution"}
        slug = "monte_carlo_rmse_distribution";
    case {"主案例线性跟踪结果", "Main linear tracking result"}
        slug = "main_linear_tracking_result";
    case {"主案例误差诊断", "Main linear error diagnostics"}
        slug = "main_linear_error_diagnostics";
    case {"非线性观测结果总览", "Nonlinear observation summary"}
        slug = "nonlinear_observation_summary";
    case {"EKF 诊断图", "EKF diagnostics"}
        slug = "ekf_diagnostics";
    otherwise
        slug = "";
end
end

function slug = sanitizeSlug(textValue)
%SANITIZESLUG 将任意文本清洗为安全的文件名片段。
slug = lower(strtrim(string(textValue)));
slug = regexprep(slug, "\s+", "_");
slug = regexprep(slug, "[^a-z0-9_-]", "_");
slug = regexprep(slug, "_+", "_");
slug = regexprep(slug, "^_+|_+$", "");
end

function statusText = logicalToStatusText(flag)
%LOGICALTOSTATUSTEXT 将逻辑值转换为“达标/未达标”文本。
if flag
    statusText = "达标";
else
    statusText = "未达标";
end
end

function writeFilterInitializationSummary(fid, filterLabel, filterCfg)
%WRITEFILTERINITIALIZATIONSUMMARY 将滤波器初始化信息写入摘要文本。
fprintf(fid, "[%s initialization]\n", filterLabel);
fprintf(fid, "Mode: %s\n", string(filterCfg.initializationMode));
fprintf(fid, "x0: %s\n", mat2str(filterCfg.initialStateEstimate(:).', 4));
fprintf(fid, "std vector: %s\n", mat2str(filterCfg.initialStateStdVector(:).', 4));
end
