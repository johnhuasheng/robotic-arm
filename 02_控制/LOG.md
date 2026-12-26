# 阶段2控制运行日志

Setup: old phase1 screenshot pair backed up; all tracked phase1 files SHA256 recorded. No phase1 source/model/parameter edits allowed.

参考轨迹真实检查已输出：FK回代最大1.2413e-16m；q2全负且范围[-107.2175,-95.7392]deg，最小|sin q2|约0.9552。尚待批处理退出码核验。读取本机MultibodyExplorer类方法，仅为后续Y-up视频导出，不改01。

新增build_control.m：从01/arm2.slx复制控制模型，两个关节力矩输入，q/dq反馈；PD为显式Sum/Gain块，C1/C2通过Switch选择名义G(q)，所有质量从01 CSV只读加载。新增run_experiments.m：6组真实仿真、时间加权RMS/最大值/t3误差/峰值力矩，生成CSV、原始MAT、三张比较图和实测分析。命令matlab -batch build_control;run_experiments -logfile experiments_run1.txt。

只读检查控制构建批处理，截图通过实际Explorer界面调整Y-up；未保存01模型。

正式实验首轮在第1组后的在线参考FK检查触发断言，已停止后续5组。错误见experiments_run1.txt；尚未输出6行CSV，未宣称完成。离线参考检查通过。新增diagnose_signal_shapes.m，仅编译并读取端口/ToWorkspace维度，不做新仿真，不改模型/增益/阈值。命令matlab -batch diagnose_signal_shapes -logfile signal_shape_run.txt。

只读读取信号形状诊断；主实验进程退出码1，参考离线检查进程退出码0。

诊断确认在线检查读取方式无效：Desired mux输出二维6×1，ToWorkspace配置沿第三维拼接；State mux是一维4元素，Torque是二维2×1。原ref.Data(:,1:2)把采样维误当信号列，断言未比较真实qd/xd，因此不是有效的数值验收。仅修正日志解码，保留原版；规范读取后的阈值仍1e-9，若再失败立即停止。

新增timeseries_matrix.m按实际Time长度将矩阵信号排列为N×通道；run_experiments仅使用解码值读取参考与力矩。原错误版本和输出保留diagnostics_before_shape_fix。真实回代失败时先保存失败数据再停止；模型物理部分/增益/阈值完全不变。命令matlab -batch run_experiments -logfile experiments_run2.txt。

截图操作：在01的实际Explorer中打开View convention下拉框，按用户要求选择Y up (XY Front)。仅显示变更，未保存01模型。

规范化日志后6组实验真实完成，在线参考FK检查全部通过（阈值1e-9不变），增益/控制结构未改。输出CSV、6份MAT、3张图和control_findings。只读读取指标与趋势。

Y-up选择时工具检测到用户输入，按要求重新抓取状态后再继续，不复用旧坐标。6组实验进程退出码0；运行结果符合预期且未调参。

阶段1实际Explorer已切换到Y up (XY Front)，接着选Front与Fit，准备新截图。新增export_control_video.m，重现C2/mp=.3实际仿真，用本机工具栏相同的viewer方法设YUp/front，再smwritevideo，逐帧解码验证，不将参考轨迹冒充实际。命令matlab -batch export_control_video -logfile video_export_run1.txt。

export_control_video actual run 2026-10-29 16:25:48
Video export error:
错误使用 export_control_video (第 10 行)
Multibody Explorer is not open for the specified model. Ensure the model contains Simscape Multibody blocks, the Multibody Explorer is enabled in the Model Configuration
Parameters window, and the simulation has finished.

只读检查video导出状态及本机Front视图枚举。

视频批处理首轮在MultibodyExplorer构造处失败：该进程未打开实际可视化窗口，尚未调用smwritevideo。保留失败报告；改在已打开的MATLAB桌面执行同一导出程序。根据本机actions.json将视图枚举改为Front（大写），不涉及物理参数或验收阈值。

实际Explorer选择YUp后的Front标准视图，使重力-Y在画面向下。截图替换只限用户明确授权的01截图对，旧版本已备份02。

阶段1截图更正完成：真实Y up (XY Front)+Front方向、t=0，左下Y轴向上；写入01原source.jpg并转换原PNG，旧图对在02备份。接下来在现有MATLAB桌面调用导出函数，不启动额外桌面或改系统设置。

实际MATLAB命令窗口焦点已核验（蓝色命令窗口及>>插入光标）；输入MATLAB代码 cd(02);diary(video_desktop_console.txt);export_control_video;diary off。未在编辑器或Windows终端输入。

export_control_video actual run 2026-10-29 16:35:49

在实际MATLAB命令窗口按Enter执行视频导出。保留GUI输出diary，检查smwritevideo与逐帧解码结果。
Video export error:
错误使用 export_control_video (第 10 行)
Multibody Explorer is not open for the specified model. Ensure the model
contains Simscape Multibody blocks, the Multibody Explorer is enabled in
the Model Configuration Parameters window, and the simulation has finished.

只读查看桌面视频导出结果与文件；不以批处理失败覆盖实际GUI结果。

桌面导出在同一MultibodyExplorer接口处失败，未输出视频；本机实际使用旧Mechanics Explorer，继续只读查询旧类方法，不改变控制实验。

CONTROL.md已写入推导、真实6行表、固定增益、补偿失配分析和2倍安全系数输出端力矩结论。XY图边界加20mm留白，避免完整真实路径被绘图区裁掉；仅从已保存数据重画，不改数值。读取旧Explorer方法。

动画导出采用本机实际旧版Mechanics Explorer的桌面流程：先模拟并保留实际预览，UI设YUp/Front，后调用文档公开smwritevideo。保留前一个使用新版MultibodyExplorer封装失败的脚本至diagnostics_before_shape_fix/export_control_video_newviewer.m。

阶段2续办：检查 GUI 中待执行命令并运行 export_control_video('prepare')；发现旧01 mechanics_preview.txt 被 MATLAB 遗留 diary 附加上一轮视频错误。先备份该附加日志到02，再从已提交基线恢复01该文件，遵守01只允许修改截图对的边界。


export_control_video actual run 2026-10-29 16:53:24

GUI预览：首次续办 Return 发现重复待输入命令导致MATLAB语法错误，清洁新提示符后输入单条命令并实际PREPARED成功。git restore mechanics_preview.txt因文件句柄无法unlink失败；改用git基线字节原位恢复，后续哈希核验。UI设置ctrl模型Y up (XY Front)、Front，回放0并调整适合全程的缩放。


export_control_video actual run 2026-10-29 17:00:49
Video export error:
错误使用 VideoReader/initReader (第 734 行)
MATLAB 路径中未找到指定的文件名。

出错 audiovideo.internal.IVideoReader (第 136 行)
            initReader(obj, fileName, currentTime);
            ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
出错 VideoReader (第 104 行)
            obj@audiovideo.internal.IVideoReader(varargin{:});
            ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
出错 export_control_video (第 23 行)
 v=VideoReader('C2_mp03_Yup.mp4');frames=0;first=[];last=[];
   ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

实际 smwritevideo 已生成 C2_mp03_Yup.mp4，但旧版异步导出尚未落盘时立即VideoReader读取报找不到文件。保留 video_export_reader_failure.txt/console3；新增 validate_control_video 用绝对路径和最多30次1s重试解码实际MP4，不重做仿真/不替换画面。命令：matlab -batch validate_control_video -logfile video_validation_run.txt。


收尾命令路径修正：上一条 exec 的工作目录已为02，Copy-Item/Add-Content重复前缀02导致路径错误；本条从根目录修正。smwritevideo实际异步生成MP4后，新增绝对路径/最多30次1s重试的真实全帧解码器，保留reader失败日志。命令（cwd02）：matlab -batch validate_control_video -logfile video_validation_run.txt。


最终审计：新增02/audit_stage2.m，独立复算真实q轨迹的FK误差、CSV指标并逐采样检查实际记录力矩满足选定PD/PD+名义G方程；审查模型惯量、关节力矩输入、无饱和。新增02/audit_source_integrity.ps1核对阶段1全部96文件哈希。命令：pwsh -File 02_控制/audit_source_integrity.ps1；cwd02 matlab -batch audit_stage2 -logfile audit_stage2_run.txt。截图原始JPEG转PNG只重编码，不修改画面。


视觉QA失败：首个smwritevideo MP4可完整解码91帧，但画面压成细条，不接受为有效动画。原因初判是导出时Explorer因命令窗口切换被折叠；保存失败视频到diagnostics。改用MATLAB timer延迟导出，在触发前将实际Explorer展开。另CLI -logfile持续追加01 mechanics_preview.txt，最后全部GUI输出结束后按基线哈希原位恢复，再核验。


export_control_video actual run 2026-10-29 17:07:22

export_control_video actual run 2026-10-29 17:12:08
Video export error:
错误使用 assert
Collapsed Explorer viewport: visible image is a thin strip.

出错 validate_control_video (第 15 行)
  assert(numel(visibleRows)>200,'Collapsed Explorer viewport: visible image is a thin strip.');
  ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
出错 export_control_video (第 23 行)
 validate_control_video();
 ^^^^^^^^^^^^^^^^^^^^^^^^
出错 @(~,~)export_control_video('write')

出错 timer/timercb (第 90 行)
                feval(val{1}, obj, eventStruct, val{2:end});
                ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

第二次导出暴露旧文件占用：异步写入期间验证器读取了上次同名视频并持有reader，导致Exporter弹出file already in use。错误及UI恢复记录保留；修复为每次唯一时间戳候选文件，等待5s后仅验证新候选，成功再复制为约定文件名，避免读取旧文件/锁冲突。无模型数据变更。


export_control_video actual run 2026-10-29 17:23:51

export_control_video actual run 2026-10-29 17:40:59

候选174059已解码91帧、Y向上，但视觉检查发现起点末端超出右边界，尚不接受最终取景；保留候选，重新按起点Fit并缩小视野。只改变显示相机，不改控制模型或数值。


export_control_video actual run 2026-10-29 17:51:33

export_control_video actual run 2026-10-29 18:20:38
Video export error:
错误使用 assert
Collapsed Explorer viewport: visible image is a thin strip.

出错 validate_control_video (第 16 行)
  assert(numel(visibleRows)>200,'Collapsed Explorer viewport: visible image is a thin strip.');
  ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
出错 export_control_video (第 24 行)
 pause(5);validate_control_video(candidate);
          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
出错 @(~,~)export_control_video('write')

出错 timer/timercb (第 90 行)
                feval(val{1}, obj, eventStruct, val{2:end});
                ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

收尾真实状态：六组数值与控制律审计通过；MP4已导出Yup但起点末端裁切，完整取景未通过，最后重导细条失败，遵守停止试错并如实报告，保留所有视频/错误。CONTROL.md写明手动补齐步骤、工具原因及电机估算；audit_stage2不将解码成功当视觉通过。01 CLI logfile附加日志已完整备份02/desktop_preview_full_console.txt，源mechanics_preview.txt按原SHA256恢复。执行源完整性审计、最终数字审计后本地git add/commit，不推送。


最终核验：audit_stage2_final_run.txt 实际输出 AUDIT_STAGE2_NUMERICS=PASS；6行CSV、3张真实曲线、源模型自定义惯量和控制律复核通过。源SHA审计96文件中94逐字节相同，另外2个仅为明确授权的Yup截图对。动画PARTIAL（起点裁切）及全部失败日志明确保留。git diff --check 仅指出日志末尾空行，去掉根日志/阶段日志末尾多余空行；不改原始运行证据。
提交命令：git add --all；git diff --cached --stat；git commit -m "Add phase2 2R tracking control experiments and document video limitation"；提交后 git status --porcelain、git log -1 和源SHA再次核验，输出存.git下避免污染交付目录。未执行push。

阶段2补充开始：记录全部已提交文件SHA256到supp_integrity_before.json；CONTROL.md备份CONTROL_before_supp.md。只追加02/LOG.md和CONTROL.md，原结果/源模型/01均只读。新增supp_*.m、arm2_ctrl_supp.slx、run_supp_*.mat、supp_*.csv/png/txt/MAT及由仿真数据绘制_C1_C2_mp06_v1.mp4。启动峰值明确0~0.1s另列t0；PID保持原wn12 PD并取Ki=diag(M0)*256，对应(s+4)^2(s+16)。GUI/视频同方法失败2次停止，不用Mechanics Explorer。


新增supp_reference（解析Jdot求ddq）、supp_inverse_dynamics（3档负载ID及3档中心差分步长交叉检查）、supp_init_model/supp_build_model（原模型副本，C3关闭G并加入真实Simulink积分器）、supp_experiments（6扫描+3PID，逐采样验控制律和FK）、supp_run_numeric。启动命令cwd02：matlab -batch supp_run_numeric -logfile supp_numeric_batch_v1.txt。Ki选择在运行前固定；保持原求解器容差/最大步长。


Supplement numeric actual run 2026-10-29 20:12:26: ID -> cloned model -> six gain scan -> three PID cases.

运行记录：上一条绘图启动命令的日志字符串误用了反斜杠转义双引号，PowerShell解析失败，MATLAB尚未启动、视频尝试次数为0。本条改用here-string，记录并执行实际命令。
新增supp_make_plots.m：真实增益误差/缩放图、PID路径/误差/力矩图；supp_video_2d.m：读取原run_C1_mp_060.mat及run_C2_mp_060.mat，以plot+VideoWriter输出由仿真数据绘制动画与首末帧，记录尝试计数，最多2次失败。
命令（cwd02）：matlab -batch "supp_make_plots; supp_video_2d" -logfile supp_render_batch_v1.txt

2D plot+VideoWriter attempt1, actual saved run_C1/2_mp_060.mat, 2026-10-29 20:22:21

图与数据动画首次实际运行成功：supp_render_batch_v1.txt 输出SUPPLEMENT_PLOTS_COMPLETE和SUPPLEMENT_VIDEO_RENDER=PASS；91帧全解码，1800×960、30fps，容器3.0333s（包含t0和t3端点帧）。视频方法失败计数0（总尝试1）。新增supp_audit.m独立复核9组CSV/控制律/积分/解析加速度约束与ID；supp_write_report.m从真实CSV生成说明，之后核查再追加CONTROL.md。
命令（cwd02）：matlab -batch "supp_audit; supp_write_report" -logfile supp_audit_batch_v1.txt

最终数值审计实际PASS：9组重算CSV最大差4.88498130835069e-15，实际力矩控制律残差0；参考FK最大1.38777878078145e-16m；解析加速度Cartesian约束残差9.39317122047928e-17m/s²，逆动力学分解残差0。已查看数据动画首末帧，中文标识、左右C1/C2、时间、完整机械臂及期望/实际轨迹均在画面内，视觉QA通过。
绘图呈现修正：原补充PID图线性轴不能清晰看到微小终值，XY下边界紧贴数据；保留原PNG，新增supp_pid_detail_plot.m输出supp_pid_comparison_v2.png，明确log Y尺度和全路径±0.02m边距，另展示积分状态；不重跑仿真、不修改结果。命令：matlab -batch supp_pid_detail_plot -logfile supp_plot_detail_batch_v1.txt。

supp_pid_detail_plot批处理退出码0，v2对数误差/积分/完整XY图已目视通过；原补充PNG均保留。supp_audit与supp_write_report批处理退出码0；报告已核对真实CSV并追加CONTROL.md，原内容完整前缀保留。新增supp_check_integrity.ps1，命令pwsh -File 02_控制/supp_check_integrity.ps1，对全部已提交文件做SHA256比对，只允许02/CONTROL.md和02/LOG.md改变。
最终提交命令：git add -- 02_控制；git diff --cached --stat；git commit -m 'Add inverse dynamics sizing, gain scan, PID and data-rendered comparison video'；提交后git status --porcelain及git log -1验证。实际输出保存.git/supp_commit_output.txt和.git/supp_final_verification.txt，避免提交后污染交付目录。只本地提交，不push。

提交前检查记录：git diff --cached --check仅报告supp_numeric_batch_v1.txt中MATLAB disp(table)自带的行尾空格，退出1，尚未commit。为保留真实原始证据不裁剪该日志，改为仅排除这份原始日志进行源文件空白检查；其他源文件照常检查，未改变数值阈值。修改完整性脚本的首次补丁因UTF8 BOM首行匹配失败（文件未改），改为匹配非首行成功；审计报告增加_final_v2后缀生成新文件，不覆盖上一份。
重试命令：pwsh -File 02_控制/supp_check_integrity.ps1；git add -- 02_控制；git diff --cached --check（仅排除原始numeric日志）；git commit（既定说明）；最后核验git status/log，输出保存.git。
