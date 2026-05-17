function model = buildCAModel(dt, sigmaJerk, measurementNoiseSigma)
%BUILDCAMODEL 构造二维匀加速运动模型的状态空间矩阵。
%   MODEL = BUILDCAMODEL(DT, SIGMAJERK, MEASUREMENTNOISESIGMA)
%   返回线性 CA-KF 所需的 F、Q、H、R 以及状态标签。
%
%   状态向量定义为：
%       x_k = [x; vx; ax; y; vy; ay]
%   即位置、速度、加速度都被显式建模。

% 单方向 3 维 CA 模型，再通过块对角方式扩展到二维平面。
F1 = [1, dt, 0.5 * dt^2;
      0, 1,  dt;
      0, 0,  1];
F = blkdiag(F1, F1);

% 过程噪声协方差：以随机 jerk 驱动 CA 模型。
Q1 = sigmaJerk^2 * [dt^5 / 20, dt^4 / 8, dt^3 / 6;
                    dt^4 / 8,  dt^3 / 3, dt^2 / 2;
                    dt^3 / 6,  dt^2 / 2, dt];
Q = blkdiag(Q1, Q1);

% 线性量测仍然只观测二维位置，不直接观测速度和加速度。
H = [1, 0, 0, 0, 0, 0;
     0, 0, 0, 1, 0, 0];

R = (measurementNoiseSigma ^ 2) * eye(2);

model.F = F;
model.Q = Q;
model.H = H;
model.R = R;
model.stateLabels = ["x", "vx", "ax", "y", "vy", "ay"];
end
