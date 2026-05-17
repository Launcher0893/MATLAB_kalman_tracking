function truth = generateTargetTrajectory(modelCfg, simCfg)
%GENERATETARGETTRAJECTORY 生成目标真实轨迹。
%   TRUTH = GENERATETARGETTRAJECTORY(MODELCFG, SIMCFG) 根据用户选定的真实运动模型，
%   在离散时间轴上递推生成目标状态序列，并输出位置、速度、加速度与时间。
%
%   当前支持两类真实运动模型：
%   1. CV（Constant Velocity）：状态为 [x; vx; y; vy]
%   2. CA（Constant Acceleration）：状态为 [x; vx; ax; y; vy; ay]

dt = simCfg.dt;
numSteps = simCfg.numSteps;
time = 0:dt:(numSteps - 1) * dt;

switch upper(modelCfg.type)
    case "CV"
        % CV 真值模型：速度保持常值，过程噪声体现为随机加速度扰动。
        F = [1, dt, 0, 0;
             0, 1,  0, 0;
             0, 0,  1, dt;
             0, 0,  0, 1];
        G = [0.5 * dt^2, 0;
             dt,          0;
             0, 0.5 * dt^2;
             0, dt];

        state = zeros(4, numSteps);
        state(:, 1) = modelCfg.initialState(:);

        for k = 2:numSteps
            accelerationNoise = modelCfg.processNoiseSigma * randn(2, 1);
            state(:, k) = F * state(:, k - 1) + G * accelerationNoise;
        end

        truth.type = "CV";
        truth.states = state;
        truth.position = state([1, 3], :);
        truth.velocity = state([2, 4], :);
        % CV 模型的加速度不是显式状态，因此这里只输出零数组占位。
        truth.acceleration = zeros(2, numSteps);

    case "CA"
        % CA 真值模型：加速度为显式状态，过程噪声体现为随机 jerk 扰动。
        F1 = [1, dt, 0.5 * dt^2;
              0, 1,  dt;
              0, 0,  1];
        F = blkdiag(F1, F1);
        G1 = [dt^3 / 6;
              dt^2 / 2;
              dt];
        G = blkdiag(G1, G1);

        state = zeros(6, numSteps);
        state(:, 1) = modelCfg.initialState(:);

        for k = 2:numSteps
            jerkNoise = modelCfg.processNoiseSigma * randn(2, 1);
            state(:, k) = F * state(:, k - 1) + G * jerkNoise;
        end

        truth.type = "CA";
        truth.states = state;
        truth.position = state([1, 4], :);
        truth.velocity = state([2, 5], :);
        truth.acceleration = state([3, 6], :);

    otherwise
        error("Unsupported truth model type: %s", modelCfg.type);
end

truth.time = time;
end
