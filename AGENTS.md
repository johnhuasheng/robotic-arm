# 本地机器人建模和验证工作规则

## 环境

- Windows 11，Asia/Shanghai。
- SolidWorks 2025 SP05 简体中文，API revision 33.5.0。
- SolidWorks 安装：`C:\SW2025\SW\SOLIDWORKS`。
- MATLAB R2024b：`C:\MATLAB\MATLAB2024b\bin\matlab.exe`；使用 `-batch`。
- 已确认 Simulink、Simscape、Simscape Multibody；Robotics System Toolbox 每次以实际实例化及许可核查为准。
- Git：`C:\Git\cmd\git.exe`。只在本地提交，不推送、不发布。

## 文件与操作边界

- `00_单摆验证/`：上一阶段所有源代码、CAD、仿真、日志和备份；允许为迁移后的重跑修正路径，并记录修改。
- `01_二自由度/`：本阶段全部源代码、CAD、装配、数据、图片、诊断文件；运动学放 `kinematics/`。
- 根目录只放 Git 元数据、`.gitignore`、本规则和总 `LOG.md`。
- 不安装软件，不修改系统设置。若需要用户手工操作，停下来给出具体步骤。
- 每个运行命令、报错、修复和输出位置写入 LOG.md；原始诊断与失败结果保留。
- 所有数值来自真实运行；仅生成脚本不代表运行成功；以进程退出码和实际产物共同判断。
- **禁止自行放宽验收阈值。任何正式验收不达标立即停下，报告原因与建议，等用户确认后再继续。**
- 阶段1阈值：重力力矩相对误差 <0.1%；5s能量相对漂移 <1e-5。接近零的理论量不伪造相对误差，另报绝对误差。
- 保存前保护现有用户修改；生成物重跑覆盖前保留上一轮结果或依靠已提交基线恢复。
- 不擅自重启或关闭软件中的用户文档；只可关闭已确认没有未保存修改的本项目生成文档。
- 不得把理论或ODE数据伪装为Simscape结果；截图必须来自真实软件窗口。

## 上一轮实际遇到的坑和处理

1. 普通 PowerShell COM 访问 `Visible` 报 `0x8002802B TYPE_E_ELEMENTNOTFOUND`。用安装附带的 `SolidWorks.Interop.sldworks.dll` 与 `SolidWorks.Interop.swconst.dll` 编译强类型 C#，经 `ISldWorks` 调用，已实际成功。
2. Windows PowerShell 5.1 按本地编码解析无 BOM 的中文 UTF-8 `.ps1`，会造成字符串未终止。含中文脚本保存 UTF-8 BOM；或只用ASCII脚本。PowerShell7 .NET不支持旧 `Marshal.GetActiveObject`，强类型COM辅助脚本应显式用 `powershell.exe`（5.1）。
3. `swDefaultTemplatePart` 的实际枚举值为 **8**，不是1。模板 `C:\ProgramData\SOLIDWORKS\SOLIDWORKS 2025\templates\gb_part.prtdot`。优先反射枚举，避免猜值。
4. 不按中文/英文基准面名称选择：遍历 `RefPlane`，检查变换矩阵法向和位置。选择XY面后检查草图坐标轴与模型XYZ一致。
5. `ISketch` 没有 `GetFeature()`。遍历 `ProfileFeature` 获取草图特征并选择，再调用拉伸。
6. 旧 `IMassProperty` 没有 `Accuracy` 属性，也没有 `SetAccuracy`。不要调用虚构方法；用实际接口读取属性并解析核对。
7. 旧 `.swb` 中 `MathUtility.CreatePoint(Array(...))` 的SAFEARRAY传递产生错误坐标；尝试Double数组也未解决。最终用 `CreateCornerRectangle` 和明确标量参数建圆，避免该路径。
8. API长度单位是米：240mm写0.240。`FeatureExtrusion2` 的中面枚举为6；10mm厚用0.010，边界Z=±0.005。
9. 中文材料名是 `6061 合金`。遍历 `GetMaterialDatabases()` 并读XML，定位6061且密度2700条目，再设置并读回材料名和 `IMassProperty.Density`；失败必须明确报告。
10. `RunMacro2` 只能保证宏执行入口，返回True/error0不代表宏内部成功。宏要写出错误哨兵，外部调用器检查哨兵及真实输出。可提供 `.bas`，同步为 `.swb` 后外部运行；本机已成功。
11. `GetMomentOfInertia(0)` 为质心惯量，(1)为输出坐标原点；设置 `UseSystemUnits=True`。原始数组顺序 `[Lxx,Lxy,Lxz,Lyx,Lyy,Lyz,Lzx,Lzy,Lzz]`，单位kg*m²；质心单位m、质量kg。
12. 新文档SaveAs覆盖仍打开的同名SLDPRT曾失败（errors1）。重跑前只在 `GetSaveFlag=False` 时关闭同名生成文档。`OpenDoc6` warnings128是AlreadyOpen。
13. `Get-FileHash` 读取SolidWorks占用文件曾失败；用允许 `FileShare.ReadWrite` 的只读FileStream求哈希，不修改文件。
14. VBA `Print #` 与PowerShell5.1追加可能把CP936写进UTF-8日志。日志使用UTF-8 BOM；宏日志尽量ASCII；材料报告按CP936读取后转UTF-8。旧混合日志曾逐行严格UTF-8解析，失败再回退CP936。
15. Simscape R2024b File Solid：`InertiaType='CalculateFromGeometry'`，指定密度的内部枚举 **`BasedOnType='Density'`**，不是 `CustomDensity`；`UnitType='FromFile'` 使用STEP长度单位。
16. 关节先读取B/F端口句柄，再开启q/dq/t感测并用新增句柄定位信号。不要猜传感端口编号。通过本机 `DialogParameters` 确认参数。
17. 旧单摆用世界到关节的−90° Z刚性旋转，使q=0为下垂；**本阶段q1相对+X，不能沿用此零点旋转**。
18. 单摆真实周期比小角度理论多0.04922%；5°有限幅值理论可解释大部分差异。STEP计算的动力学与独立ODE还有微小残差；**本阶段阈值更严格，不能因其很小便放宽阈值**。
19. 旧单摆额外设定的1e-5rad全曲线判据未通过，后来改为振幅1%补充判据；该历史保留。此次用户明确禁止改阈值，该做法不得复用。
20. `new_system('pendulum')` 重跑可能提示shadowing；`which -all pendulum`已确认仅本项目SLX。不能假定同名警告无害，应核查路径。
21. 退出MATLAB前关闭自己创建的模型；检查批处理实际退出码。可迁移脚本使用 `mfilename('fullpath')` 或 `$PSScriptRoot` 定位，README中的绝对示例命令也需更新。
22. Mechanics Explorer可能停靠在MATLAB桌面内且高度压缩成细条，窗口列表不出现独立Explorer。先查看MATLAB主窗口，双击Mechanics Explorers面板标题展开；在其工具栏View→Standard Views→Isometric View，回放定位0后Fit to View。不能把找不到独立窗口误判为未打开。
23. 截图工具返回JPEG帧时，不能仅改扩展名当PNG；保留source.jpg，以无内容修改的格式编码转换生成PNG，并用imfinfo核验。原STEP归档manifest带UTF8 BOM时，MATLAB jsondecode前只在内存去BOM，不改原证据；Java SHA256数组更新使用明确三参数重载，空文件使用空摘要。

## 阶段2及显示约定

- 竖直XY运动平面、重力−Y的所有Explorer截图/动画，统一使用 **View convention = Y up (XY Front)**，令重力在画面中向下；不能沿用Z up (XY Top)。
- 阶段2全部文件放`02_控制/`，复用01的模型、STEP、CSV和动力学函数，只读访问。用户仅允许将01的Mechanics Explorer截图对改成Y-up；旧图备份至02，01其余受版本管理文件做哈希核验。
- 路径A=(0.30,0.05)m到B=(0.15,0.25)m，五次时间缩放2s、保持1s；始终负q2肘上分支，检查奇异性与FK回代<1e-9m。
- 两控制器共用按名义mp=0.3kg、起点M对角近似、wn=12rad/s、zeta=1设计的固定PD增益；C2仅在PD上加G(q,mp_nom)，不加入逆动力学/加速度前馈。实际负载独立设0/0.3/0.6kg，不随实际负载重设补偿参数或增益。
- 不加饱和，记录真实关节峰值力矩。预期趋势是分析检查，不得为符合预期调参或替换结果。末端RMS采用运动段时间加权积分，保持段终值明确指t=3s。
- Simulink矩阵信号To Workspace默认可能存成C×1×N；按时间维转为N×C后才评估，不能把解码错误当作物理误差。旧Mechanics Explorer的smwritevideo存在异步落盘/折叠面板细条画面问题；使用独立候选文件并完整解码，还须实际检查全程取景，不能仅凭文件存在或解码成功宣称视觉通过。

## 阶段1坐标、动力学和截图

XY竖直平面；重力 `[0 -9.81 0] m/s²`；关节轴均平行Z。q1是大臂相对+X的角，q2是小臂相对大臂的角，逆时针为正。
大小臂均以近端孔中面为局部原点，沿+X；大臂孔距0.25m、总长0.29m，小臂孔距0.20m、总长0.24m。小臂局部中面相对大臂+Z偏移0.010m，两臂相邻表面接触但无体积干涉。
装配仅展示，以同轴+重合配合保留两个转动自由度。仿真用各STEP的File Solid；负载为末端孔处可设点质量 `m_p`。
动力学必须独立写出M、C、G、V并明确能量零点与相对漂移分母。验证A固定5姿态、m_p=0和0.3。B/C默认m_p=0.3kg，报告中写清。
computer-use截图遵循其技能；优先使用SW API建模/配合以及MATLAB脚本，UI负责真实窗口截图和必须的界面操作。

## 用户批准的阶段1惯量统一方案

用户已明确批准：File Solid保留STEP几何用于显示，`InertiaType='Custom'`；质量、完整质心、惯量矩阵从`01_二自由度/massprops_table.csv`脚本读取，不手抄。SolidWorks惯性积按非取负定义，Simscape传入向量应为`-[SW_Iyz SW_Izx SW_Ixy]`，单位kg*m²，绕质心且轴平行零件参考轴。
`read_sw_inertia.m`完成读表与符号/次序转换，`arm2_load_inertia.m`在InitFcn重新读取，`audit_sw_inertia.m`校验解析值逐项一致。
STEP自动派生版本的旧A/B结果、图、原模型和源码保存在`01_二自由度/validation_STEP_inertia/`，不得删除或用新结果覆盖。
旧模型的静态重力系数与SW相差约1e-4，不同系数比例不一致；用SW能量公式评估STEP派生参数轨迹会产生评估参数不一致。几何离散化是可能原因，**尚未证实**。统一SW参数后，Simscape与独立解析/ODE使用同一物理模型。B阈值严格保持1e-5。
