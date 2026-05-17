# 项目文档总览

本目录用于集中存放“卡尔曼滤波器在运动目标跟踪中的应用”MATLAB 课设项目的交付文档。文档内容围绕课程验收与报告撰写展开，重点覆盖项目结构、功能与课设要求的对应关系、运行方式、输出产物说明和测试验收清单。

## 项目概述

本项目实现了一个基于 MATLAB 的二维运动目标跟踪仿真系统，核心能力包括：

- 基于 `CV`（匀速）和 `CA`（匀加速）模型生成二维真实轨迹。
- 模拟线性位置观测和雷达距离-方位非线性观测。
- 从零实现 `CV-KF`、`CA-KF` 和 `EKF`，不依赖 `vision.KalmanFilter` 等高级对象。
- 执行主案例、模型失配、非线性观测、测量噪声敏感性、初始协方差敏感性、过程噪声敏感性和 Monte Carlo 统计分析。
- 自动绘图、导出摘要文本、指标表和图像文件。
- 提供 GUI 交互界面和 `.mlapp` 打包能力。

## 文档导航

- [项目文件结构与依赖关系](./project-structure.md)
- [课设要求对应完成情况](./requirement-mapping.md)
- [运行方式与输出说明](./run-and-outputs.md)
- [测试验收清单](./test-checklist.md)

## 快速运行

### 1. 脚本入口

在 MATLAB 中切换到项目根目录后运行：

```matlab
run_kf_tracking
```

对应主脚本：[`../run_kf_tracking.m`](../run_kf_tracking.m)

### 2. GUI 入口

```matlab
app = run_kf_tracking_gui();
```

对应入口：[`../run_kf_tracking_gui.m`](../run_kf_tracking_gui.m)

### 3. 生成 `.mlapp`

```matlab
mlappPath = build_task9_mlapp();
```

对应脚本：[`../build_task9_mlapp.m`](../build_task9_mlapp.m)

注：生成`.mlapp`文件后，GUI入口`run_kf_tracking_gui.m`会被遮蔽，若此时要运行GUI入口，请删除`.mlapp`文件。

## 当前已验证结果摘要

以下结果来自当前项目根目录下的导出摘要文件 [`../outputs/summary.txt`](../outputs/summary.txt)：

- 主案例 `CV-KF` 位置 `RMSE = 3.5091 m`，满足 `<= 2σ_R` 的课程指标。
- 主案例位置量测 `RMSE = 6.6209 m`，滤波结果明显优于原始量测。
- 模型失配实验中，`CV-KF / CA-KF` 位置 `RMSE = 18.8925 / 7.6817 m`，体现模型匹配的重要性。
- 非线性观测实验中，投影近似 `CV-KF / EKF` 位置 `RMSE = 6.9350 / 6.6050 m`，`EKF` 略优。
- `Monte Carlo` 重复仿真 `50` 次，`EKF divergence count = 0`。

可直接查看的代表性结果文件：

- [文本摘要 `summary.txt`](../outputs/summary.txt)
- [实验指标表 `experiment_metrics.csv`](../outputs/experiment_metrics.csv)
- [Monte Carlo 明细 `monte_carlo_rmse.csv`](../outputs/monte_carlo_rmse.csv)

## 代表性输出图

### 主案例线性跟踪结果

![主案例线性跟踪结果](../outputs/07_Main_linear_tracking_result.png)

文件链接：[07_Main_linear_tracking_result.png](../outputs/07_Main_linear_tracking_result.png)

### 非线性观测结果总览

![非线性观测结果总览](../outputs/09_Nonlinear_observation_summary.png)

文件链接：[09_Nonlinear_observation_summary.png](../outputs/09_Nonlinear_observation_summary.png)

### EKF 诊断图

![EKF 诊断图](../outputs/10_EKF_diagnostics.png)

文件链接：[10_EKF_diagnostics.png](../outputs/10_EKF_diagnostics.png)

## 推荐阅读顺序

1. 先阅读 [课设要求对应完成情况](./requirement-mapping.md)，快速判断项目完成度。
2. 再看 [项目文件结构与依赖关系](./project-structure.md)，理解代码组织与模块调用链。
3. 然后看 [运行方式与输出说明](./run-and-outputs.md)，掌握脚本、GUI 与结果文件的使用方法。
4. 最后参考 [测试验收清单](./test-checklist.md)，作为课程验收和答辩前的检查依据。
