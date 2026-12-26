# 3d Simscape 六轴模型与独立模型交叉验证

命令（cwd `03_六轴\simscape`）：`matlab -batch build_arm6`，然后 `matlab -batch verify_arm6`。最终两者退出码均为 0，结果在 `results_3d.txt`、`validation_3d.png`、`validation_3d_data.mat`。

## 模型 `arm6.slx`（由 `build_arm6.m` 生成）

- 开链六关节（SPEC 第 9 节：平行四边形连杆不进主模型；曲柄 0.035 kg、连杆 0.079 kg 未计入；v1 连杆 0.112 kg）。2026-10-30 外观升级 v2 后按新 STEP 和质量重建并重跑（build_arm6、verify_arm6 退出码 0）。
- **SPEC v3.0（关节直驱）+ 最终零件（v6 一体化关节模组）重建并重跑**（build_arm6、verify_arm6 退出码 0）：没有连杆；M3 计入 b2，M5 计入 b4。A：最大相对误差 5.6e-11 %，|τ| < 1e-6 项绝对误差 1.5e-13 N·m，TCP 6.0e-14 m；B：E0 = 16.67 J，5 s 漂移 2.8e-8。均在判据内（0.1 %、1e-9 m、1e-5）。（v3.0 外露电机版 v5：4.7e-12 %、4.8e-9。）下表为 v2 结果。
- 每个关节：平移 Rigid Transform → 只含旋转的 Rigid Transform（把 J 轴转到旋转副的 Z 轴；Y 轴用 Rx(−90°)，X 轴用 Ry(+90°)）→ Revolute Joint → 反向旋转。所以零位时刚体系与世界系对齐，和 `fk_6r` 的定义一致。
- 几何：`cad/*.STEP`（File Solid，`UnitType = FromFile`）。惯量为 `Custom`，逐个零件从 `cad/massprops_parts.csv` 读取；Simscape 的惯性积取 −SW 值（3b 中已由曲柄主轴独立验证符号）。
- 负载：0.5 kg 点质量（模型工作区变量 `m_p`），挂在 TCP 坐标系上。重力 [0 −9.81 0]。求解器 ode15s，RelTol 1e-10、AbsTol 1e-12、MaxStep 5e-4（与阶段 1 相同）。

## 验证（判据沿用阶段 1，未放宽）

| 项 | 内容 | 结果 | 判据 |
|---|---|---|---|
| A | 5 个姿态 × 负载 0 / 0.5 kg：用给定运动保持姿态，比较 Simscape 计算力矩与自写 RNE（同一套 SW 惯量） | 最大相对误差 4.2e-13 %；\|τ\| < 1e-6 N·m 的项按绝对误差报告，3.1e-15 N·m（v2 零件；v1 为 4.2e-13 %、2.8e-15） | < 0.1 % |
| A | 同时比较 TCP 位置（Transform Sensor）与 `fk_6r` | 6.5e-16 m | < 1e-9 m |
| B | 自由运动 5 s，无驱动、无阻尼：q0 = [20 40 −80 30 50 0]°，负载 0.5 kg；势能零点在桌面 Y = 0，分母 \|E0\| = 17.59 J（v1 为 18.44 J） | 最大能量相对漂移 1.4e-8（v1 为 3.0e-8） | < 1e-5 |
| C | B 的前 1 s 与独立的 ode113 + 自写 RNE 正向动力学比较 | \|Δq\| ≤ 1.1e-8 rad，\|Δq̇\| ≤ 1.9e-7 rad/s | 只报告（与阶段 1 相同） |

## 失败记录

- 第 1 次 build：结构体数组初始化字段与 `joint()` 返回值不一致。日志 `build_arm6_run_fail1_struct.txt`已修正初始化。
- 第 1 次 verify：负载为 0 时 A 已完全一致（≈1e-13 %）；负载 0.5 kg 时误差 76 %，B 漂移 3.1。原因：`Inertia` 块的 PointMass 类型不使用 `CenterOfMass` 参数，负载实际落在腕心 W 而不是 TCP（对零位 J2 力矩的增量正好是 0.5·9.81·0.47 = 2.305 N·m，与 Simscape 一致）。修改：负载改挂在 TCP 偏置坐标系上。失败输出 `verify_arm6_run_fail1_pointmass.txt`、`results_3d_fail1_pointmass.txt`（已在 2026-11-01 清理中删除，可从提交 48dec98 恢复）。
- 重建时的 shadowing 警告：`which -all arm6` 只返回本目录的 `arm6.slx`（`which_arm6.txt`），是重建同名模型引起的。

## Mechanics Explorer 截图（2026-10-31）

![Mechanics Explorer](mechanics_explorer_Yup.png)

- 真实 MATLAB R2024b 窗口截图（computer-use，用户允许操作 MATLAB）。模型由 `preview_arm6.m` 打开：先确认 `results_3d.txt` 为 PASS，再用验证 B 的初始姿态 q0 = [20 40 −80 30 50 0]°、m_p = 0.5 kg 更新模型（不保存 arm6.slx）。
- 视图：View convention = **Y up (XY Front)**（模型重力 [0 −9.81 0]，画面中重力向下），Standard Views → Isometric View，Fit to View；时间 0。
- 截图工具返回的是 JPEG 帧，原样保存为 `mechanics_explorer_Yup_source.jpg`；`convert_explorer_shot.m` 只做格式转换生成 PNG，imfinfo 核对为 png 1389×868、24 位，且像素与解码后的 JPEG 完全相同（`logs/convert_explorer_shot_console.txt`，退出码 0）。
- 这是 Simscape 模型在初始姿态的显示，不是仿真结果曲线；动力学验收数值见上文 A/B。

## 未做

- 闭环平行四边形的 Simscape 附加模型未做。

## v7（M6 内孔加深）重跑（2026-10-31）

`build_arm6`、`verify_arm6` 退出码 0：
- A：最大相对误差 5.6e-11 %，|τ| < 1e-6 项绝对误差 1.5e-13 N·m，TCP 6.0e-14 m。
- B：E0 = 16.60 J（分母 |E0|），最大漂移 3.16e-8（限值 1e-5）。
- C：与 ode113 + 自写 RNE 的差 ≤ 6.0e-9 rad。
- 结论：3D_VALIDATION=PASS。