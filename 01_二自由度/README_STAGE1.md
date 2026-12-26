# 阶段1：二自由度竖直平面臂建模与动力学验证

所有工作只在本地。未安装软件、未修改系统设置、未推送仓库。
根目录的Git基线提交为 `cf12c82`，保存迁移前完整单摆。本轮用户批准统一SW惯量，A/B/C全部真实运行通过；交付包含真实软件截图，完成审计后提交本地Git。

## 已完成并真实运行

- 原单摆文件全部移入 `../00_单摆验证/`，修正README路径；SW宏与MATLAB脚本在新目录重跑通过，批处理退出码0。
- 根 `../AGENTS.md` 保存环境、历史问题和严禁放宽阈值规则。
- `ArmParts.bas` / `ArmParts.swb` 从本机中文6061材料库生成 `upper_arm`、`forearm`、`base`，各有SLDPRT和STEP；读回密度2700；质量、质心和完整惯量矩阵汇总在 `massprops_table.csv`。
- `arm.SLDASM` 含固定底座和四个配合：两个同轴、两个重合，旋转不锁定。实际配合求解把q1/q2转至30°/−45°，保存成功；原始变换见 `cad_motion_check.txt`。普通UI拖动只改变选择或产生不明显姿态，未把它宣称为完整拖动验收；推荐后续用户在移动/旋转零部件工具中检查交互。
- `kinematics/` 中有FK、肘上/肘下IK、rigidBodyTree及1000点校核；数据和 `workspace.png` 已生成。
- `arm2.slx` 是脚本生成的Simscape模型。File Solid使用STEP几何显示，Custom质量、完整质心和惯量从 `massprops_table.csv` 脚本读取；末端点质量参数 `m_p`，默认0.3kg。没有控制器。
- A：5个姿态×2个负载×2个关节全部真实运行，最大相对误差 **8.49147528772e-14%**，小于原阈值0.1%，也低于用户预期的1e-6%。
- B：q=(30°,−45°)、零初速度、零驱动力矩/阻尼、m_p=0.3kg，真实运行5s/11792点。最大相对能量漂移 **5.63312739331643e-8**，通过原阈值1e-5。
- C：独立 `ode113` 使用同一套SW参数和拉格朗日方程。小幅q0=(−85°,0°)比较5s，最大关节角差1.42677154813e-11rad；大幅q0=(30°,−45°)只比较前1s，最大角差3.02324099088e-9rad。角速度差和原始曲线也保留。双摆大幅运动可有混沌敏感性，不把未经检验的单条轨迹说成已证明混沌。

## 原STEP派生惯量版本：保留的失败证据

上一轮B漂移为0.000300905028192784，超出1e-5，当时严格停止，没有放宽阈值。该轮A最大误差0.0101978967865%。
`validation_STEP_inertia/` 保存旧A/B MAT数据、PNG图、旧报告/诊断、原SLX及源码、CSV与STEP。`manifest.json`记载移动/复制方式和20项SHA256。旧报告保留B_PASS=0，新报告单独保存，未覆盖失败证据。
本轮经用户批准更改物理参数来源后，才重新执行A/B/C。绘图均使用实际Simscape与独立ODE数据，截图必须来自真实软件窗口。

当前数据/图：`validation_A_data.mat`、`validation_A_gravity.png`、`validation_B_data.mat`、`validation_B_energy.png`、`validation_C_small_data.mat`、`validation_C_small.png`、`validation_C_large_data.mat`、`validation_C_large.png`。B的势能零点仍固定在肩关节Y=0，相对漂移分母仍为abs(E0)，未改变分母或求解器来改善数值。
API/编译错误与正式验收失败分别记录在 `LOG.md` 及各进程输出中；完整阶段摘要也记入根LOG。

## 发现：必须统一积分模型和能量评估模型

File Solid由STEP自动计算的质量相关系数与SW相差约1e-4：无负载静态反推 `m2*c2` 相对差9.1095e-5、肩部重力系数相对差8.50977e-5；加入负载后绝对偏差保持，两个系数的比例差异也不同。**可能原因是几何离散化，但尚未证实**，不把该推测写成软件已确认的缺陷。
旧Simscape模型按STEP派生的物理参数积分，守恒的是其自身机械能；再用不同的SW参数计算轨迹能量，会在动能/势能交换时产生约1e-4量级的评估波动。该能量函数不同于积分模型能量，因此旧3e-4不能直接被称为积分器能量漂移。
本轮保持原求解器 `ode15s`、RelTol=1e-10、AbsTol=1e-12、MaxStep=0.0005s，改为SW参数一致后B降至5.633e-8，支持“评估参数不一致”为旧失败主因的诊断。仍严格使用1e-5验收阈值。

`read_sw_inertia.m`直接读取CSV的质量、全部三维质心和3×3质心惯量，检查对称和正定；`arm2_load_inertia.m`在每次仿真的InitFcn重新加载。块参数是 `sw_upper.mass/com/moments/products` 和 `sw_forearm...` 表达式，无手抄数值。`custom_inertia_audit.txt`逐项核验块内解析值与CSV一致。
Simscape的Products of Inertia输入顺序为 `[Iyz Izx Ixy]`，使用负积分约定；SolidWorks输出为正积分约定，转换为 `-[SW_Iyz SW_Izx SW_Ixy]`。对角惯量按 `[SW_Ixx SW_Iyy SW_Izz]`，均绕质心、轴平行零件坐标，单位kg*m²；质心单位m、质量kg。[MathWorks官方约定与SolidWorks示例](https://www.mathworks.com/help/sm/ug/specify-custom-inertia.html)。

## 截图与交付审计

`arm_assembly.png`来自SolidWorks真实装配窗口；`arm_assembly_source.jpg`保留工具返回的原始JPEG帧，PNG仅作编码转换，没有改动画面。
`mechanics_explorer.png`已从真实MATLAB R2024b的Mechanics Explorer取得，原始帧保存在 `mechanics_explorer_source.jpg`；画面为t=0的等轴测视图，包含模型树、两STEP连杆、孔和负载标记。PNG仅做格式编码转换，没有重绘或合成。
Explorer实际停靠在MATLAB桌面，先前因面板高度压缩成细条而难以找到。复现截图：运行 `preview_mechanics`，在MATLAB双击“Mechanics Explorers”面板标题将其展开，选择上方MECHANICS EXPLORERS工具条→View→Standard Views→Isometric View，回放定位0，再Fit to View。
`preview_mechanics.m`含PASS前置检查。显示开关和模型工作区的预览操作可能使桌面模型标题出现星号；预览未覆盖保存的正式SLX及验证MAT数据。
最终 `delivery_audit_stage1.txt`校验保存模型的CSV参数、独立重算B能量、A/B/C数据、归档20项SHA256和两张真实PNG，完整结果以 `DELIVERY_AUDIT=PASS`为准。

## 运行命令

以下命令会重新生成对应当前输出；归档中的STEP派生结果不受影响。

```powershell
Set-Location -LiteralPath 'C:\Users\HJK\Desktop\机器人期末作业\01_二自由度'
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_cad.ps1 -Mode parts
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_cad.ps1 -Mode assembly
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_cad.ps1 -Mode pose
& 'C:\MATLAB\MATLAB2024b\bin\matlab.exe' -batch "addpath('kinematics'); verify_kinematics"
& 'C:\MATLAB\MATLAB2024b\bin\matlab.exe' -batch build_arm2
& 'C:\MATLAB\MATLAB2024b\bin\matlab.exe' -batch verify_dynamics -logfile dynamics_rerun.txt
& 'C:\MATLAB\MATLAB2024b\bin\matlab.exe' -desktop -r preview_mechanics
& 'C:\MATLAB\MATLAB2024b\bin\matlab.exe' -batch audit_stage1
```

`verify_dynamics`会从A开始重验，遇到A/B失败立即抛出Stage1:AcceptanceStop，不继续下一项。不会通过脚本自动改阈值。

参考：[SolidWorks AddMate5](https://help.solidworks.com/2025/English/api/sldworksapi/SolidWorks.Interop.sldworks~SolidWorks.Interop.sldworks.IAssemblyDoc~AddMate5.html)、[MathWorks setFixedTransform](https://www.mathworks.com/help/robotics/ref/rigidbodyjoint.setfixedtransform.html)、[File Solid](https://www.mathworks.com/help/sm/ref/filesolid.html)。实际枚举与可调用方法还通过本机R2024b/SW2025接口核对。
