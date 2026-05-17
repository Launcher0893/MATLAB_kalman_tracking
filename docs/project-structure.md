# 项目文件结构与依赖关系

本文档说明项目的源码组织方式、关键模块职责，以及脚本入口与 GUI 入口的实际调用关系。

## 目录结构

下面给出项目根目录的关键文件结构。为便于阅读，省略 `.matlab_prefdir` 和 `outputs/run_时间戳/` 等重复归档细节，只保留课程交付相关的核心文件。

```text
task09_kalman_tracking/
├─ run_kf_tracking.m
├─ run_kf_tracking_gui.m
├─ run_kf_tracking_gui.mlapp
├─ build_task9_mlapp.m
├─ Task9KalmanTrackingApp_exported.m
├─ getDefaultConfig.m
├─ synchronizeTrackingConfig.m
├─ validateTrackingConfig.m
├─ runMainTrackingCase.m
├─ runComparisonExperiments.m
├─ runMonteCarloExperiments.m
├─ runTrackingScenario.m
├─ generateTargetTrajectory.m
├─ generateMeasurements.m
├─ generateRangeBearingMeasurements.m
├─ buildMeasurementSchedule.m
├─ buildCVModel.m
├─ buildCAModel.m
├─ kalman_filter_CV.m
├─ kalman_filter_CA.m
├─ EKF_range_bearing.m
├─ extendedKalmanFilterCA_RangeBearing.m
├─ runKalmanFilterLinear.m
├─ resolveFilterInitialization.m
├─ computeTrackingMetrics.m
├─ plotTrackingResults.m
├─ plotExtendedResults.m
├─ exportResultsBundle.m
├─ applyDivergenceFallback.m
├─ attachMeasurementData.m
├─ isFinitePositiveDefinite.m
├─ wrapToPiLocal.m
├─ bilingualText.m
├─ outputs/
│  ├─ summary.txt
│  ├─ summary.mat
│  ├─ experiment_metrics.csv
│  ├─ monte_carlo_rmse.csv
│  ├─ 07_Main_linear_tracking_result.png
│  ├─ 08_Main_linear_error_diagnostics.png
│  ├─ 09_Nonlinear_observation_summary.png
│  └─ 10_EKF_diagnostics.png
└─ docs/
   ├─ README.md
   ├─ project-structure.md
   ├─ requirement-mapping.md
   ├─ run-and-outputs.md
   └─ test-checklist.md
```

## 模块分层

| 分层 | 关键文件 | 主要职责 |
| --- | --- | --- |
| 入口层 | [`../run_kf_tracking.m`](../run_kf_tracking.m), [`../run_kf_tracking_gui.m`](../run_kf_tracking_gui.m), [`../build_task9_mlapp.m`](../build_task9_mlapp.m) | 启动主流程、GUI 和 `.mlapp` 打包 |
| 配置层 | [`../getDefaultConfig.m`](../getDefaultConfig.m), [`../synchronizeTrackingConfig.m`](../synchronizeTrackingConfig.m), [`../validateTrackingConfig.m`](../validateTrackingConfig.m) | 构造默认配置、同步派生参数、校验输入合法性 |
| 场景调度层 | [`../runMainTrackingCase.m`](../runMainTrackingCase.m), [`../runComparisonExperiments.m`](../runComparisonExperiments.m), [`../runMonteCarloExperiments.m`](../runMonteCarloExperiments.m), [`../runTrackingScenario.m`](../runTrackingScenario.m) | 组织主案例、对比实验和 Monte Carlo 仿真 |
| 仿真生成层 | [`../generateTargetTrajectory.m`](../generateTargetTrajectory.m), [`../generateMeasurements.m`](../generateMeasurements.m), [`../generateRangeBearingMeasurements.m`](../generateRangeBearingMeasurements.m), [`../buildMeasurementSchedule.m`](../buildMeasurementSchedule.m) | 生成真实轨迹、线性量测、雷达量测和稀疏采样掩码 |
| 滤波核心层 | [`../buildCVModel.m`](../buildCVModel.m), [`../buildCAModel.m`](../buildCAModel.m), [`../kalman_filter_CV.m`](../kalman_filter_CV.m), [`../kalman_filter_CA.m`](../kalman_filter_CA.m), [`../EKF_range_bearing.m`](../EKF_range_bearing.m), [`../runKalmanFilterLinear.m`](../runKalmanFilterLinear.m), [`../resolveFilterInitialization.m`](../resolveFilterInitialization.m) | 构造状态空间模型、初始化滤波器、执行 KF/EKF 递推 |
| 分析与绘图层 | [`../computeTrackingMetrics.m`](../computeTrackingMetrics.m), [`../plotTrackingResults.m`](../plotTrackingResults.m), [`../plotExtendedResults.m`](../plotExtendedResults.m) | 计算 RMSE / NIS / 3σ 覆盖率 / 收敛步数，并绘图 |
| 导出与工具层 | [`../exportResultsBundle.m`](../exportResultsBundle.m), [`../attachMeasurementData.m`](../attachMeasurementData.m), [`../applyDivergenceFallback.m`](../applyDivergenceFallback.m), [`../isFinitePositiveDefinite.m`](../isFinitePositiveDefinite.m), [`../wrapToPiLocal.m`](../wrapToPiLocal.m), [`../bilingualText.m`](../bilingualText.m) | 导出结果、附加量测、处理发散与数值稳定性、处理角度回卷 |
| GUI 层 | [`../Task9KalmanTrackingApp_exported.m`](../Task9KalmanTrackingApp_exported.m), [`../run_kf_tracking_gui.mlapp`](../run_kf_tracking_gui.mlapp) | 提供参数交互、图表展示、摘要显示和导出能力 |

## 主脚本调用链

下面的 Mermaid 图展示 `run_kf_tracking.m` 的实际主流程。

```mermaid
flowchart TD
    A[run_kf_tracking.m]
    A --> B[getDefaultConfig]
    B --> C[synchronizeTrackingConfig]
    C --> D[validateTrackingConfig]
    D --> E[runMainTrackingCase]
    D --> F[runComparisonExperiments]
    D --> G[runMonteCarloExperiments]
    E --> H[runTrackingScenario]
    F --> I[runTrackingScenario]
    G --> J[runTrackingScenario]
    H --> K[generateTargetTrajectory]
    H --> L[generateMeasurements]
    H --> M[kalman_filter_CV / kalman_filter_CA]
    I --> N[generateRangeBearingMeasurements]
    I --> O[EKF_range_bearing]
    M --> P[runKalmanFilterLinear]
    O --> Q[computeTrackingMetrics]
    P --> Q
    E --> R[plotTrackingResults]
    F --> S[plotExtendedResults]
    A --> T[exportResultsBundle]
```

### 说明

- `runTrackingScenario` 是统一场景调度核心，负责将真实轨迹生成、量测生成和滤波过程串起来。
- 线性 `CV-KF` 和 `CA-KF` 都复用 [`../runKalmanFilterLinear.m`](../runKalmanFilterLinear.m)。
- 非线性观测场景下，`EKF_range_bearing` 直接处理雷达距离-方位量测。
- 结果导出统一在 [`../exportResultsBundle.m`](../exportResultsBundle.m) 中完成。

## GUI 调用链

下面的 Mermaid 图展示 GUI 入口和主要逻辑链路。

```mermaid
flowchart TD
    A[run_kf_tracking_gui.m]
    A --> B{是否存在 .mlapp}
    B -->|是| C[openmlapp]
    B -->|否或打开失败| D[Task9KalmanTrackingApp_exported]
    D --> E[startupFcn]
    E --> F[getDefaultConfig]
    F --> G[synchronizeTrackingConfig]
    G --> H[populateControlsFromConfig]
    H --> I[runAnalysis]
    I --> J[readConfigFromControls]
    J --> K[validateTrackingConfig]
    K --> L[runMainTrackingCase]
    I --> M[runComparisonExperiments]
    I --> N[runMonteCarloExperiments]
    I --> O[exportResultsBundle]
    I --> P[renderDashboard]
    I --> Q[buildSummaryLines]
```

### 说明

- [`../run_kf_tracking_gui.m`](../run_kf_tracking_gui.m) 是 GUI 启动器，优先尝试打开 `.mlapp`。
- [`../Task9KalmanTrackingApp_exported.m`](../Task9KalmanTrackingApp_exported.m) 是 GUI 的导出源码类，也是 `.mlapp` 打包时的真实逻辑来源。
- GUI 内部复用与脚本版相同的配置、场景调度、滤波、分析和导出函数，因此脚本版和 GUI 版结果口径一致。

## 关键依赖关系总结

- 配置层是所有模块的共同上游。
- 场景调度层依赖仿真生成层和滤波核心层。
- 分析与绘图层依赖场景结果结构体和指标计算结果。
- 导出层依赖图窗对象以及汇总后的 `summaryStruct`。
- GUI 层不重新实现算法，而是复用脚本版的全部核心逻辑。
