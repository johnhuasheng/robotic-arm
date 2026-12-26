# 03_六轴：六轴桌面机械臂（SPEC v3.0，CAD v7）

最终版的设计、CAD、仿真和控制。所有数值都来自真实运行，命令、退出码和失败经过记录在 [LOG.md](LOG.md)，进度和待决事项在 [晨间检查清单.md](晨间检查清单.md)。

## 先看这些（交付物）

| 内容 | 位置 |
|---|---|
| 设计规格（运动学、限位、负载、结构） | [参考/SPEC_3a.md](参考/SPEC_3a.md) |
| 3a 运动学验收 | [kinematics/3a_report.md](kinematics/3a_report.md) |
| 3b/3c 零件、装配、干涉、软限位、S3、驱动需求、工程图 | [cad/3b_3c_report.md](cad/3b_3c_report.md) |
| 3d Simscape 动力学验证 | [simscape/3d_report.md](simscape/3d_report.md) |
| 3e 轨迹、五种控制器、电机校核 | [control/3e_report.md](control/3e_report.md) |
| M6 选型 | [kinematics/m6_report.md](kinematics/m6_report.md) |
| 总装配体（SolidWorks） | `cad/robot6.SLDASM`（14 个零件 `cad/*.SLDPRT`，每个零件另有 `.STEP`） |
| 工程图（GB，PDF + SLDDRW） | `cad/drawings/`：R6-00 总装图、R6-05 大臂、R6-09 小臂、R6-13 工具法兰 |
| SolidWorks 视图和剖视 | `cad/views/` |
| 照片级渲染、爆炸图、抓放动画 | `cad/render/final/` |
| Mechanics Explorer 截图 | `simscape/mechanics_explorer_Yup.png` |
| 控制误差曲线 | `control/tcp_error_3e*.png`、`control/mhat_3e4.png` |
| **抓放演示（电机驱动、夹爪张合、三物体叠放，3D 动画）** | 在 MATLAB 中 `cd 03_六轴\control` 后运行 `demo_pickplace`（约 2 分钟）；Explorer 中视图改为 Y up (XY Front)、Isometric、Fit to View；关键帧在 `control/demo_frames/` |
| **交互式 3D 网页（部件树、关节拖动、末端拖拽逆解、工作空间、剖切、残影、爆炸/平铺、任务回放）** | 在线：https://claude.ai/artifact/E9ypZgb7W4fqa2NiA54Kzv（私有，需在页面 Share 中分享）；本地：双击 `web/六轴机械臂实验台.html`（three.js 从 jsDelivr 载入，需要联网） |

## 文件夹

| 文件夹 | 内容 |
|---|---|
| `参考/` | SPEC（当前 v3.0）、骨架参考图、参考模型只读分析（`参考模型分析/`）、SPEC 历史版本 |
| `kinematics/` | 运动学和动力学：`fk_6r`、`ik_6r`、`rne_6r`，以及质量模型、3a 验收（`run_3a`）、3b 驱动复算（`run_3b_dynamics`）、软限位和 S3 自碰撞（`soft_limit_6r`、`selfcol_*`）、M6 选型（`m6_sizing`、`m6_candidates`）；数值结果在 `results/` |
| `cad/` | SolidWorks API 建模源码（`Prim.cs`、`Robot6.cs` 零件，`Asm6.cs` 装配/检查/扫描，`Draw6.cs` 工程图）；入口是 `run_cad.ps1 -Mode parts\|assembly\|check\|checklist\|bodyscan\|section\|glb\|drawing`。另有零件、装配、质量属性 `massprops_parts.csv`、干涉和扫描结果 `interference_*.csv`、`bodyscan_*.csv` |
| `cad/render/` | Blender 渲染和动画脚本，GLB 输入（`glb/`），成品（`final/`） |
| `simscape/` | Simscape Multibody 模型 `arm6.slx`（由 `build_arm6.m` 生成；不带电机，只用于动力学验证中的无驱动自由摆动），验证 `verify_arm6.m`，截图预览 `preview_arm6.m`。带电机的抓放演示在 `control/` |
| `control/` | 任务轨迹 `task_traj_6r`、`ref_6r`（含笛卡尔直线选项），控制器 `ctrl6`、`ctrl6x`，闭环模型 `arm6_ctrl.slx`、`arm6_ctrl4.slx`，运行脚本 `run_3e`、`run_3e4`、`run_3e5`；抓放演示 `arm6_demo.slx`（`build_demo_model` 生成，任务 `demo_task`、夹爪 `demo_grip`，`demo_pickplace` 运行；可动夹爪零件在 `cad/demo_gripper/`） |
| `web/` | 交互式网页：`index.html`（发布版）、`六轴机械臂实验台.html`（本地版，`make_local.ps1` 生成）、`assets/`（23 个零件的 GLB 及其脚本封装、`robot_data.js`）、`export_web_data.m`（从 Simscape 演示导出数据）、`export_workspace.m`（竖直抓取工作空间和逆解核对样本） |
| `*/logs/` | 各次运行的控制台输出（`*_console.txt` 等），按所属文件夹存放 |

## 重跑

- **全链重跑：**
  - CAD：`cad/rerun_v7_cad.ps1`（零件 → 装配 → 干涉 → 剖视 → 软限位），用 `powershell.exe` 5.1 运行；
  - S3 扫描：`cad/rerun_v7_scan.ps1`，约 1 小时；
  - MATLAB：`rerun_v7_matlab.ps1`（3b → 3d → 3e → M6）。
  - 每一步遇到失败就停下，状态写在 `*_status.txt`。
- **单步运行：** 在对应文件夹里执行 `matlab -batch <脚本名>`。
- **前提：**
  - SolidWorks 中不能有 robot6 或零件的未保存修改，否则重建会拒绝执行；
  - MATLAB R2024b 需要 Simscape Multibody。

## 版本说明

- 当前 CAD 为 v7：在 v6 一体化关节模组外观的基础上，为选定的 M6 把腕壳内孔加深，外形不变。
- 2026-11-01 已清理旧版本的失败记录、试建产物和中间文件，需要时可从 git 提交 `48dec98` 恢复。
- `cad/工程图2.SLDDRW`、`cad/工程图3.SLDDRW`、`零件11.SLDPRT`、`零件326.SLDPRT` 是用户自己的文件，不属于本项目的生成物。
