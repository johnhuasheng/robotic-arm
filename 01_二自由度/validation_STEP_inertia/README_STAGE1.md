# 阶段1状态：验证B失败后按要求停止

所有工作只在本地。未安装软件、未修改系统设置、未推送仓库。
根目录的Git基线提交为 `cf12c82`，保存迁移前完整单摆。当前目录整理及阶段1工作保留为未提交修改。

## 已完成并真实运行

- 原单摆文件全部移入 `../00_单摆验证/`，修正README路径；SW宏与MATLAB脚本在新目录重跑通过，批处理退出码0。
- 根 `../AGENTS.md` 保存环境、历史问题和严禁放宽阈值规则。
- `ArmParts.bas` / `ArmParts.swb` 从本机中文6061材料库生成 `upper_arm`、`forearm`、`base`，各有SLDPRT和STEP；读回密度2700；质量、质心和完整惯量矩阵汇总在 `massprops_table.csv`。
- `arm.SLDASM` 含固定底座和四个配合：两个同轴、两个重合，旋转不锁定。实际配合求解把q1/q2转至30°/−45°，保存成功；原始变换见 `cad_motion_check.txt`。普通UI拖动只改变选择或产生不明显姿态，未把它宣称为完整拖动验收；推荐后续用户在移动/旋转零部件工具中检查交互。
- `kinematics/` 中有FK、肘上/肘下IK、rigidBodyTree及1000点校核；数据和 `workspace.png` 已生成。
- `arm2.slx` 是脚本生成的Simscape模型，STEP几何自动算惯量、密度2700、末端点质量参数 `m_p`。没有控制器。默认m_p=0.3kg。
- A：5个姿态×2个负载×2个关节全部真实运行，最大相对误差0.0101978967865%，达到小于0.1%要求。
- B：q=(30°,−45°)、零初速度、零驱动力矩/阻尼、m_p=0.3kg，真实运行5s/12122点。按独立SW参数拉格朗日方程计算，最大相对能量漂移0.000300905028192784，**未达到1e-5**。

## 严格停止点

验证B不通过后未运行C，也未继续制作 `arm_assembly.png` 或 Mechanics Explorer 截图。`results_stage1.txt`明确保留 B_PASS=0，脚本以退出码1结束。
两种截图是待完成项；不是用人工重绘图片代替实际软件截图。
`arm_ode.m` 已写好，但C对照尚未实际运行，不能作为验证通过。

数据、误差图：`validation_A_data.mat`、`validation_A_gravity.png`、`validation_B_data.mat`、`validation_B_energy.png`。B的势能零点固定在肩关节Y=0，相对漂移分母为abs(E0)，未作平移或改分母来改善数值。
API/编译错误与正式验收失败分别记录在 `LOG.md` 及各进程输出中；完整阶段摘要也记入根LOG。

## 原因和建议（等待用户确认）

静态验证也存在约1e-4量级的物理系数差异，说明问题可能包含STEP导入后计算的质量/质心/惯量与SolidWorks实测值不完全一致。该证据不足以把全部能量误差都归因于CAD导入；仍需核查File Solid的派生值并排除积分误差。
建议保持原阈值，先逐项读回File Solid派生质量、质心和惯量对照SW，再决定修正导出/导入参数还是积分设置。
另一条需明确批准的路径：File Solid继续显示STEP几何，但其Custom惯量明确使用SW质量属性，使Simscape和独立方程采用同一物理参数，再按原阈值重验A/B/C。

## 运行命令

以下命令会重新生成对应输出。验收失败后当前处于等待确认状态，未执行后续重跑。

```powershell
Set-Location -LiteralPath 'C:\Users\HJK\Desktop\机器人期末作业\01_二自由度'
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_cad.ps1 -Mode parts
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_cad.ps1 -Mode assembly
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_cad.ps1 -Mode pose
& 'C:\MATLAB\MATLAB2024b\bin\matlab.exe' -batch "addpath('kinematics'); verify_kinematics"
& 'C:\MATLAB\MATLAB2024b\bin\matlab.exe' -batch build_arm2
& 'C:\MATLAB\MATLAB2024b\bin\matlab.exe' -batch verify_dynamics -logfile dynamics_rerun.txt
```

`verify_dynamics`会从A开始重验，遇到A/B失败立即抛出Stage1:AcceptanceStop，不继续下一项。不会通过脚本自动改阈值。

参考：[SolidWorks AddMate5](https://help.solidworks.com/2025/English/api/sldworksapi/SolidWorks.Interop.sldworks~SolidWorks.Interop.sldworks.IAssemblyDoc~AddMate5.html)、[MathWorks setFixedTransform](https://www.mathworks.com/help/robotics/ref/rigidbodyjoint.setfixedtransform.html)、[File Solid](https://www.mathworks.com/help/sm/ref/filesolid.html)。实际枚举与可调用方法还通过本机R2024b/SW2025接口核对。
