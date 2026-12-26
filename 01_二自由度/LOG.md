# 二自由度阶段运行日志

环境与迁移记录见根目录LOG.md。此处记录本阶段具体运行、错误与修改。
新增 ArmParts.bas、同步SWB、run_cad.ps1、cad_automation.cs：三零件使用6061、API读回密度2700，导出STEP与质量表；装配使用实际面实体同轴/重合配合，旋转锁定关闭。

Command: powershell -NoProfile -ExecutionPolicy Bypass -File run_cad.ps1 -Mode parts
Add-Type : c:\Users\HJK\Desktop\机器人期末作业\01_二自由度\cad_automation.cs(40) : “object”不包含“CreateSelectData”的定义，并且找不到可接受类型为“ob
ject”的第一个参数的扩展方法“CreateSelectData”(是否缺少 using 指令或程序集引用?)

c:\Users\HJK\Desktop\机器人期末作业\01_二自由度\cad_automation.cs(39) :  static void Mate(IAssemblyDoc assy,IComponent2 c1,IFace2 
f1,IComponent2 c2,IFace2 f2,int type) {

c:\Users\HJK\Desktop\机器人期末作业\01_二自由度\cad_automation.cs(40) : >>>   model.ClearSelection2(true); ISelectData data=(ISele
ctData)model.SelectionManager.CreateSelectData(); data.Mark=1;

c:\Users\HJK\Desktop\机器人期末作业\01_二自由度\cad_automation.cs(41) :   IEntity e1=(IEntity)c1.GetCorrespondingEntity(f1),e2=(IE
ntity)c2.GetCorrespondingEntity(f2);

At C:\Users\HJK\Desktop\机器人期末作业\01_二自由度\run_cad.ps1:14 char:2
+  Add-Type -Path .\cad_automation.cs -ReferencedAssemblies $refs
+  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    + CategoryInfo          : InvalidData: (Microsoft.Power...peCompilerError:AddTypeCompilerError) [Add-Type], Except 
   ion
    + FullyQualifiedErrorId : SOURCE_CODE_ERROR,Microsoft.PowerShell.Commands.AddTypeCommand
 


CAD第一次编译失败：SelectionManager在Interop中返回object；修正为显式ISelectionMgr转换。新增kinematics/fk2.m、ik2.m、make_rbt.m、verify_kinematics.m：两支IK、1000均匀面积随机点、RBT对照、奇异边界工作空间图。命令run_cad.ps1 -Mode parts，输出cad_parts_run2.txt。

Command: powershell -NoProfile -ExecutionPolicy Bypass -File run_cad.ps1 -Mode parts

### ArmParts main actual run 2026/10/29 13:58:39
6061 material assignment readback=True
upper_arm SLDPRT=True errors=0 warnings=0
upper_arm STEP=True errors=0 warnings=0
6061 material assignment readback=True
forearm SLDPRT=True errors=0 warnings=0
forearm STEP=True errors=0 warnings=0
6061 material assignment readback=True
base SLDPRT=True errors=0 warnings=0
base STEP=True errors=0 warnings=0
PARTS_STATUS=PASS
CAD command returned normally.

只读查看CAD运行日志、Converter实际参数。

运动学首轮为API构造参数错误，非验收误差超限：Gravity是属性不是rigidBodyTree构造参数。已改为构造后赋值；IK输出命名明确elbowDown/elbowUp。命令matlab -batch verify_kinematics，日志kinematics_run2.txt。

三零件宏生成通过（保存/STEP错误和警告均0），运行装配命令：powershell -NoProfile -ExecutionPolicy Bypass -File .\01_二自由度\run_cad.ps1 -Mode assembly；输出cad_assembly_run1.txt。

Command: powershell -NoProfile -ExecutionPolicy Bypass -File run_cad.ps1 -Mode assembly
Exception calling "Run" with "2" argument(s): "Mate failed 1"
At C:\Users\HJK\Desktop\机器人期末作业\01_二自由度\run_cad.ps1:15 char:2
+  [ArmCad]::Run($PSScriptRoot,$Mode)
+  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    + CategoryInfo          : NotSpecified: (:) [], MethodInvocationException
    + FullyQualifiedErrorId : Exception
 


装配首轮：AddMate5返回Mate对象、ErrorStatus=1，调用器按0判断为失败；反射swAddMateError_e确认成功枚举，避免误判。

本机枚举确认swAddMateError_NoError=1，修正调用器成功判断（几何验收阈值未改）。显式设置三个组件原点变换，避免插入位置受包围盒中心影响。命令run_cad.ps1 -Mode assembly，输出cad_assembly_run2.txt。

Command: powershell -NoProfile -ExecutionPolicy Bypass -File run_cad.ps1 -Mode assembly
CAD command returned normally.

CAD装配已保存成功：四个同轴/重合配合均返回NoError=1；底座固定，大/小臂状态2（部分约束），前臂变换平移[.25,0,.01]m。运动学1000点两支回代最大误差2.8305e-16m、RBT最大XY误差1.9906e-16m。使用computer-use列出窗口准备真实装配截图。

附加枚举反射使用了不存在的swComponentConstrainedStatus_e类型，非建模失败；实际组件约束状态数值和成功配合已保留。下一步按API签名校验约束枚举名。

computer-use已查看真实arm.SLDASM窗口；底座固定，两层连杆可见、配合树存在。执行前臂拖动（窗口内961,516→1032,353）并截图核对旋转自由度。

新增arm_parameters.m/arm_terms.m/arm_ode.m/DYNAMICS.md：从SW CSV取质量和惯量，独立推导M/h/G/V，能量用肩Y=0为势能零点、abs(E0)为分母，不通过阈值立即报Stage1:AcceptanceStop。新增build_arm2.m和verify_dynamics.m。A/B顺序检查，C仅在A/B通过后执行。命令：matlab -batch build_arm2 -logfile build_arm2_run1.txt。

首次普通拖动仅选择组件，姿态未变化。通过computer-use点击已观察的移动零部件工具（247,60），在移动工具内继续验证真实拖动。新建动力学脚本的阈值保持A<0.1%、B<1e-5。

移动零部件工具内拖动前臂961,516→1025,347，并观察真实窗口结果。

arm2.slx已由脚本生成；运动工具内拖动已让装配变为修改状态，但可见姿态变化不明显，暂不宣称拖动验证通过。反射SetTransformAndSolve用于等效的配合约束内转动求解，读取实际旋转变换核验。

正式动力学运行命令：matlab -batch verify_dynamics -logfile dynamics_run1.txt；A逐关节阈值0.1%、B相对能量漂移1e-5，任何验收失败脚本立即终止，不进入下一项。

Dynamics stopped:
```
错误使用 verify_dynamics>verify_B (第 90 行)
B FAILED: energy relative drift 0.000300905028193 >=1e-5. User confirmation required; C not run.

出错 verify_dynamics (第 11 行)
 verify_B();
 ^^^^^^^^^^
```

新增pose分支：用SetTransformAndSolve2在现有四配合约束内分别转动肩/肘至30°/-45°，读取实际变换并保存（不是固定角配合）。命令run_cad.ps1 -Mode pose，输出cad_motion_check.txt。

Command: powershell -NoProfile -ExecutionPolicy Bypass -File run_cad.ps1 -Mode pose
CAD command returned normally.

B正式失败后仅新增diagnose_saved_data.m（只读现有A/B数据，不运行仿真）与README_STAGE1.md停止说明；命令matlab -batch diagnose_saved_data -logfile failure_diagnosis_run.txt。C和两类截图保持未执行。

停止后只读检查：Get-Content failure_diagnosis.txt；Get-Content results_stage1.txt -Tail 8；git log -1 --oneline。不进行新仿真或继续截图。

只读失败诊断退出码0：静态力矩反推的无负载A/B重力系数与SW差0.00850977%/0.00910950%，说明静态物理参数存在小偏差；尚不能证明全部能量误差只由此产生。B峰值发生3.57135620109s，E0=0.544278216282586J。未重跑仿真，未改阈值，B仍FAIL。能量图已目视检查，漂移峰值确实超过红色1e-5线。

用户批准第二条路径，阈值不变。只读检索官方符号约定与本机File Solid定义；随后归档旧结果并统一SW参数。

Command: powershell -NoProfile -ExecutionPolicy Bypass -File archive_step_inertia.ps1; move old STEP-derived A/B results; copy model/scripts/reference inputs.
STEP archive SHA256 verified; entries=20

归档成功20项SHA256一致。新增read_sw_inertia.m/arm2_load_inertia.m/audit_sw_inertia.m，修改build_arm2.m将质量/质心/完整惯量从CSV传入Custom；InitFcn每次仿真重新读CSV。按MathWorks官方说明ProductsOfInertia为-[SW_Iyz SW_Izx SW_Ixy]，质心轴与参考轴平行；不截断CSV内微小项。验证前逐项审计块内解析值等于CSV。A<0.1%、B<1e-5代码不变。命令matlab -batch（build_arm2;verify_dynamics）-logfile dynamics_custom_run1.txt。

AGENTS.md补充用户批准的CSV Custom惯量方案与符号约定；新增preview_mechanics.m，只有读到STAGE1_DYNAMICS=PASS才允许打开真实Mechanics Explorer，当前尚未启动截图。只读检查本轮批处理与参数审计。

本轮batch最终状态PASS；A/B物理参数一致后误差下降，求解器RelTol=1e-10/AbsTol=1e-12/MaxStep0.0005未改变。旧B3.009e-4、新B5.633e-8，支持旧能量评估参数不一致的诊断，几何离散化具体原因仍未证实。命令matlab -desktop -r preview_mechanics -logfile mechanics_preview.txt，在现有安装启动可见交互桌面供截图；未安装或改系统设置。

computer-use使用已读取的@oai/sky技能，重新绑定实际SolidWorks窗口，先观察再保存交付截图。MATLAB桌面由preview_mechanics仅在验证PASS后打开。只读查看预览日志。

截图首次观察时MATLAB启动窗口遮挡SW，未保存该帧；激活SW后重新观察。只读检查Mechanics预览日志与模型路径同名警告。

通过实际SW窗口Ctrl+7切换等轴测，准备交付装配截图。

Mechanics预览日志已返回PREVIEW_READY；SW按F适合窗口显示，后续保存真实窗口PNG。

SW缩放调用检测到用户输入，未继续使用旧截图坐标；按工具要求重新观察窗口，不反复抢占输入。装配显示为实际q1/q2姿态，继续保存可见帧。

SW窗口恢复连续提示用户输入，停止向该窗口发送输入；将此前已观察且无遮挡的真实Ctrl+7/F帧保存为arm_assembly.png，不合成图片。接下来只读观察MATLAB窗口查找Explorer。

MATLAB窗口只读截图发现被用户其他应用遮挡，未保存为交付截图；不操作其他应用。检查本机官方可用的Mechanics Explorer打开命令，以便正确打开实际目标窗口。

只读查看本机Explorer配置与smwritevideo官方实现入口，并检查装配截图真实编码，避免仅改扩展名。

新增audit_stage1.m，最终只读核验新A/B/C原始数据、独立重算能量、CSV参数符号、归档20项SHA256和真实PNG文件；尚未执行（等待截图）。.gitignore新增*.slx.autosave排除MATLAB自动缓存。装配原始截图是JPEG编码，保留arm_assembly_source.jpg并无内容修改地重新编码为PNG，新增文件路径已披露。

README_STAGE1.md已按当前实际结果重写：保留旧失败、说明能量评估不一致，离散化原因未证实，记录CSV Custom与惯性积符号、原阈值和不变的求解器。当前等待用户短暂桌面空闲以完成Explorer截图，不继续向受用户输入保护的窗口发指令。

最终审计代码将CSV读取移到循环外，仅性能调整不影响公式；归档目录新增.gitattributes（* -text），保护20项原文件字节不被Git换行转换，保证以后checkout仍可核验原SHA256。命令：git diff --check；读取数据/图/归档文件清单。

桌面输入确认尚待回复，继续与截图无关的最终数值审计。audit_stage1增加requireScreenshots参数；false时只出numerical_audit_stage1.txt并明确截图待完成，不标完整交付PASS。命令matlab -batch audit_stage1(false) -logfile numerical_audit_run.txt；不会进行新仿真。

只读查看最终数值审计输出与归档核验，截图确认仍待用户回复。

数值审计首轮为JSON读取错误：PowerShell生成manifest.json带UTF8 BOM，MATLAB jsondecode不接受首字符U+FEFF。修复为读取后仅在内存去BOM，原归档文件不改；这不是A/B数值不达标。命令matlab -batch audit_stage1(false) -logfile numerical_audit_run2.txt。

只读查看修复BOM后的审计结果。

归档审计第二轮Java MessageDigest.update对空文件/byte数组发生重载解析错误，非物理验收失败。修复为非空数组显式三参数byte[]/offset/length重载，空文件使用空摘要；不改归档和数据。命令matlab -batch audit_stage1(false) -logfile numerical_audit_run3.txt。

只读检查数值审计第3轮结果；所有失败属于审计文件编码/Java重载，A/B/C原始仿真与验收结论未变化。

本轮当前交付状态：数值全部通过并已审计；arm_assembly.png有效。mechanics_explorer.png、delivery_audit_stage1.txt及最终Git提交待桌面截图完成。源代码、报告、旧数据与修改说明均已保存。

恢复：用户已留出窗口，使用computer-use真实窗口截图，完成full audit和Git提交。新增文件目标mechanics_explorer_source.jpg、mechanics_explorer.png、delivery_audit_stage1.txt及对应进程日志，随后更新README和日志。

恢复窗口成功；实际Simulink模型可见Custom SW CSV惯量注释、重力与两转轴。点击运行635,81（普通模式，5秒），仅生成桌面三维预览，不覆盖已验证MAT数据。

只读读取桌面运行后的预览日志，检查是否打开Explorer目标窗口。

实际模型已运行但Explorer未单独显示；查本机MATLAB可视化入口及现有桌面COM接口，避免猜接口或修改设置。

上一个嵌套PowerShell COM探测的catch变量被外层展开，未取得有效错误信息；改为显式Windows PowerShell5.1 shell。读取本机Explorer调用代码。

本机工具栏源码明确引用sm.gui.internal.MechanicsExplorer；新增probe_desktop.ps1，只读查询现有MATLAB桌面COM和该类方法。命令powershell -NoProfile -ExecutionPolicy Bypass -File probe_desktop.ps1，输出desktop_probe.txt。

现有MATLAB桌面未注册COM（MK_E_UNAVAILABLE），不启动额外实例。通过computer-use切到MATLAB命令窗口，调用本机工具栏使用的sm.gui.internal.MechanicsExplorer类进行接口查询。

定位到实际Explorer已停靠在MATLAB桌面中，但面板高度被压缩成细条，因此窗口列表没有独立Explorer。无需内部接口或改设置；双击其现有面板标题展开。

双击停靠标题已最大化Explorer面板，实际树显示Gravity/World/两STEP/Payload/关节，但视图需适合窗口显示；点击Mechanics Explorers工具栏。

Explorer面板最大化后Fit to View已显示实体；当前视角近乎沿平面侧视，选择标准等轴或Top方向改善可读性。仅改变显示，不改模型参数或验证数据。

Explorer实际等轴测视图已正常显示两层连杆和通孔；定位回放到t=0，准备保存包含模型树和时间标记的真实截图。

已目视核验真实Explorer等轴测画面：两STEP连杆、错层厚度、通孔、Payload标记与左侧模型树，时间0；computer-use将原始帧保存mechanics_explorer_source.jpg。使用System.Drawing只做JPEG→PNG编码转换，内容不变。随后运行完整交付审计audit_stage1(true)。

README与AGENTS已补入Explorer停靠面板压缩的实际原因、展开/等轴测/t0/Fit复现步骤及截图原始JPEG→PNG说明；物理模型和阈值不变。只读检查完整审计输出。

完整交付审计退出码0；mechanics_explorer.png与source.jpg已保存，DELIVERY_AUDIT=PASS。进入Git暂存与提交，保留历史错误和STEP旧失败数据。

日志已转换为UTF8 BOM，原字节保留在LOG_legacy_bytes.bin。交付审计PASS；本地提交包含所有阶段文件和目录整理，无远端推送。

最终源码/说明的git diff --cached --check通过；原错误日志尾随空格保留。执行本地Git提交，并检查工作区状态；提交实际输出在../.git/stage1_commit_output.txt。
