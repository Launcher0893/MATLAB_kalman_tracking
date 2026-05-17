function [validMask, effectiveSamplePeriod, sampleStep] = buildMeasurementSchedule(timeVector, requestedSamplePeriod)
%BUILDMEASUREMENTSCHEDULE 构造固定采样周期下的有效量测掩码。
%   [VALIDMASK, EFFECTIVESAMPLEPERIOD, SAMPLESTEP] =
%   BUILDMEASUREMENTSCHEDULE(TIMEVECTOR, REQUESTEDSAMPLEPERIOD)
%   将用户请求的量测周期映射到仿真步长的整数倍，并返回：
%   1. validMask：每个仿真时刻是否存在量测；
%   2. effectiveSamplePeriod：真正采用的量测周期；
%   3. sampleStep：量测间隔对应的仿真步数。

numSteps = numel(timeVector);
if numSteps <= 1
    simulationDt = requestedSamplePeriod;
else
    simulationDt = timeVector(2) - timeVector(1);
end

if nargin < 2 || isempty(requestedSamplePeriod)
    effectiveSamplePeriod = simulationDt;
else
    effectiveSamplePeriod = requestedSamplePeriod;
end

% 量测周期必须与仿真步长对齐，因此这里四舍五入到最接近的整数步。
sampleStep = max(1, round(effectiveSamplePeriod / simulationDt));
effectiveSamplePeriod = sampleStep * simulationDt;

validMask = false(1, numSteps);
validMask(1:sampleStep:end) = true;
end
