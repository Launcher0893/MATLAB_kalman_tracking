function app = run_kf_tracking_gui(varargin)
%RUN_KF_TRACKING_GUI 启动任务 9 卡尔曼滤波目标跟踪 GUI。
%   APP = RUN_KF_TRACKING_GUI() 启动交互式界面，支持参数调节、
%   主案例运行、完整分析运行和结果导出。
%
%   APP = RUN_KF_TRACKING_GUI("embedded") 供内部复用，直接实例化
%   AppBase 类对象而不打开独立的 .mlapp 文件。该模式主要用于
%   build_task9_mlapp.m 在打包时复用同一份源码逻辑。
%
%   启动策略：
%   1. 若项目根目录存在 run_kf_tracking_gui.mlapp，则优先通过 openmlapp 打开；
%   2. 若 .mlapp 不存在或打开失败，则退回到同源导出类
%      Task9KalmanTrackingApp_exported，保证 GUI 仍然可用。

launchMode = "";
if nargin >= 1
    launchMode = string(varargin{1});
end

% embedded 模式直接返回 AppBase 对象，不走 .mlapp 打开流程。
if launchMode == "embedded"
    app = Task9KalmanTrackingApp_exported();
    return;
end

mlappPath = fullfile(fileparts(mfilename("fullpath")), "run_kf_tracking_gui.mlapp");
if exist(mlappPath, "file") == 2
    try
        app = openmlapp(mlappPath);
        return;
    catch
        % 若正式 .mlapp 打开失败，则退回到同源导出类，保证功能可用。
    end
end

app = Task9KalmanTrackingApp_exported();
end
