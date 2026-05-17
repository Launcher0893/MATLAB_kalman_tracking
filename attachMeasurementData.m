function result = attachMeasurementData(result, measurements, measurementCartesian)
%ATTACHMEASUREMENTDATA 将滤波器实际使用的量测附加到结果结构体中。
%   RESULT = ATTACHMEASUREMENTDATA(RESULT, MEASUREMENTS, MEASUREMENTCARTESIAN)
%   用于在滤波完成后保留：
%   1. 原始量测矩阵；
%   2. 有效量测掩码；
%   3. 可选的直角坐标等效量测。
%
%   这些字段主要供误差统计、创新分析和绘图模块使用。

result.measurementUsed = measurements.z;

if isfield(measurements, "validMask")
    result.measurementValidMask = measurements.validMask;
end

% 对雷达量测场景，measurementCartesian 一般表示投影后的直角坐标量测。
if nargin >= 3 && ~isempty(measurementCartesian)
    result.measurementUsedCartesian = measurementCartesian;
elseif strcmpi(measurements.type, "position2d")
    % 对线性位置量测场景，原始量测本身就是直角坐标量测。
    result.measurementUsedCartesian = measurements.z;
end
end
