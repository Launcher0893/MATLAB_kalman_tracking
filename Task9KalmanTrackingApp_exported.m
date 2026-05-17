classdef Task9KalmanTrackingApp_exported < matlab.apps.AppBase
    %TASK9KALMANTRACKINGAPP_EXPORTED 任务 9 卡尔曼滤波目标跟踪 GUI。
    %   本类可直接作为 AppBase 应用运行，也可由 build_task9_mlapp.m 打包为
    %   正式 .mlapp 文件交付。界面提供参数面板、四幅实时更新图表和结果摘要
    %   显示区域，支持一键运行主案例或完整分析并导出结果。

    properties (Access = public)
        UIFigure matlab.ui.Figure
        MainGrid matlab.ui.container.GridLayout
        ControlPanel matlab.ui.container.Panel
        ControlGrid matlab.ui.container.GridLayout
        TruthModelLabel matlab.ui.control.Label
        TruthModelDropDown matlab.ui.control.DropDown
        SeedLabel matlab.ui.control.Label
        SeedEditField matlab.ui.control.NumericEditField
        DtLabel matlab.ui.control.Label
        DtEditField matlab.ui.control.NumericEditField
        NumStepsLabel matlab.ui.control.Label
        NumStepsEditField matlab.ui.control.NumericEditField
        MainSigmaLabel matlab.ui.control.Label
        MainSigmaEditField matlab.ui.control.NumericEditField
        MismatchSigmaLabel matlab.ui.control.Label
        MismatchSigmaEditField matlab.ui.control.NumericEditField
        CVAccelSigmaLabel matlab.ui.control.Label
        CVAccelSigmaEditField matlab.ui.control.NumericEditField
        CAJerkSigmaLabel matlab.ui.control.Label
        CAJerkSigmaEditField matlab.ui.control.NumericEditField
        RadarRangeLabel matlab.ui.control.Label
        RadarRangeEditField matlab.ui.control.NumericEditField
        RadarBearingLabel matlab.ui.control.Label
        RadarBearingEditField matlab.ui.control.NumericEditField
        MonteCarloLabel matlab.ui.control.Label
        MonteCarloEditField matlab.ui.control.NumericEditField
        ExportCheckBox matlab.ui.control.CheckBox
        ArchiveCheckBox matlab.ui.control.CheckBox
        RunMainButton matlab.ui.control.Button
        RunFullButton matlab.ui.control.Button
        StatusLabel matlab.ui.control.Label
        SummaryTextArea matlab.ui.control.TextArea
        PlotGrid matlab.ui.container.GridLayout
        TrajectoryAxes matlab.ui.control.UIAxes
        ErrorAxes matlab.ui.control.UIAxes
        NonlinearAxes matlab.ui.control.UIAxes
        ComparisonAxes matlab.ui.control.UIAxes
    end

    properties (Access = private)
        BaseConfig struct
    end

    methods (Access = private)
        function startupFcn(app)
            % 启动回调：加载默认配置、填充控件并自动运行主案例。
            % 这样用户打开 GUI 后无需手动点击，即可先看到一个可工作的默认示例。
            app.BaseConfig = synchronizeTrackingConfig(getDefaultConfig());
            app.populateControlsFromConfig(app.BaseConfig);
            app.runAnalysis(false);
        end

        function populateControlsFromConfig(app, cfg)
            % 将配置结构体中的参数值同步到 UI 控件。
            % 该方法只负责“配置 -> 界面”的单向写入，不修改原配置逻辑。
            app.TruthModelDropDown.Value = char(cfg.scenarios.mainCase.truthModel.type);
            app.SeedEditField.Value = cfg.randomSeed;
            app.DtEditField.Value = cfg.simulation.dt;
            app.NumStepsEditField.Value = cfg.simulation.numSteps;
            app.MainSigmaEditField.Value = cfg.scenarios.mainCase.measurement.sigmaPosition;
            app.MismatchSigmaEditField.Value = cfg.scenarios.modelMismatch.measurement.sigmaPosition;
            app.RadarRangeEditField.Value = cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaRange;
            app.RadarBearingEditField.Value = cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaBearingDeg;
            app.CVAccelSigmaEditField.Value = cfg.scenarios.mainCase.cvFilter.sigmaAcceleration;
            app.CAJerkSigmaEditField.Value = cfg.scenarios.modelMismatch.caFilter.sigmaJerk;
            app.MonteCarloEditField.Value = cfg.monteCarlo.numRuns;
            app.ExportCheckBox.Value = cfg.output.exportEnabled;
            app.ArchiveCheckBox.Value = cfg.output.archiveByTimestamp;
        end

        function cfg = readConfigFromControls(app)
            % 从 UI 控件读取用户修改的参数值，合并回配置结构体。
            % GUI 只暴露最常用的实验参数，未暴露的细节参数继续沿用 BaseConfig。
            cfg = app.BaseConfig;
            cfg.randomSeed = round(app.SeedEditField.Value);
            cfg.simulation.dt = app.DtEditField.Value;
            cfg.simulation.numSteps = round(app.NumStepsEditField.Value);
            cfg.scenarios.mainCase.truthModel.type = string(app.TruthModelDropDown.Value);
            cfg.scenarios.mainCase.measurement.sigmaPosition = app.MainSigmaEditField.Value;
            cfg.scenarios.modelMismatch.measurement.sigmaPosition = app.MismatchSigmaEditField.Value;
            cfg.scenarios.nonlinearObservation.measurement.sigmaPosition = app.MainSigmaEditField.Value;
            cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaRange = app.RadarRangeEditField.Value;
            cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaBearingDeg = app.RadarBearingEditField.Value;
            cfg.scenarios.nonlinearObservation.radarMeasurement.sigmaBearing = deg2rad(app.RadarBearingEditField.Value);
            cfg.scenarios.mainCase.cvFilter.sigmaAcceleration = app.CVAccelSigmaEditField.Value;
            cfg.scenarios.modelMismatch.caFilter.sigmaJerk = app.CAJerkSigmaEditField.Value;
            cfg.monteCarlo.numRuns = round(app.MonteCarloEditField.Value);
            cfg.output.exportEnabled = app.ExportCheckBox.Value;
            cfg.output.archiveByTimestamp = app.ArchiveCheckBox.Value;

            if cfg.scenarios.mainCase.truthModel.type == "CV"
                % 当主案例切换为 CV 真值时，恢复对应的默认初始状态与过程噪声。
                cfg.scenarios.mainCase.truthModel.initialState = [0; 1.6; 0; 0.9];
                cfg.scenarios.mainCase.truthModel.processNoiseSigma = 0.08;
            else
                % 当主案例切换为 CA 真值时，使用 6 维状态对应的初始条件。
                cfg.scenarios.mainCase.truthModel.initialState = [0; 1.2; 0.12; 0; 0.7; -0.08];
                cfg.scenarios.mainCase.truthModel.processNoiseSigma = 0.03;
            end

            % 重新同步派生字段，保证 GUI 改动后的配置在各模块之间仍然一致。
            cfg = synchronizeTrackingConfig(cfg);
            app.BaseConfig = cfg;
        end

        function runMainButtonPushed(app, ~)
            % "运行主案例"按钮回调。
            app.runAnalysis(false);
        end

        function runFullButtonPushed(app, ~)
            % "运行完整分析"按钮回调。
            app.runAnalysis(true);
        end

        function runAnalysis(app, runFull)
            % 执行分析流程：读取配置 → 校验 → 运行 → 渲染图表 → 输出摘要。
            app.StatusLabel.Text = "状态：运行中……";
            drawnow;

            try
                cfg = app.readConfigFromControls();
                validateTrackingConfig(cfg);
                mainResults = runMainTrackingCase(cfg);

                if runFull
                    % 完整分析会额外执行对比实验、Monte Carlo 和结果导出。
                    comparisonResults = runComparisonExperiments(cfg);
                    monteCarloResults = runMonteCarloExperiments(cfg);
                    summaryStruct.cfg = cfg;
                    summaryStruct.mainMetrics = struct("cv", mainResults.cvMetrics, "ca", mainResults.caMetrics);
                    summaryStruct.mainResults = mainResults;
                    summaryStruct.comparisonResults = comparisonResults;
                    summaryStruct.monteCarloResults = monteCarloResults;

                    if cfg.output.exportEnabled
                        summaryStruct = exportResultsBundle(summaryStruct, cfg.output);
                    end

                    app.renderDashboard(mainResults, comparisonResults, monteCarloResults, cfg);
                    app.SummaryTextArea.Value = string(app.buildSummaryLines(mainResults, comparisonResults, monteCarloResults, summaryStruct));
                    app.StatusLabel.Text = "状态：完整分析完成";
                else
                    % 主案例模式只展示最基本的线性跟踪结果，适合快速调参。
                    app.renderDashboard(mainResults, [], [], cfg);
                    app.SummaryTextArea.Value = string(app.buildSummaryLines(mainResults, [], [], struct()));
                    app.StatusLabel.Text = "状态：主案例分析完成";
                end
            catch err
                % 出现异常时，将错误标识和错误信息直接写入摘要面板，方便定位问题。
                app.StatusLabel.Text = "状态：运行失败";
                app.SummaryTextArea.Value = string({ ...
                    "运行失败", ...
                    sprintf("错误标识: %s", err.identifier), ...
                    sprintf("错误信息: %s", err.message)});
            end

            drawnow;
        end

        function renderDashboard(app, mainResults, comparisonResults, monteCarloResults, cfg)
            % 清空并重绘全部四幅子图。
            cla(app.TrajectoryAxes);
            cla(app.ErrorAxes);
            cla(app.NonlinearAxes);
            cla(app.ComparisonAxes);

            truth = mainResults.mainCase.truth;
            measurements = mainResults.mainCase.measurements;
            validMeasurementMask = measurements.validMask;
            cvResult = mainResults.mainCase.cvResult;
            caResult = mainResults.mainCase.caResult;
            lineWidth = cfg.plotStyle.lineWidth;

            % 左上：主案例轨迹图，始终展示真实轨迹、量测和两种线性滤波结果。
            plot(app.TrajectoryAxes, truth.position(1, :), truth.position(2, :), "k-", "LineWidth", lineWidth + 0.4);
            hold(app.TrajectoryAxes, "on");
            scatter(app.TrajectoryAxes, measurements.z(1, validMeasurementMask), measurements.z(2, validMeasurementMask), 10, [0.7, 0.7, 0.7], "filled");
            plot(app.TrajectoryAxes, cvResult.position(1, :), cvResult.position(2, :), "b-", "LineWidth", lineWidth);
            plot(app.TrajectoryAxes, caResult.position(1, :), caResult.position(2, :), "r--", "LineWidth", lineWidth);
            grid(app.TrajectoryAxes, "on");
            axis(app.TrajectoryAxes, "equal");
            title(app.TrajectoryAxes, "主案例轨迹");
            xlabel(app.TrajectoryAxes, "x (m)");
            ylabel(app.TrajectoryAxes, "y (m)");
            legend(app.TrajectoryAxes, {"真值", "量测", "CV-KF", "CA-KF"}, "Location", "southwest");

            % 右上：主案例误差图，突出 CV-KF 与 CA-KF 的位置 RMSE 差异。
            plot(app.ErrorAxes, truth.time, vecnorm(cvResult.position - truth.position, 2, 1), "b-", "LineWidth", lineWidth);
            hold(app.ErrorAxes, "on");
            plot(app.ErrorAxes, truth.time, vecnorm(caResult.position - truth.position, 2, 1), "r--", "LineWidth", lineWidth);
            grid(app.ErrorAxes, "on");
            title(app.ErrorAxes, "主案例误差");
            xlabel(app.ErrorAxes, "时间 (s)");
            ylabel(app.ErrorAxes, "位置误差范数 (m)");
            legend(app.ErrorAxes, ...
                {sprintf("CV-KF RMSE = %.2f", mainResults.cvMetrics.positionRMSE), ...
                 sprintf("CA-KF RMSE = %.2f", mainResults.caMetrics.positionRMSE)}, ...
                "Location", "best");

            if isempty(comparisonResults)
                % 仅运行主案例时，左下展示速度估计，右下展示创新对比。
                plot(app.NonlinearAxes, truth.time, truth.velocity(1, :), "k-", "LineWidth", lineWidth);
                hold(app.NonlinearAxes, "on");
                plot(app.NonlinearAxes, truth.time, cvResult.velocity(1, :), "b-", "LineWidth", lineWidth);
                plot(app.NonlinearAxes, truth.time, caResult.velocity(1, :), "r--", "LineWidth", lineWidth);
                grid(app.NonlinearAxes, "on");
                title(app.NonlinearAxes, "速度估计");
                xlabel(app.NonlinearAxes, "时间 (s)");
                ylabel(app.NonlinearAxes, "x 方向速度 (m/s)");
                legend(app.NonlinearAxes, {"真值速度", "CV-KF", "CA-KF"}, "Location", "best");

                plot(app.ComparisonAxes, truth.time, vecnorm(fillmissing(cvResult.innovationHistory, "constant", 0), 2, 1), "b-", "LineWidth", lineWidth);
                hold(app.ComparisonAxes, "on");
                plot(app.ComparisonAxes, truth.time, vecnorm(fillmissing(caResult.innovationHistory, "constant", 0), 2, 1), "r--", "LineWidth", lineWidth);
                grid(app.ComparisonAxes, "on");
                title(app.ComparisonAxes, "新息对比");
                xlabel(app.ComparisonAxes, "时间 (s)");
                ylabel(app.ComparisonAxes, "新息范数");
                legend(app.ComparisonAxes, {"CV-KF", "CA-KF"}, "Location", "best");
            else
                % 完整分析模式下，左下切换为非线性观测轨迹图。
                nonlinear = comparisonResults.nonlinearObservation;
                validRadarMask = nonlinear.radarMeasurements.validMask;
                plot(app.NonlinearAxes, nonlinear.truth.position(1, :), nonlinear.truth.position(2, :), "k-", "LineWidth", lineWidth + 0.4);
                hold(app.NonlinearAxes, "on");
                scatter(app.NonlinearAxes, nonlinear.radarMeasurements.cartesianMeasurement(1, validRadarMask), ...
                    nonlinear.radarMeasurements.cartesianMeasurement(2, validRadarMask), 10, [0.85, 0.45, 0.20], "filled");
                plot(app.NonlinearAxes, nonlinear.projectedCvResult.position(1, :), nonlinear.projectedCvResult.position(2, :), "b--", "LineWidth", lineWidth);
                plot(app.NonlinearAxes, nonlinear.ekfResult.position(1, :), nonlinear.ekfResult.position(2, :), "m-", "LineWidth", lineWidth);
                scatter(app.NonlinearAxes, nonlinear.radarMeasurements.sensorPosition(1), nonlinear.radarMeasurements.sensorPosition(2), 55, "kd", "filled");
                grid(app.NonlinearAxes, "on");
                axis(app.NonlinearAxes, "equal");
                title(app.NonlinearAxes, "非线性观测");
                xlabel(app.NonlinearAxes, "x (m)");
                ylabel(app.NonlinearAxes, "y (m)");
                legend(app.NonlinearAxes, {"真值", "雷达投影量测", "投影 CV-KF", "EKF", "雷达"}, "Location", "best");

                if isempty(monteCarloResults)
                    % 若只有对比实验而没有 Monte Carlo，则右下显示模型失配柱状图。
                    mismatch = comparisonResults.modelMismatch;
                    bar(app.ComparisonAxes, categorical({"CV 失配", "CA 匹配"}), ...
                        [mismatch.cvMetrics.positionRMSE, mismatch.caMetrics.positionRMSE]);
                    ylabel(app.ComparisonAxes, "位置 RMSE (m)");
                    title(app.ComparisonAxes, "模型失配");
                else
                    % 若已完成 Monte Carlo，则右下展示均值收敛情况。
                    plot(app.ComparisonAxes, 1:monteCarloResults.numRuns, monteCarloResults.runningMeanGapMismatchCA, ...
                        "r-o", "LineWidth", lineWidth, "MarkerSize", 4, "MarkerFaceColor", "r");
                    hold(app.ComparisonAxes, "on");
                    plot(app.ComparisonAxes, 1:monteCarloResults.numRuns, monteCarloResults.runningMeanGapNonlinearEKF, ...
                        "m-s", "LineWidth", lineWidth, "MarkerSize", 4, "MarkerFaceColor", "m");
                    yline(app.ComparisonAxes, 0, "k:", "LineWidth", 1.0);
                    ylabel(app.ComparisonAxes, "|滑动均值 - 最终均值| (m)");
                    title(app.ComparisonAxes, "Monte Carlo 收敛");
                    legend(app.ComparisonAxes, {"CA-KF 差值", "EKF 差值"}, "Location", "best");
                end
                xlabel(app.ComparisonAxes, "序号");
                grid(app.ComparisonAxes, "on");
            end
        end

        function lines = buildSummaryLines(app, mainResults, comparisonResults, monteCarloResults, summaryStruct)
            % 根据分析结果构造摘要文本行，含主案例指标、对比结果和 Monte Carlo 统计。
            cfg = app.BaseConfig;
            rmseThreshold = cfg.analysis.mainRmseFactor * cfg.scenarios.mainCase.measurement.sigmaPosition;
            if mainResults.cvMetrics.positionRMSE <= rmseThreshold
                statusText = "达标";
            else
                statusText = "未达标";
            end

            % 先写入主案例摘要，再按是否运行扩展分析逐段追加内容。
            lines = {
                "主案例摘要"
                sprintf("真值模型: %s", char(cfg.scenarios.mainCase.truthModel.type))
                sprintf("CV-KF 位置 RMSE: %.3f m", mainResults.cvMetrics.positionRMSE)
                sprintf("CA-KF 位置 RMSE: %.3f m", mainResults.caMetrics.positionRMSE)
                sprintf("量测 RMSE: %.3f m", mainResults.cvMetrics.measurementRMSE)
                sprintf("达标判定: %s", statusText)
                sprintf("仿真: dt = %.2f s, N = %d", cfg.simulation.dt, cfg.simulation.numSteps)
                };

            if ~isempty(comparisonResults)
                lines = [lines(:); {""; "对比实验摘要"; ...
                    sprintf("失配 CV/CA RMSE: %.3f / %.3f m", ...
                    comparisonResults.modelMismatch.cvMetrics.positionRMSE, ...
                    comparisonResults.modelMismatch.caMetrics.positionRMSE); ...
                    sprintf("投影 CV / EKF RMSE: %.3f / %.3f m", ...
                    comparisonResults.nonlinearObservation.projectedCvMetrics.positionRMSE, ...
                    comparisonResults.nonlinearObservation.ekfMetrics.positionRMSE)}];
            end

            if ~isempty(monteCarloResults)
                lines = [lines(:); {""; "Monte Carlo 摘要"; ...
                    sprintf("实验次数: %d", monteCarloResults.numRuns); ...
                    sprintf("主案例 CV 均值 RMSE: %.3f m", monteCarloResults.meanRMSE_MainCV); ...
                    sprintf("失配 CA 均值 RMSE: %.3f m", monteCarloResults.meanRMSE_MismatchCA); ...
                    sprintf("非线性 EKF 均值 RMSE: %.3f m", monteCarloResults.meanRMSE_NonlinearEKF)}];
            end

            if isstruct(summaryStruct) && isfield(summaryStruct, "exportInfo") && isfield(summaryStruct.exportInfo, "runOutputDir")
                lines = [lines(:); {""; "输出目录"; char(summaryStruct.exportInfo.runOutputDir)}];
            end
        end

        function createComponents(app)
            % 创建并布局全部 UI 控件：左侧参数面板 + 右侧四图 + 底部摘要区。
            app.UIFigure = uifigure("Visible", "off");
            app.UIFigure.Position = [80, 60, 1500, 960];
            app.UIFigure.Name = "任务9 卡尔曼滤波目标跟踪";

            % 顶层布局：左侧参数面板，右侧图表与摘要。
            app.MainGrid = uigridlayout(app.UIFigure, [2, 2]);
            app.MainGrid.ColumnWidth = {360, "1x"};
            app.MainGrid.RowHeight = {"1x", 160};
            app.MainGrid.Padding = [12, 12, 12, 12];

            % 参数面板：集中放置可交互修改的仿真与滤波参数。
            app.ControlPanel = uipanel(app.MainGrid);
            app.ControlPanel.Title = "参数设置";
            app.ControlPanel.Layout.Row = [1 2];
            app.ControlPanel.Layout.Column = 1;

            app.ControlGrid = uigridlayout(app.ControlPanel, [16, 2]);
            app.ControlGrid.RowHeight = {28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 22, 22, 32, 32, 22};
            app.ControlGrid.ColumnWidth = {115, "1x"};
            app.ControlGrid.Padding = [10, 8, 10, 8];
            app.ControlGrid.RowSpacing = 4;
            app.ControlGrid.ColumnSpacing = 6;

            app.TruthModelLabel = uilabel(app.ControlGrid);
            app.TruthModelLabel.Text = "真值模型";
            app.TruthModelLabel.Layout.Row = 1;
            app.TruthModelLabel.Layout.Column = 1;
            app.TruthModelDropDown = uidropdown(app.ControlGrid);
            app.TruthModelDropDown.Items = {'CV', 'CA'};
            app.TruthModelDropDown.Layout.Row = 1;
            app.TruthModelDropDown.Layout.Column = 2;

            app.SeedLabel = uilabel(app.ControlGrid);
            app.SeedLabel.Text = "随机种子";
            app.SeedLabel.Layout.Row = 2;
            app.SeedLabel.Layout.Column = 1;
            app.SeedEditField = uieditfield(app.ControlGrid, "numeric");
            app.SeedEditField.RoundFractionalValues = "on";
            app.SeedEditField.ValueDisplayFormat = "%.0f";
            app.SeedEditField.Layout.Row = 2;
            app.SeedEditField.Layout.Column = 2;

            app.DtLabel = uilabel(app.ControlGrid);
            app.DtLabel.Text = "采样周期";
            app.DtLabel.Layout.Row = 3;
            app.DtLabel.Layout.Column = 1;
            app.DtEditField = uieditfield(app.ControlGrid, "numeric");
            app.DtEditField.Layout.Row = 3;
            app.DtEditField.Layout.Column = 2;

            app.NumStepsLabel = uilabel(app.ControlGrid);
            app.NumStepsLabel.Text = "采样点数";
            app.NumStepsLabel.Layout.Row = 4;
            app.NumStepsLabel.Layout.Column = 1;
            app.NumStepsEditField = uieditfield(app.ControlGrid, "numeric");
            app.NumStepsEditField.RoundFractionalValues = "on";
            app.NumStepsEditField.ValueDisplayFormat = "%.0f";
            app.NumStepsEditField.Layout.Row = 4;
            app.NumStepsEditField.Layout.Column = 2;

            app.MainSigmaLabel = uilabel(app.ControlGrid);
            app.MainSigmaLabel.Text = "主案例噪声 σ";
            app.MainSigmaLabel.Layout.Row = 5;
            app.MainSigmaLabel.Layout.Column = 1;
            app.MainSigmaEditField = uieditfield(app.ControlGrid, "numeric");
            app.MainSigmaEditField.Layout.Row = 5;
            app.MainSigmaEditField.Layout.Column = 2;

            app.MismatchSigmaLabel = uilabel(app.ControlGrid);
            app.MismatchSigmaLabel.Text = "失配案例噪声 σ";
            app.MismatchSigmaLabel.Layout.Row = 6;
            app.MismatchSigmaLabel.Layout.Column = 1;
            app.MismatchSigmaEditField = uieditfield(app.ControlGrid, "numeric");
            app.MismatchSigmaEditField.Layout.Row = 6;
            app.MismatchSigmaEditField.Layout.Column = 2;

            app.RadarRangeLabel = uilabel(app.ControlGrid);
            app.RadarRangeLabel.Text = "雷达距离噪声 σ";
            app.RadarRangeLabel.Layout.Row = 7;
            app.RadarRangeLabel.Layout.Column = 1;
            app.RadarRangeEditField = uieditfield(app.ControlGrid, "numeric");
            app.RadarRangeEditField.Layout.Row = 7;
            app.RadarRangeEditField.Layout.Column = 2;

            app.RadarBearingLabel = uilabel(app.ControlGrid);
            app.RadarBearingLabel.Text = "雷达方位噪声 (°)";
            app.RadarBearingLabel.Layout.Row = 8;
            app.RadarBearingLabel.Layout.Column = 1;
            app.RadarBearingEditField = uieditfield(app.ControlGrid, "numeric");
            app.RadarBearingEditField.Layout.Row = 8;
            app.RadarBearingEditField.Layout.Column = 2;

            app.CVAccelSigmaLabel = uilabel(app.ControlGrid);
            app.CVAccelSigmaLabel.Text = "CV 加速度 σ";
            app.CVAccelSigmaLabel.Layout.Row = 9;
            app.CVAccelSigmaLabel.Layout.Column = 1;
            app.CVAccelSigmaEditField = uieditfield(app.ControlGrid, "numeric");
            app.CVAccelSigmaEditField.Layout.Row = 9;
            app.CVAccelSigmaEditField.Layout.Column = 2;

            app.CAJerkSigmaLabel = uilabel(app.ControlGrid);
            app.CAJerkSigmaLabel.Text = "CA jerk σ";
            app.CAJerkSigmaLabel.Layout.Row = 10;
            app.CAJerkSigmaLabel.Layout.Column = 1;
            app.CAJerkSigmaEditField = uieditfield(app.ControlGrid, "numeric");
            app.CAJerkSigmaEditField.Layout.Row = 10;
            app.CAJerkSigmaEditField.Layout.Column = 2;

            app.MonteCarloLabel = uilabel(app.ControlGrid);
            app.MonteCarloLabel.Text = "Monte Carlo 次数";
            app.MonteCarloLabel.Layout.Row = 11;
            app.MonteCarloLabel.Layout.Column = 1;
            app.MonteCarloEditField = uieditfield(app.ControlGrid, "numeric");
            app.MonteCarloEditField.RoundFractionalValues = "on";
            app.MonteCarloEditField.ValueDisplayFormat = "%.0f";
            app.MonteCarloEditField.Layout.Row = 11;
            app.MonteCarloEditField.Layout.Column = 2;

            app.ExportCheckBox = uicheckbox(app.ControlGrid);
            app.ExportCheckBox.Text = "导出结果";
            app.ExportCheckBox.Layout.Row = 12;
            app.ExportCheckBox.Layout.Column = [1 2];

            app.ArchiveCheckBox = uicheckbox(app.ControlGrid);
            app.ArchiveCheckBox.Text = "归档到时间戳子目录";
            app.ArchiveCheckBox.Layout.Row = 13;
            app.ArchiveCheckBox.Layout.Column = [1 2];

            app.RunMainButton = uibutton(app.ControlGrid, "push");
            app.RunMainButton.Text = "运行主案例";
            app.RunMainButton.ButtonPushedFcn = createCallbackFcn(app, @runMainButtonPushed, true);
            app.RunMainButton.Layout.Row = 14;
            app.RunMainButton.Layout.Column = [1 2];

            app.RunFullButton = uibutton(app.ControlGrid, "push");
            app.RunFullButton.Text = "运行完整分析";
            app.RunFullButton.ButtonPushedFcn = createCallbackFcn(app, @runFullButtonPushed, true);
            app.RunFullButton.Layout.Row = 15;
            app.RunFullButton.Layout.Column = [1 2];

            app.StatusLabel = uilabel(app.ControlGrid);
            app.StatusLabel.Text = "状态：就绪";
            app.StatusLabel.FontWeight = "bold";
            app.StatusLabel.Layout.Row = 16;
            app.StatusLabel.Layout.Column = [1 2];

            % 四图区域：用于展示主案例、非线性观测和 Monte Carlo 相关图表。
            app.PlotGrid = uigridlayout(app.MainGrid, [2, 2]);
            app.PlotGrid.Layout.Row = 1;
            app.PlotGrid.Layout.Column = 2;
            app.PlotGrid.RowHeight = {"1x", "1x"};
            app.PlotGrid.ColumnWidth = {"1x", "1x"};

            app.TrajectoryAxes = uiaxes(app.PlotGrid);
            app.TrajectoryAxes.Layout.Row = 1;
            app.TrajectoryAxes.Layout.Column = 1;
            title(app.TrajectoryAxes, "Main trajectory");

            app.ErrorAxes = uiaxes(app.PlotGrid);
            app.ErrorAxes.Layout.Row = 1;
            app.ErrorAxes.Layout.Column = 2;
            title(app.ErrorAxes, "Main error");

            app.NonlinearAxes = uiaxes(app.PlotGrid);
            app.NonlinearAxes.Layout.Row = 2;
            app.NonlinearAxes.Layout.Column = 1;
            title(app.NonlinearAxes, "Secondary plot");

            app.ComparisonAxes = uiaxes(app.PlotGrid);
            app.ComparisonAxes.Layout.Row = 2;
            app.ComparisonAxes.Layout.Column = 2;
            title(app.ComparisonAxes, "Comparison");

            % 底部摘要文本区：显示关键数值结果、状态提示和导出目录。
            app.SummaryTextArea = uitextarea(app.MainGrid);
            app.SummaryTextArea.Editable = "off";
            app.SummaryTextArea.Layout.Row = 2;
            app.SummaryTextArea.Layout.Column = 2;

            app.UIFigure.Visible = "on";
        end
    end

    methods (Access = public)
        function app = Task9KalmanTrackingApp_exported
            % 构造函数：构建界面组件、注册应用并执行启动回调。
            createComponents(app)
            registerApp(app, app.UIFigure)
            runStartupFcn(app, @startupFcn)
            if nargout == 0
                clear app
            end
        end

        function delete(app)
            delete(app.UIFigure)
        end
    end
end
