# 运行方式与输出说明

本文档说明项目的运行环境、主入口脚本、GUI 启动方式、`.mlapp` 打包方式，以及 `outputs/` 目录下主要结果文件的用途。

## 一、运行环境

### 推荐环境

- MATLAB `R2020a` 及以上版本
- 当前项目已在 MATLAB `R2024a` 环境下完成运行验证
- 依赖 MATLAB 基础功能，无需额外安装专用工具箱对象

### 当前项目路径

项目根目录：

```text
D:\Program Files\Code\VS Code\MATLAB\task09_kalman_tracking
```

## 二、主控脚本运行

### 1. 运行入口

在 MATLAB 中切换到项目根目录后执行：

```matlab
run_kf_tracking
```

对应文件：[`../run_kf_tracking.m`](../run_kf_tracking.m)

### 2. 主控脚本会做什么

`run_kf_tracking.m` 会依次执行以下步骤：

1. 读取默认配置。
2. 覆盖用户可编辑参数。
3. 同步并校验配置。
4. 运行主案例。
5. 运行对比实验。
6. 运行 Monte Carlo 统计仿真。
7. 绘制主案例与非线性观测图。
8. 输出命令行摘要。
9. 若开启导出，则写入 `outputs/` 目录。

### 3. 可调参数位置

主控脚本中专门保留了：

```matlab
% -------------------- User Editable Parameters --------------------
...
% ----------------------------------------------------------------
```

该区域用于集中调整：

- 随机种子
- 采样周期 `dt`
- 仿真点数 `numSteps`
- 主案例噪声
- 模型失配噪声
- 雷达量测噪声
- `CV` / `CA` 滤波器初值
- Monte Carlo 次数
- 导出开关

## 三、GUI 运行方式

### 1. GUI 启动

```matlab
app = run_kf_tracking_gui();
```

对应入口：[`../run_kf_tracking_gui.m`](../run_kf_tracking_gui.m)

### 2. GUI 功能

GUI 主要提供以下能力：

- 选择主案例真值模型（`CV` / `CA`）
- 调整主案例与失配案例噪声参数
- 调整雷达噪声参数
- 调整 Monte Carlo 次数
- 运行主案例
- 运行完整分析
- 导出结果
- 查看四幅图表与结果摘要

### 3. GUI 源码与 `.mlapp`

- GUI 导出源码类：[`../Task9KalmanTrackingApp_exported.m`](../Task9KalmanTrackingApp_exported.m)
- GUI 交付文件：[`../run_kf_tracking_gui.mlapp`](../run_kf_tracking_gui.mlapp)

## 四、`.mlapp` 打包方式

### 1. 打包命令

```matlab
mlappPath = build_task9_mlapp();
```

对应脚本：[`../build_task9_mlapp.m`](../build_task9_mlapp.m)

### 2. 作用说明

该脚本会：

- 读取 `Task9KalmanTrackingApp_exported.m`
- 构造 App Designer 所需的 `.mlapp`
- 优先输出到项目根目录
- 若项目目录不可写，则自动回退到临时目录

## 五、输出目录说明

### 1. 当前输出目录

默认输出目录：

```text
../outputs/
```

若启用时间戳归档，还会生成：

```text
../outputs/run_YYYYMMDD_HHMMSS/
```

### 2. 主要输出文件

| 文件 | 作用 |
| --- | --- |
| [`../outputs/summary.txt`](../outputs/summary.txt) | 文本摘要，适合快速查看主要指标 |
| [`../outputs/summary.mat`](../outputs/summary.mat) | 完整结构化结果，适合 MATLAB 二次分析 |
| [`../outputs/experiment_metrics.csv`](../outputs/experiment_metrics.csv) | 主要实验场景指标汇总表 |
| [`../outputs/monte_carlo_rmse.csv`](../outputs/monte_carlo_rmse.csv) | Monte Carlo 各轮 RMSE 明细 |
| `*.png` | 可直接插入报告的静态图 |
| `*.fig` | MATLAB 原生图窗文件，便于后续修改 |

### 3. 当前代表性结果文件

- [主案例线性跟踪结果图](../outputs/07_Main_linear_tracking_result.png)
- [主案例误差诊断图](../outputs/08_Main_linear_error_diagnostics.png)
- [非线性观测结果总览图](../outputs/09_Nonlinear_observation_summary.png)
- [EKF 诊断图](../outputs/10_EKF_diagnostics.png)

## 六、推荐查看顺序

若只想快速判断项目当前结果，推荐按以下顺序查看：

1. [`../outputs/summary.txt`](../outputs/summary.txt)
2. [`../outputs/07_Main_linear_tracking_result.png`](../outputs/07_Main_linear_tracking_result.png)
3. [`../outputs/09_Nonlinear_observation_summary.png`](../outputs/09_Nonlinear_observation_summary.png)
4. [`../outputs/10_EKF_diagnostics.png`](../outputs/10_EKF_diagnostics.png)
5. [`../outputs/experiment_metrics.csv`](../outputs/experiment_metrics.csv)

## 七、当前结果摘要

根据当前 [`../outputs/summary.txt`](../outputs/summary.txt)，可直接得到以下结论：

- 主案例 `CV-KF` 位置 `RMSE = 3.5091 m`
- 主案例 `CV-KF` 速度 `RMSE = 1.0561 m/s`
- 主案例符合 `RMSE <= 2σ_R` 的指标要求
- 模型失配实验中 `CV-KF` 明显劣于 `CA-KF`
- 非线性观测实验中 `EKF` 略优于投影近似 `CV-KF`
- Monte Carlo 共运行 `50` 次，`EKF divergence count = 0`
