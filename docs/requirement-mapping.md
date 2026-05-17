# 课设要求对应完成情况

本文档按照题目“卡尔曼滤波器在运动目标跟踪中的应用”的任务书要求，逐条说明当前项目的实现情况、证据来源和完成状态。

## 一、基本任务完成情况

### 1.1 目标运动轨迹生成模块

| 课设要求 | 当前实现 | 证据 | 完成状态 |
| --- | --- | --- | --- |
| 至少实现 `CV` 模型 | 已实现二维 `CV` 真实轨迹生成 | [`../generateTargetTrajectory.m`](../generateTargetTrajectory.m) | 已完成 |
| 至少实现 `CA` 模型 | 已实现二维 `CA` 真实轨迹生成 | [`../generateTargetTrajectory.m`](../generateTargetTrajectory.m) | 已完成 |
| 机动模型可选 | 未实现 `CT`、Singer 等机动模型 | 无对应实现 | 未纳入当前版本 |
| 支持 `2D` 仿真 | 当前项目采用二维平面 `x-y` 跟踪 | [`../getDefaultConfig.m`](../getDefaultConfig.m) | 已完成 |
| 轨迹参数可调 | 初始状态、过程噪声、采样周期、步数均可配置 | [`../run_kf_tracking.m`](../run_kf_tracking.m), [`../getDefaultConfig.m`](../getDefaultConfig.m) | 已完成 |
| 生成真实位置序列 | 输出 `truth.position`、`truth.velocity`、`truth.acceleration` | [`../generateTargetTrajectory.m`](../generateTargetTrajectory.m) | 已完成 |

### 1.2 传感器测量模拟模块

| 课设要求 | 当前实现 | 证据 | 完成状态 |
| --- | --- | --- | --- |
| 线性观测：直接观测位置 | 已实现二维线性位置量测 | [`../generateMeasurements.m`](../generateMeasurements.m) | 已完成 |
| 非线性观测：雷达距离-测角 | 已实现距离-方位雷达量测 | [`../generateRangeBearingMeasurements.m`](../generateRangeBearingMeasurements.m) | 已完成 |
| 高斯白噪声模拟 | 线性和雷达量测都叠加高斯白噪声 | [`../generateMeasurements.m`](../generateMeasurements.m), [`../generateRangeBearingMeasurements.m`](../generateRangeBearingMeasurements.m) | 已完成 |
| 噪声协方差可调 | `sigmaPosition`、`sigmaRange`、`sigmaBearing` 可调 | [`../getDefaultConfig.m`](../getDefaultConfig.m), [`../run_kf_tracking.m`](../run_kf_tracking.m) | 已完成 |
| 采样周期可设 | 支持 `samplePeriod`，并构造稀疏量测 | [`../buildMeasurementSchedule.m`](../buildMeasurementSchedule.m) | 已完成 |

### 1.3 卡尔曼滤波器核心实现模块

| 课设要求 | 当前实现 | 证据 | 完成状态 |
| --- | --- | --- | --- |
| 标准 `KF` | 已实现 `CV-KF` 和 `CA-KF` | [`../kalman_filter_CV.m`](../kalman_filter_CV.m), [`../kalman_filter_CA.m`](../kalman_filter_CA.m) | 已完成 |
| `EKF` | 已实现基于距离-方位量测的 `EKF` | [`../EKF_range_bearing.m`](../EKF_range_bearing.m) | 已完成 |
| `UKF` | 未实现 | 无对应文件 | 未纳入当前版本 |
| 从零编写预测与更新 | 使用自写递推代码，不依赖高级对象 | [`../runKalmanFilterLinear.m`](../runKalmanFilterLinear.m), [`../EKF_range_bearing.m`](../EKF_range_bearing.m) | 已完成 |
| 完整五步递推 | 状态预测、协方差预测、增益计算、状态更新、协方差更新全部实现 | [`../runKalmanFilterLinear.m`](../runKalmanFilterLinear.m) | 已完成 |
| 初始状态、初始协方差、`Q`、`R` 可设 | 统一放入配置结构体，可脚本与 GUI 调整 | [`../getDefaultConfig.m`](../getDefaultConfig.m), [`../resolveFilterInitialization.m`](../resolveFilterInitialization.m) | 已完成 |

### 1.4 跟踪性能分析与可视化模块

| 课设要求 | 当前实现 | 证据 | 完成状态 |
| --- | --- | --- | --- |
| 真实/量测/估计轨迹对比图 | 已实现主案例轨迹图和非线性观测总览图 | [`../plotTrackingResults.m`](../plotTrackingResults.m), [`../plotExtendedResults.m`](../plotExtendedResults.m) | 已完成 |
| 位置 RMSE | 计算 `x`、`y` 和整体位置 RMSE | [`../computeTrackingMetrics.m`](../computeTrackingMetrics.m) | 已完成 |
| 速度 RMSE | 已计算速度 RMSE | [`../computeTrackingMetrics.m`](../computeTrackingMetrics.m) | 已完成 |
| 误差曲线 | 已绘制位置误差、创新、速度对比等图 | [`../plotTrackingResults.m`](../plotTrackingResults.m) | 已完成 |
| 新息均值与方差分析 | 已统计创新均值、标准差和协方差 | [`../computeTrackingMetrics.m`](../computeTrackingMetrics.m) | 已完成 |
| `3σ` 覆盖率检验 | 已计算 `coverage3SigmaX / Y` | [`../computeTrackingMetrics.m`](../computeTrackingMetrics.m) | 已完成 |
| `Q`、`R`、`P0` 参数影响分析 | 已实现对应敏感性实验 | [`../runComparisonExperiments.m`](../runComparisonExperiments.m) | 已完成 |

### 1.5 多场景对比实验

| 对比场景 | 当前实现 | 证据 | 完成状态 |
| --- | --- | --- | --- |
| `CV` 模型 vs `CA` 模型（模型失配） | 已完成，真实轨迹采用 `CA`，比较 `CV-KF` 与 `CA-KF` | [`../runComparisonExperiments.m`](../runComparisonExperiments.m) | 已完成 |
| 线性观测 vs 非线性观测 | 已完成，比较线性基线、投影近似 `CV-KF` 和 `EKF` | [`../runComparisonExperiments.m`](../runComparisonExperiments.m) | 已完成 |
| 高噪声 vs 低噪声 | 已完成测量噪声敏感性实验 | [`../runComparisonExperiments.m`](../runComparisonExperiments.m) | 已完成 |
| 滤波器初始条件影响 | 已完成初始协方差敏感性实验 | [`../runComparisonExperiments.m`](../runComparisonExperiments.m) | 已完成 |

## 二、扩展任务完成情况

| 扩展任务 | 当前实现情况 | 证据 | 完成状态 |
| --- | --- | --- | --- |
| `IMM` 交互式多模型 | 未实现 | 无对应实现 | 未纳入当前版本 |
| 实时仿真演示 | 未实现 `animatedline` 等实时动态演示 | 无对应实现 | 未纳入当前版本 |
| 视频目标跟踪 | 未实现 | 无对应实现 | 未纳入当前版本 |
| Monte Carlo 仿真 | 已实现 `50` 次重复仿真与统计图 | [`../runMonteCarloExperiments.m`](../runMonteCarloExperiments.m) | 已完成扩展 |
| GUI 界面 | 已实现 GUI 与 `.mlapp` 打包 | [`../Task9KalmanTrackingApp_exported.m`](../Task9KalmanTrackingApp_exported.m), [`../run_kf_tracking_gui.mlapp`](../run_kf_tracking_gui.mlapp) | 已完成扩展 |
| 多传感器融合 | 未实现 | 无对应实现 | 未纳入当前版本 |

## 三、程序规范与界面要求对应情况

| 课设要求 | 当前实现 | 证据 | 完成状态 |
| --- | --- | --- | --- |
| 模块化设计 | 源码已按配置、仿真、滤波、分析、绘图、导出、GUI 分层 | [项目结构文档](./project-structure.md) | 已完成 |
| 核心算法函数独立封装 | `kalman_filter_CV.m`、`kalman_filter_CA.m`、`EKF_range_bearing.m` 等独立存在 | 项目根目录源码文件 | 已完成 |
| 所有参数集中定义 | 主控脚本与默认配置中集中定义 | [`../run_kf_tracking.m`](../run_kf_tracking.m), [`../getDefaultConfig.m`](../getDefaultConfig.m) | 已完成 |
| 图形标注完整 | 图中包含标题、坐标轴标签、图例 | [`../plotTrackingResults.m`](../plotTrackingResults.m), [`../plotExtendedResults.m`](../plotExtendedResults.m) | 已完成 |
| 错误处理 | 已检查维度、采样周期、数值正定性、发散情况 | [`../validateTrackingConfig.m`](../validateTrackingConfig.m), [`../isFinitePositiveDefinite.m`](../isFinitePositiveDefinite.m), [`../applyDivergenceFallback.m`](../applyDivergenceFallback.m) | 已完成 |
| MATLAB R2020a 及以上 | 当前已在 MATLAB R2024a 环境中运行验证 | 项目实际运行记录 | 已完成 |

## 四、技术指标对应情况

### 1. 仿真维度与时长

| 技术指标 | 当前实现 | 结论 |
| --- | --- | --- |
| `2D` 平面仿真 | 项目默认使用 `x-y` 二维平面 | 满足 |
| 采样周期可调 | 当前默认 `dt = 1.0 s`，可修改 | 满足 |
| 仿真点数 `>= 100` | 当前默认 `150` 点，且配置校验要求至少 `100` 点 | 满足 |

### 2. 真实运动模型

| 技术指标 | 当前实现 | 结论 |
| --- | --- | --- |
| `CV` 真实轨迹 | 已实现 | 满足 |
| `CA` 真实轨迹 | 已实现 | 满足 |

### 3. 主案例 RMSE 指标

当前结果来自 [`../outputs/summary.txt`](../outputs/summary.txt)：

- 主案例 `CV-KF` 位置 `RMSE = 3.5091 m`
- 主案例测量噪声标准差 `σ_R = 5.0 m`
- 课程指标要求：模型匹配情况下位置 `RMSE <= 2σ_R = 10.0 m`

结论：**满足主案例位置估计 RMSE 技术指标。**

### 4. 速度估计 RMSE

当前结果来自 [`../outputs/summary.txt`](../outputs/summary.txt)：

- 主案例 `CV-KF` 速度 `RMSE = 1.0561 m/s`

结论：**已给出明确数值结果，满足“达到可接受收敛精度并提供数值结果”的要求。**

### 5. 非线性处理

| 技术指标 | 当前实现 | 结论 |
| --- | --- | --- |
| `EKF` 雅可比矩阵计算正确 | 已显式实现非线性观测雅可比 | 满足 |
| 发散检测与处理 | 已实现正定性检查和发散冻结回退 | 满足 |

### 6. Monte Carlo 次数

当前结果来自 [`../outputs/summary.txt`](../outputs/summary.txt)：

- `Runs = 50`

结论：**满足扩展建议中的 “建议 >= 50 次”。**

## 五、当前项目的整体完成判断

### 核心任务

当前项目已经完成以下课程核心内容：

- `CV` 与 `CA` 真实轨迹生成
- 线性位置量测与雷达距离-方位量测模拟
- `CV-KF`、`CA-KF` 和 `EKF`
- 误差分析、创新统计、`3σ` 覆盖率、`NIS`
- 模型失配、非线性观测、测量噪声、初始协方差、过程噪声对比实验
- 一键主脚本运行与结果导出

结论：**核心任务已完成，可以作为课设主体提交。**

### 扩展能力

当前已完成的扩展能力包括：

- `Monte Carlo` 统计仿真
- GUI 图形交互界面
- `.mlapp` 打包交付

结论：**项目不只是满足基础要求，还具备课程加分项。**
