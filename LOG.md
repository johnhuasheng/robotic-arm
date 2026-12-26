# 阶段1运行日志

基线提交：cf12c82（单摆全部文件）。原始日志现位于 00_单摆验证/LOG.md。
Git 已安装；基线命令 git init / git add --all / git commit 已成功。Git 提示现有换行配置将 LF 转为 CRLF，未修改 Git 配置。
迁移命令：powershell -NoProfile -ExecutionPolicy Bypass -File .\01_二自由度\organize.ps1。
迁移前关闭了无未保存修改的 link.SLDPRT；所有原单摆文件和 validation_run2 已移入 00_单摆验证。
完整移动名单见 01_二自由度/migration_manifest.json。根目录仅保留Git元数据、规则和阶段总日志。
PowerShell7辅助命令编译失败已记录于原日志；Windows PowerShell5.1重试成功。
本阶段文件只写入01_二自由度；根目录例外为用户明确要求的AGENTS.md、Git元数据及本日志。
整理脚本把先创建的AGENTS.md一并移入了00，现移回用户指定的根目录；修正排除清单。更新单摆README重跑命令为00_单摆验证新路径。随后实际重跑迁移后的SW宏与MATLAB单摆。

命令：matlab -batch（cd到00_单摆验证后build_pendulum，随后调用01_二自由度/probe_stage1）-logfile 01_二自由度/migration_and_environment.txt。新增probe_stage1.m实际实例化rigidBodyTree并读取本机参数。

已读取并应用根AGENTS.md。新增阶段CAD宏与运行器前，反射本机AddComponent5/AddMate5/GetCorrespondingEntity/Select4等签名；官方参考：help.solidworks.com/2025/.../IAssemblyDoc~AddMate5.html；MathWorks rigidBodyTree.setFixedTransform、File Solid。

新增阶段ArmParts.bas/run_cad.ps1/cad_automation.cs和阶段LOG.md，全部位于01_二自由度。运行命令：powershell -NoProfile -ExecutionPolicy Bypass -File .\01_二自由度\run_cad.ps1 -Mode parts；完整输出01_二自由度/cad_parts_run1.txt。

迁移验收MATLAB进程退出码0，单摆周期误差0.0492220553%，RBT环境实际实例化通过。运动学命令：matlab -batch（cd到01_二自由度；addpath kinematics；verify_kinematics）-logfile kinematics_run.txt。

### 阶段1验收停止
验证A真实最大相对误差0.0101978967865%，小于0.1%。验证B真实最大相对能量漂移0.000300905028193，高于1e-5，正式验收失败，已停止C和后续截图。没有修改阈值。装配约束内肩/肘转动求解均True，实际变换对应q1=30°/q2=-45°，保存错误0/警告0。只对已经保存的数据做诊断、整理停止报告，不继续仿真。

最终停止状态：Git基线cf12c82；单摆迁移重跑PASS；三零件/STEP/质量表/装配已生成，约束内转动求解成功，但普通UI拖动完整验收待复查；运动学1000点和RBT PASS；A PASS；B FAIL（3.00905028192784e-4）；C、装配截图和Mechanics Explorer截图均未继续。诊断仅使用已有数据，建议先核查File Solid派生物理参数并排除积分误差，保持原阈值。等待用户确认。说明01_二自由度/README_STAGE1.md，报告results_stage1.txt，诊断failure_diagnosis.txt。

### 批准统一SW惯量后继续
用户已批准File Solid保留STEP几何、改为CSV读取的自定义质量/质心/完整惯量；B阈值仍1e-5。拟保留旧STEP派生A/B结果至01_二自由度/validation_STEP_inertia，全部验证通过再补截图并本地git commit。只读检查AGENTS/build_arm2/verify_dynamics/CSV/README及git status；记忆检索无相关结果。

命令：powershell -NoProfile -ExecutionPolicy Bypass -File .\01_二自由度\archive_step_inertia.ps1。新增归档脚本，逐个移动旧A/B MAT和PNG、旧报告和失败诊断；复制原arm2.slx、构建/验证/动力学脚本、CSV和STEP，SHA256逐项核验，不删除原始数据。

统一SW参数后真实重跑：A最大相对误差8.49147528772e-14%，B能量相对漂移5.63312739331643e-8（原阈值1e-5通过），C小幅5s最大关节角差1.42677154813e-11rad、大幅前1s最大3.02324099088e-9rad；results_stage1记录STAGE1_DYNAMICS=PASS。开始按授权补实际装配/Mechanics Explorer截图。

本轮数值与归档最终审计退出码0：CSV Custom惯量逐项一致，独立重算B能量一致，20项旧文件SHA256一致，A/B/C和科学图全部通过；numerical_audit_stage1.txt明确NUMERICAL_AUDIT=PASS。已保存真实装配PNG和原始JPEG。Mechanics Explorer截图尚未完成：窗口捕获受桌面用户输入保护/其他应用遮挡，已提出30秒桌面空闲请求，等待用户回复；未擅自占用或关闭其他应用。按用户要求尚未提前git commit，待截图和完整交付审计后执行已授权本地提交。

用户已明确留出窗口并授权直接调用，恢复截图与最终提交工作。不重跑或更改A/B/C阈值。只读读取AGENTS、预览脚本、审计脚本和Git状态；computer-use重新查找窗口。

恢复后已完成真实Mechanics Explorer截图：MATLAB内停靠面板展开、等轴测、t=0、Fit to View。完整audit_stage1批处理退出码0，DELIVERY_AUDIT=PASS；A/B/C及20项旧归档哈希核验通过。命令git add --all；git diff --cached --stat；git diff --cached --check（源代码/说明）。本地提交用户已授权，不推送。

Git暂存检查完成；git diff --cached --check报告的4处尾随空格全部来自阶段LOG中保留的原始PowerShell错误输出，源代码未发现空白错误。为使日志中文可读，将01_二自由度/LOG.md的原字节备份至LOG_legacy_bytes.bin，再逐行按严格UTF8/CP936回退转为UTF8 BOM；原始错误进程文件及归档不改。

### 阶段1最终交付与提交
规定验证A/B/C、旧证据20项哈希、CSV完整惯量转换以及两张真实软件截图全部完成，完整交付审计为PASS。接下来执行已授权本地提交命令：git add --all；git commit -m 'Complete planar 2R arm with consistent SW inertia and validation'；git status --porcelain；git show -s HEAD。提交命令的实际输出保存于.git/stage1_commit_output.txt，最终提交号以git log为准。不会推送。

本地阶段提交已成功创建，工作区检查为空。收尾发现Git将LOG_legacy_bytes.bin视作文本并提示换行转换；为保留原字节，新增01_二自由度/.gitattributes（该bin -text），重新按原字节入库。修订本轮刚创建且未发布的阶段提交（git commit --amend --no-edit），不改既有基线。实际最终输出保存.git/stage1_commit_output.txt；原提交输出先保留为.git/stage1_commit_initial_output.txt。然后核对提交内raw blob哈希等于工作文件、工作区干净。

### 阶段2开始
只读读取阶段1模型/CSV/函数及AGENTS；Git起始状态干净。新增02_控制/setup_stage2.ps1、reference_2r.m、control_config.m、init_control_model.m、check_reference.m。旧截图备份到02/ stage1_screenshot_backup；仅允许01的截图对更改。源文件哈希快照用于收尾保护。命令：02_控制/setup_stage2.ps1；matlab -batch check_reference -logfile reference_run.txt。参考文档：MathWorks Stateflow.EMChart Script和smwritevideo，本机API源码也已读取。

阶段2续办：检查 GUI 中待执行命令并运行 export_control_video('prepare')；发现旧01 mechanics_preview.txt 被 MATLAB 遗留 diary 附加上一轮视频错误。先备份该附加日志到02，再从已提交基线恢复01该文件，遵守01只允许修改截图对的边界。


GUI预览：首次续办 Return 发现重复待输入命令导致MATLAB语法错误，清洁新提示符后输入单条命令并实际PREPARED成功。git restore mechanics_preview.txt因文件句柄无法unlink失败；改用git基线字节原位恢复，后续哈希核验。UI设置ctrl模型Y up (XY Front)、Front，回放0并调整适合全程的缩放。


收尾命令路径修正：上一条 exec 的工作目录已为02，Copy-Item/Add-Content重复前缀02导致路径错误；本条从根目录修正。smwritevideo实际异步生成MP4后，新增绝对路径/最多30次1s重试的真实全帧解码器，保留reader失败日志。命令（cwd02）：matlab -batch validate_control_video -logfile video_validation_run.txt。


最终审计：新增02/audit_stage2.m，独立复算真实q轨迹的FK误差、CSV指标并逐采样检查实际记录力矩满足选定PD/PD+名义G方程；审查模型惯量、关节力矩输入、无饱和。新增02/audit_source_integrity.ps1核对阶段1全部96文件哈希。命令：pwsh -File 02_控制/audit_source_integrity.ps1；cwd02 matlab -batch audit_stage2 -logfile audit_stage2_run.txt。截图原始JPEG转PNG只重编码，不修改画面。


视觉QA失败：首个smwritevideo MP4可完整解码91帧，但画面压成细条，不接受为有效动画。原因初判是导出时Explorer因命令窗口切换被折叠；保存失败视频到diagnostics。改用MATLAB timer延迟导出，在触发前将实际Explorer展开。另CLI -logfile持续追加01 mechanics_preview.txt，最后全部GUI输出结束后按基线哈希原位恢复，再核验。


第二次导出暴露旧文件占用：异步写入期间验证器读取了上次同名视频并持有reader，导致Exporter弹出file already in use。错误及UI恢复记录保留；修复为每次唯一时间戳候选文件，等待5s后仅验证新候选，成功再复制为约定文件名，避免读取旧文件/锁冲突。无模型数据变更。


候选174059已解码91帧、Y向上，但视觉检查发现起点末端超出右边界，尚不接受最终取景；保留候选，重新按起点Fit并缩小视野。只改变显示相机，不改控制模型或数值。


收尾真实状态：六组数值与控制律审计通过；MP4已导出Yup但起点末端裁切，完整取景未通过，最后重导细条失败，遵守停止试错并如实报告，保留所有视频/错误。CONTROL.md写明手动补齐步骤、工具原因及电机估算；audit_stage2不将解码成功当视觉通过。01 CLI logfile附加日志已完整备份02/desktop_preview_full_console.txt，源mechanics_preview.txt按原SHA256恢复。执行源完整性审计、最终数字审计后本地git add/commit，不推送。


最终核验：audit_stage2_final_run.txt 实际输出 AUDIT_STAGE2_NUMERICS=PASS；6行CSV、3张真实曲线、源模型自定义惯量和控制律复核通过。源SHA审计96文件中94逐字节相同，另外2个仅为明确授权的Yup截图对。动画PARTIAL（起点裁切）及全部失败日志明确保留。git diff --check 仅指出日志末尾空行，去掉根日志/阶段日志末尾多余空行；不改原始运行证据。
提交命令：git add --all；git diff --cached --stat；git commit -m "Add phase2 2R tracking control experiments and document video limitation"；提交后 git status --porcelain、git log -1 和源SHA再次核验，输出存.git下避免污染交付目录。未执行push。

### 阶段3 参考模型只读分析（2026-10-29）
按 03_六轴\参考\BRIEF_reference_review.json 只读分析 robotopia 与 Vika-350，产物与逐条命令日志在 03_六轴\参考\参考模型分析\（LOG.md）。参考文件前后 SHA-256 一致；未建模。按简报只提交该目录，本根日志条目暂不提交。

### 阶段3 SPEC_3a v2（2026-10-29）
用户选两者结合后重写 03_六轴\参考\SPEC_3a.md（肩部前偏 a1=60、肘部偏置 a3=40，保留球腕；q3 范围 -150..0 度）并重画参考图；v1 存于 参考\历史_v1_无偏置。MATLAB 预检退出码 0，详见 03_六轴\LOG.md。
### 阶段3a 运动学验收（2026-10-30）
03_六轴\kinematics\run_3a.m 第 2 次运行退出码 0，SPEC 第 8 节全部检查通过；驱动需求见 03_六轴\kinematics\3a_report.md。第 1 次失败（数值 IK 容差参数）原始输出已保留。详见 03_六轴\LOG.md。
### 阶段3b/3c（2026-10-30 夜间）
SPEC v2.1 加入最大关节速度；17 个零件由 03_六轴\cad 的 C# API 程序从零生成，装配 25 个配合；干涉检查后修改 2 处设计，12/13 个位姿零干涉，组合限位角待用户决定；CAD 质量复算驱动需求。全部失败运行的原始输出均已保留，详见 03_六轴\LOG.md 与 03_六轴\cad\3b_3c_report.md。
### 阶段3d（2026-10-30 夜间）
Simscape 六轴模型 arm6.slx 与独立 RNE/FK 交叉验证通过（A 4.2e-13 %，B 3.0e-8）；两次失败的原始输出已保留。详见 03_六轴\simscape\3d_report.md。

### 阶段3e（2026-10-30 夜间）
抓放任务轨迹满足速度限制；Simscape 中 PD / PD+G / 计算力矩 × 3 档负载对比完成；电机峰值均在 3b 需求内。详见 03_六轴\control\3e_report.md。

### SPEC v2.2 软限位（2026-10-30 早）
用户选择加软限位：W、TCP ≥ 80 mm。折回撞底座已排除，3e 轨迹全程满足；56 个边界位姿的 CAD 复查另发现肘部自碰撞（q3 ≤ −120° 且手腕大角度），待用户决定。详见 03_六轴\LOG.md。

### SPEC v2.3 腕部软限位 S3（2026-10-30 上午）
- 用户选择“Add wrist soft limit”。CAD 实体求交扫描（粗扫 7752、细扫 2959 个位姿）定出 S3a/S3b；6000 个独立随机位姿验收，S3 内碰撞 0 个。3e 重跑退出码 0，S3 通过。详见 03_六轴\LOG.md。

### SPEC v3.0 关节直驱与最终外观（2026-10-30 至 31）
用户参考“关节模组”风格图，确认 J3、J5 改为关节处电机直驱（SPEC v3.0，运动学和阈值不变），外观改为一体化关节模组。3a/3b/3d/3e、干涉、自碰撞 S3（6000 个独立随机位姿，S3 内 0 碰撞）在最终外形上全部重做并通过；新增 Blender 照片级效果图和抓放动画。详见 03_六轴\LOG.md。

### 3f 工程图（2026-10-31）
用 SolidWorks API 按 GB 模板生成总装图（A2，含明细栏和序号）以及大臂、小臂、工具法兰零件图。25 个尺寸由 SolidWorks 在模型边线上标注，读回后与 SPEC 一致。内存中的装配体被拖动过（未保存），经用户同意不保存关闭后，从磁盘零位版本出图。Mechanics Explorer 截图因用户拒绝 MATLAB 操作权限暂缓。详见 03_六轴\LOG.md。

### Mechanics Explorer 截图（2026-10-31）
用户允许操作 MATLAB 后，在原会话的 Mechanics Explorer 中设 Y up (XY Front)、等轴测、Fit to View，截取真实窗口（验证 B 初始姿态），保存为 03_六轴\simscape\mechanics_explorer_Yup.png（保留源 JPEG，格式转换后像素一致）。误启动的第二个 MATLAB 实例已立即关闭。详见 03_六轴\LOG.md。

### 积分与负载辨识控制器（2026-10-31）
用户选择后，补做 PID+G 和自适应（Slotine–Li，在线辨识负载质量）两种控制器，Kp/Kd、名义负载和三档实际负载与 3e 相同，新增参数事先按规则定。build_ctrl4_model 与 run_3e4 退出码 0：PID+G 终值约 1–1.5 mm；自适应 m̂ 收敛到真实负载，终值 < 1e-6 mm；电机 PASS。详见 03_六轴\LOG.md 与 control\3e_report.md。

### 笛卡尔直线接近（2026-10-31）
用户选择后，把抓取和放置的竖直接近/离开段改为笛卡尔直线插补加逐点逆解（task_traj_6r 新增 'cartesian' 选项，默认行为不变）。run_3e5 退出码 0：直线偏差 2.5e-13 mm（原 5.0 mm），速度、限位、S1/S2/S3 全部满足；五种控制器 × 三档负载闭环仿真完成，电机 PASS。详见 03_六轴\LOG.md 与 control\3e_report.md。

### M6 选型（2026-10-31）
按选型用负载假设（0.5 kg、质心偏离 J6 轴 10 mm）算出 J6 需求 0.099 N·m @ 15 rpm。查 maxon 官网数据核对：GPX 22 二级 21:1 + ECX FLAT 22 L 的力矩余量很大，但总长 40.4–47.6 mm，超过现有腕壳的 37 mm。按 SPEC 第 9 节停下，等用户决定是否加深腕壳内孔。详见 03_六轴\kinematics\m6_report.md。

### M6 内孔加深与全链重跑 v7（2026-10-31 至 11-01）
用户选择加深内孔。腕壳内孔加深进 J5 轮毂，M6 按 GPX 22 + ECX FLAT 22 L 改为 Ø22 × 47.6 mm，外形不变。CAD 重建、装配、干涉检查、3b、3d（PASS）、3e（PASS）、M6 核对、S3 验收（6000 个位姿，S3 内碰撞 0，与改前逐个位姿相同）、工程图全部完成。SolidWorks 在扫描中途退出过一次，在新会话中续扫完成。详见 03_六轴\LOG.md。

### 清理 03_六轴（2026-11-01）
按用户选择，删除中间产物和已提交的失败记录、旧版备份（从 git 移除 201 个文件，可从 48dec98 恢复），并删除未提交的旧版工程图、试建文件、测试渲染和 Simulink 缓存。03_六轴 从约 135 MB 降到 68 MB；用户文件和 00/01/02 未动。S3 核对脚本重跑通过。详见 03_六轴\LOG.md。

### 整理 03_六轴 文件夹（2026-11-01）
把 67 个运行日志归入各阶段的 logs/，删除剩余旧试建目录和旧版渲染图，新增 03_六轴/README.md 总目录，脚本和报告中的路径已同步更新。核对脚本结果不变。详见 03_六轴\LOG.md。

### 抓放演示（2026-11-02）
按用户要求新增带电机的抓放演示 control/arm6_demo.slx：6 个关节由电机力矩驱动（计算力矩控制，力矩上限取驱动需求），物体从抓取台被夹起、搬运、放到放置台，夹持期间物体重力和惯性力作用在 TCP 上。0 / 0.25 / 0.5 kg 均成功，TCP 误差 ≤ 0.10 mm，未触及力矩上限；Mechanics Explorer 真实窗口截图在 control/demo_frames/。运行方法：在 control 文件夹中执行 demo_pickplace。详见 03_六轴\LOG.md。

### 抓放演示扩展（2026-11-02）
按用户要求让夹爪在夹取和放下时张合：按原夹爪几何拆出可动的掌座、平行四边形连杆、手指和齿垫（cad/demo_gripper，只用于演示，主模型不变），齿垫间距 18 ↔ 38 mm。任务扩展为从 3 个台子取物并叠放 3 层（30.4 s），零件上色。批量和真实 Explorer 窗口都已核对：跟踪误差 ≤ 0.17 mm，3 个物体都到位，力矩在上限内。详见 03_六轴\LOG.md。

### 交互式 3D 网页（2026-11-02）
按用户给的参考视频，新增 03_六轴/web：SolidWorks 23 个零件经临时装配体导出为 GLB，三维页面支持部件树、零件信息、整机/爆炸/平铺三种显示、关节拖动和软限位判定，并回放 Simscape 三物体叠放仿真（关节角、力矩、夹爪、物体位姿都是真实仿真数据）。已发布为私有 Artifact，也可本地打开。另外，演示模型 Y 轴朝上的尝试失败两次后放弃；arm6_demo.slx 被失败的构建覆盖，已从 git 恢复。详见 03_六轴\LOG.md。

### 交互式网页第 2 版（2026-11-02）
新增末端拖拽（JavaScript 移植的解析逆解，与 MATLAB ik_6r 核对 12/12 一致）、竖直抓取工作空间点云（MATLAB 计算，13319 个可达点，按可操作度着色）、剖切、关键姿态残影、选中零件的关节曲线，并改进光照、悬停提示、双击聚焦和快捷键。已更新同一 Artifact。详见 03_六轴\LOG.md。

### 网页零件平铺修正（2026-11-02）
零件平铺视图改为按零件实际尺寸逐行排布、底面落在桌面上方，不再互相重叠或陷进桌面；加了零件名称标签。浏览器核对无误，已更新同一 Artifact（版本 3）。详见 03_六轴\LOG.md。

### 项目文件夹迁移（2026-11-29）
按用户要求把项目复制到 `C:\Users\HJK\Desktop\项目\机械手臂`：直接移动因旧文件夹被后台进程占用失败两次，经用户同意改为复制，1010 个文件 SHA256 全部一致、git fsck 通过。6 个 Simulink 模型中的 STEP 绝对路径已改到新位置（改前备份为 .slx.bak），6 个模型都能编译。旧文件夹原样保留，由用户自行删除。详见 03_六轴\LOG.md。