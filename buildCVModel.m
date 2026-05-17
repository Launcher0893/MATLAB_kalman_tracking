function model = buildCVModel(dt, sigmaAcceleration, measurementNoiseSigma)
%BUILDCVMODEL 构造二维匀速运动模型的状态空间矩阵。
%   MODEL = BUILDCVMODEL(DT, SIGMAACCELERATION, MEASUREMENTNOISESIGMA)
%   返回线性 CV-KF 所需的 F、Q、H、R 以及状态标签。
%
%   状态向量定义为：
%       x_k = [x; vx; y; vy]
%   其中位置和速度分别在 x、y 两个方向上独立演化。

% 状态转移矩阵：假设一个采样周期内速度保持常值。
F = [1, dt, 0, 0;
     0, 1,  0, 0;
     0, 0,  1, dt;
     0, 0,  0, 1];

% 过程噪声协方差：以随机加速度驱动 CV 模型。
Q1 = sigmaAcceleration^2 * [dt^4 / 4, dt^3 / 2;
                            dt^3 / 2, dt^2];
Q = blkdiag(Q1, Q1);

% 观测矩阵：线性量测直接观测二维位置，不直接观测速度。
H = [1, 0, 0, 0;
     0, 0, 1, 0];

% 量测噪声协方差：假设 x、y 两个方向量测噪声相互独立且方差相同。
R = (measurementNoiseSigma ^ 2) * eye(2);

model.F = F;
model.Q = Q;
model.H = H;
model.R = R;
model.stateLabels = ["x", "vx", "y", "vy"];
end
