function outputPath = build_task9_mlapp()
%BUILD_TASK9_MLAPP 生成课程提交所需的 .mlapp 文件。
%   OUTPUTPATH = BUILD_TASK9_MLAPP() 使用 App Designer 内部序列化接口，
%   将 Task9KalmanTrackingApp_exported.m 打包成正式的
%   run_kf_tracking_gui.mlapp 文件。
%
%   主要用途：
%   1. 为课程提交提供标准 .mlapp 交付物；
%   2. 保证 GUI 既能以源码类运行，也能以 App Designer 文件运行；
%   3. 当项目目录不可写时，自动回退到系统临时目录输出。

projectRoot = fileparts(mfilename("fullpath"));
classFile = char(fullfile(projectRoot, "Task9KalmanTrackingApp_exported.m"));
outputPath = char(fullfile(projectRoot, "run_kf_tracking_gui.mlapp"));
tempOutputPath = char(fullfile(tempdir, "run_kf_tracking_gui.mlapp"));

% 将导出类的类名和构造函数名替换成 .mlapp 需要的类名。
codeText = fileread(classFile);
codeText = strrep(codeText, "classdef Task9KalmanTrackingApp_exported", "classdef run_kf_tracking_gui");
codeText = strrep(codeText, "function app = Task9KalmanTrackingApp_exported", "function app = run_kf_tracking_gui");
codeText = strrep(codeText, "TASK9KALMANTRACKINGAPP_EXPORTED", "RUN_KF_TRACKING_GUI");

% 先实例化一次导出类，供序列化器读取界面结构。
tempApp = Task9KalmanTrackingApp_exported();
cleanupApp = onCleanup(@() delete(tempApp));
tempApp.UIFigure.Visible = "off";

serializer = appdesigner.internal.serialization.MLAPPSerializer(tempOutputPath, tempApp.UIFigure);
serializer.OverwriteTargetFile = true;
serializer.MatlabCodeText = codeText;
serializer.Callbacks = struct.empty;
serializer.StartupCallback = struct("Name", "startupFcn", "Code", "startupFcn(app);");
serializer.EditableSectionCode = {};
serializer.InputParameters = {struct("Name", "launchMode", "Value", "embedded")};
serializer.ClassName = "run_kf_tracking_gui";

metadata = appdesigner.internal.model.MetadataModel();
metadata.Name = "run_kf_tracking_gui";
metadata.Description = "Task 9 Kalman tracking GUI";
serializer.Metadata = metadata;

serializer.save();

% 若项目目录可写，则将临时生成的 .mlapp 复制回项目目录。
if canWriteMlappTarget(outputPath)
    copyfile(tempOutputPath, outputPath, "f");
    fprintf("MLAPP 已写入项目目录: %s\n", outputPath);
else
    outputPath = tempOutputPath;
    fprintf("项目目录不可写，MLAPP 写入临时目录: %s\n", tempOutputPath);
end
end

function tf = canWriteMlappTarget(targetPath)
%CANWRITEMLAPPTARGET 检查目标目录是否允许写入 .mlapp 文件。
tf = true;
[targetDir, ~, ~] = fileparts(targetPath);
probePath = fullfile(targetDir, ".mlapp_write_probe.tmp");
[fid, ~] = fopen(probePath, "w");
if fid < 0
    tf = false;
    return;
end
fclose(fid);
delete(probePath);
end
