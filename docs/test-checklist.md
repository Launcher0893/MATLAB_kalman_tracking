# 测试验收清单

本文档作为课程交付前的验收检查清单使用。风格上以“测试项 + 操作方法 + 预期结果 + 证据来源”为主，便于答辩前逐项核对。

## 一、环境与启动

| 测试项 | 操作方法 | 预期结果 | 证据来源 |
| --- | --- | --- | --- |
| MATLAB 环境可用 | 启动 MATLAB 并进入项目目录 | MATLAB 能正常进入项目根目录 | 本地 MATLAB 环境 |
| 项目根目录可识别 | 查看当前目录是否包含 `run_kf_tracking.m` | 主控脚本存在 | [`../run_kf_tracking.m`](../run_kf_tracking.m) |
| 关键源码文件完整 | 检查 `kalman_filter_CV.m`、`kalman_filter_CA.m`、`EKF_range_bearing.m` 等是否存在 | 所有核心源码存在 | 项目根目录源码文件 |

## 二、主脚本运行

| 测试项 | 操作方法 | 预期结果 | 证据来源 |
| --- | --- | --- | --- |
| 主脚本可运行 | 在 MATLAB 执行 `run_kf_tracking` | 无语法错误，正常完成分析流程 | [`../run_kf_tracking.m`](../run_kf_tracking.m) |
| 配置同步正常 | 修改主控脚本中的 `dt` 或噪声参数后重新运行 | 程序不因配置不一致而报错 | [`../synchronizeTrackingConfig.m`](../synchronizeTrackingConfig.m) |
| 配置校验正常 | 输入非法配置（如 `numSteps < 100` 或 `dt <= 0`） | 程序给出明确错误提示 | [`../validateTrackingConfig.m`](../validateTrackingConfig.m) |

## 三、GUI 启动与交互

| 测试项 | 操作方法 | 预期结果 | 证据来源 |
| --- | --- | --- | --- |
| GUI 可启动 | 执行 `app = run_kf_tracking_gui();` | GUI 窗口正常打开 | [`../run_kf_tracking_gui.m`](../run_kf_tracking_gui.m) |
| GUI 导出类可用 | 在 `.mlapp` 缺失或打开失败时启动 GUI | 自动回退到 `Task9KalmanTrackingApp_exported` | [`../Task9KalmanTrackingApp_exported.m`](../Task9KalmanTrackingApp_exported.m) |
| 主案例按钮可用 | 在 GUI 中点击“运行主案例” | 更新图表和摘要区 | GUI 界面行为 |
| 完整分析按钮可用 | 在 GUI 中点击“运行完整分析” | 执行对比实验、Monte Carlo 和导出 | GUI 界面行为 |

## 四、主案例功能验收

| 测试项 | 操作方法 | 预期结果 | 证据来源 |
| --- | --- | --- | --- |
| `CV` 真值轨迹生成 | 运行主脚本默认主案例 | 成功生成 `truth.position` 和 `truth.velocity` | [`../generateTargetTrajectory.m`](../generateTargetTrajectory.m) |
| 线性位置量测生成 | 检查主案例中的 `measurements.z` | 成功生成二维带噪量测 | [`../generateMeasurements.m`](../generateMeasurements.m) |
| `CV-KF` 运行正常 | 检查主案例结果结构体中的 `cvResult` | 获得状态估计、协方差、创新历史 | [`../kalman_filter_CV.m`](../kalman_filter_CV.m) |
| `CA-KF` 运行正常 | 检查主案例结果结构体中的 `caResult` | 获得状态估计、协方差、创新历史 | [`../kalman_filter_CA.m`](../kalman_filter_CA.m) |
| 主案例位置 RMSE 达标 | 查看 `summary.txt` | `CV position RMSE <= 2σ_R` | [`../outputs/summary.txt`](../outputs/summary.txt) |

## 五、模型失配实验验收

| 测试项 | 操作方法 | 预期结果 | 证据来源 |
| --- | --- | --- | --- |
| `CA` 真值 + `CV-KF`/`CA-KF` 对比 | 运行完整分析 | 成功生成模型失配对比图 | [`../runComparisonExperiments.m`](../runComparisonExperiments.m) |
| 模型失配效果明显 | 查看 `summary.txt` 或指标表 | `CV-KF` 位置 RMSE 明显高于 `CA-KF` | [`../outputs/summary.txt`](../outputs/summary.txt), [`../outputs/experiment_metrics.csv`](../outputs/experiment_metrics.csv) |

## 六、非线性观测实验验收

| 测试项 | 操作方法 | 预期结果 | 证据来源 |
| --- | --- | --- | --- |
| 雷达量测生成 | 运行完整分析 | 成功生成距离-方位量测及投影量测 | [`../generateRangeBearingMeasurements.m`](../generateRangeBearingMeasurements.m) |
| `EKF` 运行正常 | 检查 `ekfResult` | 获得状态估计、创新和创新协方差 | [`../EKF_range_bearing.m`](../EKF_range_bearing.m) |
| 非线性观测结果图生成 | 运行完整分析 | 生成非线性观测总览和 EKF 诊断图 | [`../plotExtendedResults.m`](../plotExtendedResults.m) |
| 方位角回卷处理正常 | 检查 EKF 中方位创新处理 | 方位创新使用 `wrapToPiLocal` 回卷 | [`../wrapToPiLocal.m`](../wrapToPiLocal.m) |

## 七、敏感性实验验收

| 测试项 | 操作方法 | 预期结果 | 证据来源 |
| --- | --- | --- | --- |
| 测量噪声敏感性 | 运行完整分析 | 成功生成测量噪声敏感性图 | [`../runComparisonExperiments.m`](../runComparisonExperiments.m) |
| 初始协方差敏感性 | 运行完整分析 | 成功生成初始协方差敏感性图 | [`../runComparisonExperiments.m`](../runComparisonExperiments.m) |
| 过程噪声敏感性 | 运行完整分析 | 成功生成过程噪声敏感性图 | [`../runComparisonExperiments.m`](../runComparisonExperiments.m) |

## 八、指标统计验收

| 测试项 | 操作方法 | 预期结果 | 证据来源 |
| --- | --- | --- | --- |
| 位置 RMSE | 检查 `metrics.positionRMSE` | 成功输出整体位置 RMSE | [`../computeTrackingMetrics.m`](../computeTrackingMetrics.m) |
| 速度 RMSE | 检查 `metrics.velocityRMSE` | 成功输出速度 RMSE | [`../computeTrackingMetrics.m`](../computeTrackingMetrics.m) |
| 创新统计 | 检查 `innovationMean`、`innovationStd`、`innovationCov` | 成功输出创新统计 | [`../computeTrackingMetrics.m`](../computeTrackingMetrics.m) |
| `3σ` 覆盖率 | 检查 `coverage3SigmaX / Y` | 成功输出覆盖率 | [`../computeTrackingMetrics.m`](../computeTrackingMetrics.m) |
| `NIS` 均值 | 检查 `nisMean` | 成功输出一致性指标 | [`../computeTrackingMetrics.m`](../computeTrackingMetrics.m) |
| 收敛步数 | 检查 `settlingStep` | 成功输出收敛步数 | [`../computeTrackingMetrics.m`](../computeTrackingMetrics.m) |

## 九、Monte Carlo 验收

| 测试项 | 操作方法 | 预期结果 | 证据来源 |
| --- | --- | --- | --- |
| Monte Carlo 可运行 | 运行完整分析 | 正常完成多次重复仿真 | [`../runMonteCarloExperiments.m`](../runMonteCarloExperiments.m) |
| 重复次数满足要求 | 查看 `summary.txt` | `Runs >= 50` | [`../outputs/summary.txt`](../outputs/summary.txt) |
| Monte Carlo 图生成 | 查看输出目录 | 存在 `Monte Carlo RMSE` 分布图 | `../outputs/*.png` |
| Monte Carlo 明细表导出 | 查看输出目录 | 存在 `monte_carlo_rmse.csv` | [`../outputs/monte_carlo_rmse.csv`](../outputs/monte_carlo_rmse.csv) |

## 十、导出功能验收

| 测试项 | 操作方法 | 预期结果 | 证据来源 |
| --- | --- | --- | --- |
| 文本摘要导出 | 运行脚本并开启导出 | 生成 `summary.txt` | [`../outputs/summary.txt`](../outputs/summary.txt) |
| MAT 文件导出 | 运行脚本并开启导出 | 生成 `summary.mat` | [`../outputs/summary.mat`](../outputs/summary.mat) |
| 实验指标表导出 | 运行脚本并开启导出 | 生成 `experiment_metrics.csv` | [`../outputs/experiment_metrics.csv`](../outputs/experiment_metrics.csv) |
| 图像导出 | 运行脚本并开启导出 | 生成 `.png` 与 `.fig` 图文件 | `../outputs/*.png`, `../outputs/*.fig` |

## 十一、数值稳定性与异常处理验收

| 测试项 | 操作方法 | 预期结果 | 证据来源 |
| --- | --- | --- | --- |
| 协方差正定性检查 | 检查滤波器递推逻辑 | 在关键位置检查矩阵正定性 | [`../isFinitePositiveDefinite.m`](../isFinitePositiveDefinite.m) |
| 发散回退处理 | 检查滤波器发散逻辑 | 发散后冻结到最后有效时刻 | [`../applyDivergenceFallback.m`](../applyDivergenceFallback.m) |
| 初始化维数检查 | 输入与状态维数不匹配的初始值 | 程序给出明确错误 | [`../resolveFilterInitialization.m`](../resolveFilterInitialization.m) |

## 十二、建议验收顺序

为提高课程验收效率，建议按以下顺序进行：

1. 运行主脚本 `run_kf_tracking`
2. 查看 [`../outputs/summary.txt`](../outputs/summary.txt)
3. 查看主案例图和非线性观测图
4. 查看 [`../outputs/experiment_metrics.csv`](../outputs/experiment_metrics.csv)
5. 启动 GUI 并验证“运行主案例 / 运行完整分析”按钮
6. 若需要答辩展示，再打开 `.fig` 文件或 GUI 现场演示
