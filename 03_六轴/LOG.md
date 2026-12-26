# 03_六轴 阶段 LOG

参考模型只读分析的逐条命令日志见 `参考\参考模型分析\LOG.md`（提交 071e728）。

## SPEC_3a v2 重写（2026-10-29）

- 用户看完对比后选择外观风格“两者结合”（原话：Combine both）。内部深度用户未单独选择，按简报推荐的“外观 + 关键传动”写入 SPEC 第 9 节，并注明若另选只改该节。
- 旧版 `SPEC_3a.md`、`skeleton_reference.png/.svg` 原样复制到 `参考\历史_v1_无偏置\`（Get-FileHash 与原文件一致）后再覆盖。
- 新参数：d1=200, a1=60, a2=250, a3=40, d4=220, d6=70, tool=100（mm）；q3 范围收窄为 −150°…0°（J3 平行四边形，γ=165°，ψ=q3+γ ∈ [15°,165°]）。
- 命令（cwd `参考\tools_spec`）：`matlab -batch spec_v2_check -logfile spec_v2_check_run.txt`，退出码 0。输出 `spec_v2_check_output.txt`：零位点 J2(60,200,0) J3(310,200,0) W(530,240,0) F(600,240,0) TCP(700,240,0)；L3=223.6068，φ=10.3048°；两个代表位姿各 8 组解析解，回代位置误差 ≤3.8e-13 mm；选中的前方/肘上解均在限位内；轨迹 min|sin q5|=0.4956、腕心距 J1 轴 ≥320.16 mm、min|sin(q3+φ)|=0.9256、ψ∈[42.5°,46.9°]。这是发布前预检，不代替 3a 验收。
- 命令：`matlab -batch draw_skeleton_v2 -logfile draw_skeleton_v2_run.txt`。
  - 第 1 次：报错，text 调用多了空参数（第 65 行）；删除该行。
  - 第 2 次：成功，但标题位置错乱，`SPEC_3a` 的下划线被 TeX 解释；画面横纵比例不一致（约 1.16 倍）。改为 daspect 固定比例、annotation 标题、Interpreter none。
  - 第 3 次：比例仍不对（2400×1650 的不可见窗口超出屏幕）；窗口改为 1200×825、导出 200 dpi 后比例正确（目测核对 d1/a2 像素比与俯视圆）。
  - 第 4 次：移动重叠标注。退出码 0，输出 `参考\skeleton_reference.png`（2344×1567）和 `.svg`。
- 我第一次用 PowerShell 写日志的命令因中文弯引号被当作字符串定界符而解析失败（未执行任何写入），改用文件写入工具写本日志。

## 3a 运动学验收与驱动初选（2026-10-30）

- 用户回复“继续”，未另选内部深度，沿用 SPEC 第 9 节的“外观 + 关键传动”。
- 新增 03_六轴\kinematics\：params_6r、fk_6r、ik_6r、tree_6r、mass_model_6r、rne_6r、run_3a（.m）。
- 命令（cwd kinematics）：matlab -batch run_3a -logfile run_3a_console.txt。
  - 第 1 次：退出码 1。检查 1–4a 已通过；4b 设置 inverseKinematics GradientTolerance=1e-14 报错（须 > 1e-14）。原始输出保存为 results\run_3a_console_fail1_gradtol.txt。修复：GradientTolerance/StepTolerance 改为 1e-13（数值求解器参数，不是 SPEC 阈值）。
  - 第 2 次：退出码 0，24 s，ALL SPEC 3a CHECKS PASS。零位误差 1.1e-16 m；方向检查 PASS；逆解 1000 位姿/6384 组解，回代 7.0e-16 m、2.1e-15 rad，原 q 全部找回；rigidBodyTree 对比 2.3e-16 m；数值 IK 20/20 收敛且与解析解集合吻合（最大 2.2e-7 rad）；轨迹奇异指标 0.496/0.926/0.320 m；ψ 42.45–46.91°；自写 RNE 与 inverseDynamics 差 4.4e-15 N·m。
  - 驱动需求（安全系数 2，估算质量）：M1 1.32、M2 14.08、M3 8.22、M4 2.46、M5 2.46 N·m；M6 按点质量模型为 0，需按夹爪惯量另估。
- 自定判据（SPEC 未给数值）：4b 收敛解与解析解 < 1e-4 rad；5 奇异裕度 |sin| > 0.1、腕心离 J1 轴 > 0.05 m；7a 1e-9 N·m。均在 3a_report.md 中注明。
- 已查看 3 张结果图：工作空间、奇异指标、力矩曲线与文本结果一致。
## SPEC v2.1 速度、3b 零件、3c 装配（2026-10-30 夜间，用户：按我的思路继续，早上 8 点检查）

- SPEC 增加第 5a 节最大关节速度（J1–J3 60°/s，J4–J6 90°/s，用户同意的建议值）；kinematics\drive_select_3a.m 退出码 0，输出 results\3a_reducer_preselection.csv。
- 3b 命令（cwd 03_六轴\cad，powershell.exe 5.1）：run_cad.ps1 -Mode parts。
  - 第 1 次：退出码 1，forearm 第 8 个凸台（M5 支架 z 18–42）失败：与小臂管 r18 仅线接触。前 10 个零件已成功。日志保存为 cad_parts_log_fail1_bracket.txt。修复：支架从 z = 16 起。
  - 第 2 次：退出码 0，17 个零件全部通过包围盒核对（偏差 0.000 mm），材料为 6061 合金和 AISI 1020（电机）。
- 3c：run_cad.ps1 -Mode assembly 退出码 0，25 个配合全部成功，WhatsWrong=0，零位偏差 0。run_cad.ps1 -Mode check -Arg1 all 退出码 0：
  - 第一轮：所有位姿 elbow/forearm 干涉 624 mm³（M5 支架伸入肘壳）；q5=±120° wrist/forearm 干涉 796 mm³（横梁）；q2=-45 且 q3=-150 折回撞进底座。第一轮结果保存为 interference_all_run1.csv 和 views_run1\。
  - 修改：支架 x 从 30 起；横梁后移到 164–178 mm。零件、装配、检查全部重跑，退出码均为 0。12/13 个位姿零干涉，只剩组合限位角（交用户决定，未擅自改 SPEC）。
- 动力学：kinematics\run_3b_dynamics.m。第 1 次退出码 1：RNE 与 rigidBodyTree 相差 7.5e-4 N·m，原因是 tree_6r 丢了夹爪惯量；输出保存为 results\run_3b_dynamics_console_fail1_gripperInertia.txt。修复后退出码 0，相差 8.9e-15。惯性积符号经曲柄主轴判定为 s=-1，与阶段 1 一致。M2 需求 18.26 N·m（估算 14.08）。
- 修改 tree_6r 后重跑 run_3a：退出码 0，3a_results.txt 与修改前除时间戳外逐行相同（修改前的副本保存为 3a_results_run2.txt）。
## 3d Simscape 交叉验证（2026-10-30 夜间）

- 新增 03_六轴\simscape\build_arm6.m、verify_arm6.m。命令（cwd simscape）：matlab -batch build_arm6；matlab -batch verify_arm6。
  - build 第 1 次：退出码 1，结构体字段不一致（build_arm6_run_fail1_struct.txt）；修复后退出码 0。
  - verify 第 1 次：退出码 1。负载 0 时 A 已一致；负载 0.5 时 A 误差 76 %、B 漂移 3.1。原因：PointMass 不使用 CenterOfMass，负载落在 W。原始输出保存为 *_fail1_pointmass.*。修复：负载挂在 TCP 坐标系。
  - verify 第 2 次：退出码 0。A 最大相对误差 4.2e-13 %（判据 0.1 %），TCP 6.5e-16 m（判据 1e-9）；B 5 s 能量漂移 3.0e-8（判据 1e-5）；C 1 s 内 |Δq| ≤ 1.1e-8 rad。
  - shadowing 警告：which -all arm6 只有本目录模型（which_arm6.txt）。
- Mechanics Explorer 截图未做（需 GUI 窗口），已在 3d_report.md 中注明。
## 3e 任务轨迹、控制对比、电机校核（2026-10-30 夜间）

- 新增 03_六轴\control\：task_traj_6r、ref_6r、ctrl6、build_ctrl_model、run_3e（.m）；arm6_ctrl.slx 由 simscape\arm6.slx 复制后修改，原模型未改动。
- 命令（cwd control）：matlab -batch build_ctrl_model（退出码 0）；matlab -batch run_3e（后台运行，退出码 0）。
- 轨迹：9.60 s 抓放循环，各关节峰值速度/限值 ≤ 0.995，限位、奇异裕度、ψ 窗口通过；竖直段偏离直线 5.0 mm（已注明局限）。
- 控制（名义负载 0.25 kg，实际 0/0.25/0.5 kg，增益固定，无饱和）：PD 终值 76–97 mm；PD+G 名义 0.021 mm，偏差 16–22 mm；CT 名义 < 1e-6 mm，偏差约 13 mm。
- 电机：9 次运行电机侧峰值 / 3b 需求 = M1 0.66、M2 0.38、M3 0.39、M4 0.18、M5 0.13，PASS。
- cad：新增 run_cad.ps1 -Mode section（退出码 0），导出 Z 平面纯图形剖视图 2 张；装配体保存标志 False。
## SPEC v2.2 软限位（2026-10-30 早，用户选择“Add soft limit”）

- SPEC 新增第 5b 节：W、TCP 世界 Y ≥ 80 mm（容差 1e-9 m），单关节范围不变。params_6r 增加 ySoft；新增 kinematics\soft_limit_6r.m、scan_soft_limit.m。
- 命令（cwd kinematics）：matlab -batch scan_soft_limit -logfile results\scan_soft_limit_console.txt。
  - 第 1 次：退出码 0。抓取位姿（Asm6.cs 中 q 四舍五入到 1e-4°）显示余量 −1e-6 mm、判为违反；这是取整造成的。输出保存为 results\scan_soft_limit_console_run1.txt。改为另用精确逆解核对抓取、放置（余量 −1.4e-17 m，通过）。
  - 第 2 次：我在命令后接了 Select-Object -First 25，管道被提前截断，报退出码 255；控制台文件末尾已有 DONE。为得到真实退出码，去掉截断后重跑：退出码 0。
  - 改图标题后第 4 次：退出码 0，soft_limit_cad_poses.csv 哈希不变。
  - 结果：可用区域 72.3 %（任意工具方向 57.3 %）；q2=-45,q3=-150 和 q2=-45,q3=0（W 在 −104 mm，低于桌面）都被排除。
- 命令（cwd cad，powershell.exe 5.1）：run_cad.ps1 -Mode checklist -Arg1 ..\kinematics\results\soft_limit_cad_poses.csv -Arg2 softlimit（新增 Asm6.CheckList、MinY），退出码 0，输出 interference_softlimit.csv、checklist_softlimit_console.txt。
  - 56 个位姿位姿偏差 ≤ 1.4e-13 m；与底座、转台无干涉；运动零件最低 32.9 mm。
  - 10 个位姿有肘部自碰撞（夹爪或 M5 碰大臂，q3 ≤ −120° 且手腕大角度）。未擅自修改，交用户决定。
- 3e（cwd control）：task_traj_6r 增加路点软限位检查，run_3e 增加全轨迹检查。重跑前备份 *_before_softlimit.*；matlab -batch run_3e -logfile run_3e_console.txt，退出码 0，软限位 PASS（最小余量 −1.4e-17 m，在抓取点）；summary_3e.csv 与重跑前逐行相同。
## 腕部软限位 S3（2026-10-30 上午，用户选择“Add wrist soft limit”）

- 快速自碰撞扫描：Asm6.BodyScan（临时实体 + ApplyTransform + 布尔求交），用 69 个位姿与 IDM 对照，最大差 0.09 mm³，接触不误报（bodyscan_validation.csv）。
- 命令（cwd kinematics）：matlab -batch "selfcol_poses('map')"，退出码 0，7752 个位姿（q1=0，q2=60°；已核实碰撞与 q2 无关）。
- 命令（cwd cad，powershell.exe 5.1）：run_cad.ps1 -Mode bodyscan -Arg1 ..\kinematics\results\selfcol_map_poses.csv -Arg2 map，后台运行，退出码 0，用时 4641.6 s，428 个位姿碰撞，保存标志 False。输出 bodyscan_map.csv、bodyscan_map_console.txt。
- 命令（cwd kinematics）：matlab -batch "selfcol_map_view(fullfile('..','cad','bodyscan_map.csv'))" > results\selfcol_map_view.txt，退出码 0。
  - M5 碰大臂：只与 q3、q4 有关；q3 ≤ −115° 时 q4=90° 碰，q3 ≤ −145° 时 q4=60–120° 都碰；q3=−110° 起无碰撞。
  - 夹爪碰大臂：q3 ≤ −140°，q4=0 且 q5 ≤ −90°（−140° 时 ≤ −105°），或 q4=−180 且 q5 ≥ 90°。
  - q3 ≥ −110° 全部无碰撞。
- selfcol_poses 增加 'refine'（2959 个位姿，细化两个碰撞区）；'verify' 改为 5000 个 q3∈[−150,−90] + 1000 个 q3 全范围，固定种子，在限位确定前生成。命令 matlab -batch "selfcol_poses('refine'); selfcol_poses('verify')"，退出码 0。
- 命令（cwd cad）：后台依次运行 bodyscan refine、bodyscan verify。- 命令（cwd cad）：后台依次 run_cad.ps1 -Mode bodyscan，refine（2959 个，1787.7 s，535 个碰撞）、verify（6000 个，4480.1 s，503 个碰撞）；两者退出码 0，保存标志 False。
- 细扫边界：M5 在 q3 ≤ −112.5° 时 q4 ∈ [80, 100]…[57.5, 122.5]；夹爪在 q3 ≤ −137.5° 且 |q5| ≥ 80° 时碰撞。
- 定 S3（params_6r 的 s3a、s3b；新增 kinematics\selfcol_limit_6r.m）：S3a q3 < −105° → q4 ∉ (45°, 135°)；S3b q3 < −130° → |q5| ≤ 65°。
- 命令（cwd kinematics）：matlab -batch selfcol_check -logfile results\selfcol_check_console.txt。
  - 第 1 次：退出码 1，cellfun 未设 UniformOutput=false（脚本错误）。原始输出保存为 results\selfcol_check_console_fail1.txt、selfcol_check_fail1.txt。
  - 第 2 次：退出码 0。verify 6000 个中 S3 内 4337 个，碰撞 0；503 个碰撞全在 S3 外；map、refine 中 S3 内也都无碰撞；布尔错误 0。验收通过。
- SPEC 升为 v2.3（第 5b 节加 S3a/S3b）。task_traj_6r 加路点 S3 检查，run_3e 加整条轨迹 S3 检查。
- 命令（cwd control）：matlab -batch run_3e -logfile run_3e_console.txt，退出码 0；S3 PASS（q3 −122.55…−90°，q4 = 0）；summary_3e.csv 与上一版相同（上一版在提交 c9a39d2 中）。
- 用户在 SolidWorks 中看到机械臂“只有一半”：原因是窗口小、视图放大，手臂伸出视区被特征树挡住，模型本身完整。已最大化窗口并“整屏显示全图”（仅视图操作，未改文档）。
- 用户选择“全面升级外观并重跑全部”，在升级前先提交 S3 基线。

## 外观升级 v2（2026-10-30 中午，用户选择“全面升级并重跑全部”）

- 起因：用户说 SolidWorks 里机械臂“只有一半、画得太简单”。“一半”是视图问题（见上）；“简单”是零件全部由方块、圆柱拼成，圆弧用折线近似（显示出棱线），电机为星形滚花。
- 先提交 S3 基线 28479b5，再改外观。约束：关节轴线、尺寸、全部配合圆柱面（半径、位置）不变；包络不超出旧零件，或只进入已核实无冲突的区域。
- Prim.cs：新增 Seg（直线/真圆弧）、Hull2（两圆外公切线轮廓）、RoundPoly/RoundRect（圆角多边形）、按几何选边倒圆 Fillet、零件颜色 Colour（8 位 RGB）。Robot6.cs：重写 17 个零件外形；BuildParts 可只建部分零件到暂存目录；失败时关闭本次新建、未保存的零件文档；按完整路径关闭文档。
- 外形要点：底座圆角方板 + 4 个安装孔 + 裙边；转台圆角立柱 + 泪滴形 J2 侧板；电机改为方法兰 + 光滑机身 + 后盖 + 编码器凸台；大臂“狗骨头”形（两端毂 r25，杆 r15，r10 过渡圆角，长圆减重孔）；连杆开减重槽；肘部顶部圆角；小臂 D 形腕叉 + 皮带护罩（含盖板，M5 装在盖板上）；法兰 6 个螺栓孔；夹爪圆角掌 + 渐细手指。配色：白色外壳、石墨色底座和夹爪、黑色电机、橙色平行四边形连杆、银色法兰。
- 暂存试建（cwd cad，powershell.exe 5.1，run_cad.ps1 -Mode parts -Arg1 staging_v2 [-Arg2 零件列表]）：
  - 第 1 次：退出码 1，FeatureFillet3 用选项 1（仅传播）返回 null（staging_build1_fail_fillet_console.txt）。失败留下的未保存试建文档“零件46”经包围盒核对确为本次大臂，已关闭。另有“零件11”（包围盒与旧小臂相同，似为 3b 时期遗留的未保存试建文档），有未保存修改，未动。
  - 第 2 次：选项改为 195（传播+统一半径+附加边+保留特征），倒圆成功；颜色用 IModelDoc2.MaterialPropertyValues 读回不符，退出码 1（staging_build2_fail_colour_console.txt）。改用 Extension.SetMaterialPropertyValues。
  - 第 3、4 次：读回值被量化为 8 位（0.92 → 234/255，截断而非四舍五入），容差先设 1e-6、再设 0.5/255 都不符，退出码 1（staging_build3/4_*）。没有再放宽容差，改为把颜色直接定义成 8 位整数值。
  - 第 5 次：3 个零件成功。第 6 次全建：大臂另存失败 e=1（暂存里已有同名文件）。第 7 次清空暂存时文件被占用、底座另存失败：原因是 CloseDoc 只按标题关闭，同名零件（cad 中装配体引用的那份）存在时没有关掉暂存文档。改为按完整路径关闭；暂存文档均无未保存修改，按路径关闭。git 核对 cad 下零件文件未被改动。
  - 第 8 次：17 个零件全部成功，包围盒与设计偏差 0.000 mm。
- 质量对比（kg，旧→新）：总 11.446 → 11.129（−2.8%）；小臂 0.485 → 0.569（+17%，皮带护罩）；M1 0.879 → 0.705；连杆 0.112 → 0.079；其余变化在 ±15% 内。
- 旧视图、massprops、干涉和扫描结果另存到 cad\v1_primitive\（旧零件文件在提交 28479b5 中）。
- 原位重建：run_cad.ps1 -Mode parts，退出码 0（先关闭无未保存修改的 robot6.SLDASM）。
- 装配：run_cad.ps1 -Mode assembly，退出码 0：25 个配合全部成功，零位偏差 0，WhatsWrong 0。
- 检查：run_cad.ps1 -Mode check -Arg1 all，退出码 0：13 个位姿中只有 q2=−45°、q3=−150° 有干涉（与 v1 相同，已被 SPEC 5b S1/S2 排除），其余 12 个为 0；视图已重新导出。
- 后台：3b → 3d（build/verify）→ 3e 依次重跑；同时 SolidWorks 重做粗扫 bodyscan map。
- 下游重跑（后台，依次）：cwd kinematics matlab -batch run_3b_dynamics -logfile results\run_3b_dynamics_console.txt；cwd simscape build_arm6（build_arm6_run.txt）、verify_arm6（verify_arm6_run.txt）；cwd control build_ctrl_model（build_ctrl_run.txt）、run_3e（run_3e_console.txt）。全部退出码 0。
  - 3b：运动链 6 刚体 6.905 kg；需求 M1 1.61、M2 17.83（v1 18.26）、M3 8.90（v1 8.62）、M4/M5 2.17 N·m。
  - 3d：A 最大相对误差 4.2e-13 %（判据 0.1 %），TCP 4.6e-16 m；B E0 = 17.59 J，5 s 漂移 1.4e-8（判据 1e-5）。PASS。
  - 3e：轨迹、S1/S2、S3 全部 PASS；PD+G 名义终值 0.022 mm；电机峰值比值 M1 0.67、M2 0.38、M3 0.39、M4 0.18、M5 0.13，PASS。
- 自碰撞粗扫 map 进行中；前 1580 个位姿（q3 ≤ −135°）：290 个碰撞（v1 同范围 1632 个中 292 个），S3 内碰撞 0。
- 用户看到 v2 后要求“整体再高级一点、酷炫”，选择“协作机器人风 + 高级渲染”。停止 v2 粗扫（2455 / 7752 个位姿，部分结果改名为 bodyscan_map_v2_partial_stopped.csv，控制台同名 _console.txt）；bodyscan_map.csv 用 git 恢复为 v1 提交版本。暂存目录的试建零件文件已删除（均已关闭，日志保留）。
- 提交 v2 作为中间基线（S3 未在 v2 上复扫，报告中注明）。

## 外观 v3（协作机器人风，2026-10-30 下午，进行中，用户中途要求暂停）

- 用户选“协作机器人风 + 高级渲染”。v2 先提交为 9a63d05（S3 未在 v2 上复扫）。
- v3：J1 外壳（r72–76，y 84–154）包住 M1（M1 缩短到 y ≤ 148）；J2 两侧鼓形罩（r25–29）包住 M2、M3；M4 外罩（r22–24，比大臂杆高 1 mm）；M5 外罩（r21–24）装在加大的皮带护罩盖板上；电机法兰改圆形；各关节加橙色点缀面（面级颜色，匹配面数须等于预期）；曲柄、连杆改石墨色。
- 暂存试建（staging_v3）：第 1、2 次 C# 变量名冲突编译失败；第 3 次小臂点缀环 r25 与护罩圆弧同半径，匹配到 2 个面而报错（检查起作用），改为 r25.5；第 4 次 17 个零件全部成功。原始输出 staging_v3_build*_fail_*.txt。
- 原位重建 + 装配：退出码 0，25 个配合，零位偏差 1.1e-16 m，WhatsWrong 0。
- 检查第 1 次：所有位姿都有 4 处干涉（转台+M1/M2/M3 约 3.2–3.4 cm³，小臂+M5 2.8 cm³）。原因：点缀环写成实心圆柱 Cyl，填满了外壳内腔，压进电机后盖。改为环形 Tube。失败结果保存为 interference_all_v3_fail1_solidaccent.csv、check_v3_fail1_solidaccent_console.txt。
- 检查第 2 次：13 个位姿中只有 q2=−45°、q3=−150°（S1/S2 已排除）干涉，其余为 0。
- 质量：转台 1.74 → 2.69 kg，小臂 0.57 → 0.67 kg，肘 0.54 → 0.61 kg，M1 0.70 → 0.42 kg。
- 用户随后发来 3 张“5 轴机械臂”参考图，要求暂停并借鉴其风格做成 6 轴。v3 尚未提交，3b/3d/3e、S3 尚未在 v3 上重跑。

## 外观 v4（参考图风格）与 SPEC v3.0 关节直驱（2026-10-30 下午）

- 用户发来 3 张“5 轴机械臂”参考图，要求借鉴其风格做成 6 轴，并说“选择高端的，决策权给你”。我选定：外露关节模组（方形步进电机 + 银色减速器 + 绿环）、银色桁架大臂、多边形底座控制舱（高度 ≤ 26 mm，低于运动零件实测最低 32.9 mm）、连杆式平行夹爪、银黑绿配色；当时 J3 保留平行四边形（不改 SPEC）。
- v4 新增 Prim.Chamfer、PlaneFaces；Robot6 重写（Stepper/RoundMotor、Octagon 等）。v3 版 Robot6.cs 另存为 cad\v1_primitive\Robot6_v3_cobot.cs.txt。
- v4 试建（staging_v4）一次成功。原位重建、装配退出码 0。检查第 1 次：q2=−45、q3=0 时 turret+upper_arm 16.459 mm³（桁架大臂从 J2 端 r25 渐缩，压到 J1 立柱顶盖）。失败结果 interference_all_v4_fail1_taper.csv、check_v4_fail1_taper_console.txt。改为杆身半高 16 + r10 过渡（计算余量约 6 mm），检查第 2 次：只剩 S1/S2 已排除的位姿。
- 用户再发参考图：“关节处是电机来驱动的，这样更美观”。说明需改 SPEC 第 9 节及影响后，用户选择“J3、J5 都改直驱”。
- SPEC v3.0：M3 装在大臂末端与 J3 同轴（b2），M5 装在腕叉 +Z 侧与 J5 同轴（b4）；取消曲柄、连杆、同步带；第 8 节第 6 项（ψ）不适用，第 7 项改为 τ_Mi = τi；运动学、尺寸、范围、阈值都不变。第一次用 PowerShell 批量替换时，中文弯引号被当作字符串定界符，脚本解析失败、未改动文件；改用编辑工具逐处修改。
- CAD：零件改为 base、turret、m1–m6、upper_arm、elbow、forearm、wrist、flange、gripper 共 14 个装配零件，外加不装配的 sign_probe（替代曲柄做惯性积符号判定）。Asm6：M3 锁在大臂上，去掉连杆配合；BodyScan 零件表加入 m3。新增 Render 模式（文档场景、透视、纯着色、按包围盒取景，展示位姿做 IDM 干涉检查）。
- staging_v5 试建一次成功；原位重建 + 装配退出码 0（零位偏差 0，WhatsWrong 0）；13 位姿检查只剩 S1/S2 已排除的位姿。
- 渲染：RealView 读回 False（本机图形设置不支持），不修改 SolidWorks 系统选项。第 1 次取景太小（views_render_run1）。调深银色后重建零件时 wrist 另存 e=1 失败，但我的命令没有在失败后停止，后面的装配和渲染用了一半新、一半旧的零件，结果作废并改名 views_render_invalid_partialparts、*_invalid_partialparts_console.txt；massprops_parts.csv 当时只写到 wrist。之后命令改为每步检查退出码。第 2 次完整重建成功（15 行 massprops），装配、渲染（lightbox、blackfloor 两个场景）退出码 0，4 个展示位姿 IDM 干涉 0。
- MATLAB：cad_mass_model_6r（M3→b2，M5→b4，符号探针），build_arm6 刚体表，mass_model_6r（3a 估算：M3 移到 J3、M5 移到 J5），run_3a（第 6 项不适用，直驱映射，指标图去掉 ψ），run_3b_dynamics、run_3e（直驱映射，去掉 ψ 窗口）。
- 后台：MATLAB run_3a → drive_select_3a → run_3b_dynamics → build_arm6 → verify_arm6；SolidWorks checklist softlimit → bodyscan validation。
- 后台 MATLAB（cwd kinematics / simscape）：run_3a（run_3a_console.txt）、drive_select_3a、run_3b_dynamics、build_arm6、verify_arm6，全部退出码 0。
  - 3a：全部检查通过，第 6 项打印“不适用”；估算需求 M2 25.68、M3 9.15 N·m。
  - 3b：惯性积符号由 sign_probe 判定 s = −1（与之前一致）；运动链 6 刚体 7.352 kg；需求 M2 31.11（v2 17.83）、M3 10.34（v2 8.90）、M4/M5 2.35 N·m；M2 电机侧 0.444 N·m @ 1000 rpm。
  - 3d：A 4.7e-12 %（判据 0.1 %），TCP 5.6e-15 m；B E0 = 18.96 J，5 s 漂移 4.8e-9（判据 1e-5）。PASS。
- SolidWorks：checklist softlimit、bodyscan validation 退出码 0。新增 kinematics\bodyscan_vs_idm.m（第 1 次两表列数不同 vertcat 报错，输出 results\bodyscan_vs_idm_v3_fail1_vertcat.txt；只取需要的列后通过）：69 个位姿 IDM 判 4 个碰撞，扫描体积差 0.000 mm³，判定 69/69 一致，布尔错误 0。
- **新问题：** IDM 复查的运动零件最低点只有 1.301 mm（M5，q3=0、q4=q5=90°），旧设计 32.9 mm。新增 kinematics\m5_table_scan.m：在 334196 个满足 S1/S2 的网格位姿上，原 M5（伸出到 z=80）最低 1.4 mm（results\m5_table_scan_z80.txt）。S1/S2 只管 W 和 TCP，管不到外伸的 M5。不是正式验收项、不改 SPEC，改设计：M5 改为扁平步进电机（伸出到 z=59，0.24 kg），复算最低 19.0 mm；同时算 M3 最低 110.6 mm。
- 第一次重跑串联命令时，步骤函数把提示文字也输出到返回值，“退出码非零”判断恒为真，只执行了重建零件就结束（parts_v5b 退出码 0）。改为 Write-Host 输出提示、只返回退出码，从装配接着跑。
- 原位重建（扁平 M5）后：装配零位偏差 0、WhatsWrong 0；13 位姿只剩 S1/S2 已排除位姿；56 个边界位姿 4 个夹爪碰大臂（q5=−120，S3b 类），与底座、转台 0 干涉，运动零件最低 20.891 mm；扫描对照 69/69 一致；渲染（blackfloor、lightbox）4 个展示位姿 0 干涉。旧 M5 时的结果另存 *_v5_m5long.*、views_render_v5_m5long。
- 后台：bodyscan map（7752 个位姿）进行中。

## v6 一体化关节模组与照片级渲染（2026-10-30 下午）

- 用户认为效果与理想差距大，要求“炫酷、精细、不要偷懒”，又发来两张参考图（模块化关节详解；白色工业机器人剖切图），并指出“电机都在关节处、没在外面，要么画小一点，不然很违和”，审美决策交给我。停止 v5 的粗扫（前 695 个位姿作废，未保留为结果）。
- 决定：一体化关节模组（电机 + 减速器 + 编码器收进与关节同轴的短鼓：银色机身、绿环、黑色端盖、银色螺钉），不再有外伸的方形电机。Prim 新增 CylFacesR、BoltCircle（带内六角的螺钉头）；Robot6 新增 JointDrive。
- 零件改动：J2 分层模组（r40 轴承环、r38 枪灰机身、绿环、r34 法兰 + 螺钉），M2 鼓 r34 与之齐平；J2 −Z 黑色端盖；J1 立柱上下两道绿环、顶面 16 颗螺钉；M3 鼓 r30（z −37…−60）、M4 鼓 r22、M5 鼓 r22（z 32…52.5）；大臂双侧板 + 长圆窗 + 撑柱 + 蓝/橙线缆 + 轮毂螺钉；肘部 J3 鼓 r30 + 绿环 + 枪灰输出法兰 + 螺钉；小臂双侧板框架 + 长圆窗 + 撑柱 + 线缆 + J4 模组（法兰、绿环、8 颗螺钉）+ J5 −Z 端盖；手腕散热环槽、轮毂螺钉；底座分层（舱体、安装板、4 根铜柱、控制板 + 3 个芯片 + 鳍片散热器、顶板、角螺钉、J1 轴承环）；夹爪销钉帽、锯齿绿垫。
- 暂存试建 staging_v6 共 8 次，前 7 次失败均为建模细节，原始输出 staging_v6_build*_fail_*.txt、cad_parts_log_fail*.txt：芯片顶面与散热片槽底同在 y=45（改 44.5）；支撑柱圆柱面实际每根 1 个（预期改 4）；顶板螺钉被 r80 轴承环盖住（移到安装板四角）；小臂侧板与颈部、横梁只端面相贴、绿环内孔与颈部只线接触，成了 2 个实体（为此给报错加了圆柱面清单，改为体积重叠）；小臂线缆面每根 1 个（预期改 1）。第 8 次 15 个零件全部成功。
- 原位重建退出码 0；装配退出码 0，零位偏差 0，WhatsWrong 0；13 位姿只剩 S1/S2 已排除位姿。（中途用户误拒绝了一次合并命令，之后分步执行。）
- 照片级渲染：Asm6 新增 ExportGlb（run_cad.ps1 -Mode glb，先用 IDM 检查位姿无干涉，再导出 GLB，复位并保存）。hero、reach、zero 三个位姿导出，干涉均 0。新增 cad\render\blender_render.py：Blender 5.2.1 后台运行，按 SolidWorks 导出的颜色把材质分类替换为物理材质（拉丝铝、黑色阳极、枪灰、自发光绿、线缆、PCB），加 Bevel 边缘高光、地面、三点布光、景深，Cycles（OptiX）+ 降噪；只改材质和场景，不改几何。正式图 cad\render\out\：hero_dark_front_left、hero_light_front_left、reach_dark_front_right、zero_dark_explode（爆炸图仅为展示，在 Blender 中沿关节轴平移零件）。每张约 25 s，退出码 0。
- 后台：SolidWorks checklist softlimit → bodyscan validation → bodyscan map；MATLAB run_3b_dynamics → m5_table_scan → build_arm6 → verify_arm6。
- MATLAB（v6）：run_3b_dynamics、m5_table_scan、build_arm6、verify_arm6 全部退出码 0。运动链 6.708 kg；需求 M2 27.29、M3 9.73、M4/M5 2.34 N·m；M5 最低 21.3 mm、M3 最低 98.6 mm（S1/S2 内网格）；3d A 1.5e-12 %、B 漂移 3.1e-8，PASS。
- Blender 特写：closeup_shoulder、closeup_wrist（后者地面过曝，未采用）、light 曝光 −0.8、low。

## 最终版（v6 + 去材料细节）重建、仿真与渲染（2026-10-30 晚）

- v6 粗扫（bodyscan map，7752 个位姿，退出码 0）：只剩夹爪碰大臂（q3 ≤ −140°，q4=0 且 q5 ≤ −90°，或 q4=−180 且 q5 ≥ 90°），M5 碰大臂已消失。粗扫结果另存为 cad\bodyscan_map_v6_design.csv（设计用）。现有 S3a/S3b 仍覆盖，**不改 SPEC**；S3a 变为保守约束。扫描对照 IDM：69/69 一致，体积差 0.001 mm³。
- 用户：“跑好了就再做最后一次整体优化”。只做去材料的细节（不会产生新碰撞）：肘部两侧和顶面凹槽 + 4 个沉孔，小臂横梁两侧凹槽，夹爪掌两侧绿色凹槽，底座 −X 面 3 个接口凹槽。staging_final 一次试建成功。
- 后台 SolidWorks：parts_final、assembly_final（零位偏差 0，WhatsWrong 0）、check_final（只剩 S1/S2 已排除位姿）、glb hero/zero（干涉 0），之后 checklist、validation、refine、verify 依次运行。v6 去细节前的 GLB 另存 cad\render\glb_v6_predetail\。
- MATLAB：run_3b_dynamics、m5_table_scan、build_arm6、verify_arm6、build_ctrl_model、run_3e，全部退出码 0。
  - 3b：运动链 6.693 kg；需求 M1 1.61、M2 27.17、M3 9.70、M4/M5 2.33 N·m。
  - 离桌：M5 最低 21.3 mm，M3 最低 98.6 mm。
  - 3d：A 5.6e-11 %、TCP 6.0e-14 m；B E0 16.67 J，漂移 2.8e-8。PASS。
  - 3e：参考轨迹（速度、限位、奇异、S1/S2、S3）PASS；PD+G 名义终值 0.030 mm，CT < 1e-6 mm；电机峰值/需求 M1 0.70、M2 0.32、M3 0.38、M4 0.09、M5 0.13，PASS。
- 动画：cad\render\export_traj.m 导出 3e 参考轨迹 24 fps（231 帧，9.6 s，S1/S2 全满足）；blender_animate.py 按 SPEC 关节原点和轴搭骨架，先与 SolidWorks hero 位姿比对（最大偏差 6.7e-8 m），再渲染 MP4。第 1 次 Blender 5 不接受 file_format=FFMPEG（需先设 media_type=VIDEO），原始输出 out\test_anim_fail1_ffmpeg_console.txt。共用外观模块 robot_look.py。这是规划关节角的运动学回放，不是 Simscape 结果。
- 最终 SolidWorks 链：checklist softlimit（56 个位姿，与底座、转台 0 干涉，最低 25.3 mm），bodyscan validation（与 IDM 69/69 一致），bodyscan refine（2959 个），均退出码 0。
- bodyscan verify 第 1 次：在第 3663 个位姿报 “ApplyTransform failed upper_arm”，退出码 1；SolidWorks 私有内存 21.6 GB。原因：每个位姿复制的临时实体没有释放，v6 零件细节多，累积到内存耗尽。前 3662 行保留为 bodyscan_verify_part1.csv（控制台 bodyscan_verify_part1_fail_memory_console.txt）。中间核对：3662 个中 S3 内 2538 个，碰撞 0；15 个碰撞都在 S3 外。
- 修正 Asm6.BodyScan：每个位姿结束后 ReleaseComObject 释放临时实体和求交结果，每 25 个位姿 GC 一次（只改内存管理，不改计算）。剩余 2338 个位姿写入 kinematics\results\selfcol_verify_poses_part2.csv。
- 续扫第 1 次（同一 SolidWorks 会话）：第一个位姿就 NullReferenceException（内存未释放、无法再复制实体），退出码 1，输出 *_fail1_*。同一方法两次失败，停下来请用户决定是否重启 SolidWorks（里面有未保存的“零件11”）。用户随后回复“继续”；此时 SolidWorks 已不在运行（已被关闭），在新启动的 SolidWorks 中续扫。
- 续扫（新 SolidWorks 会话）：bodyscan verify_part2（2338 个位姿）退出码 0，内存稳定在约 2.05 GB。合并为 bodyscan_verify.csv（6000 行，编号不重复）。
- selfcol_check 第 1 次：refine 段 strjoin 输入类型错误，退出码 1；第 2 次：readtable 把长段空单元格的配对列猜成数值，碰撞行读成缺失值，退出码 1。原始输出 results\selfcol_check*_v3_fail1/2_*。修正：新增 readScan，配对列和错误列强制按文本读。第 3 次退出码 0，但 verify 有 1 个位姿报布尔错误：verify03662（第一次扫描内存耗尽前的最后一个位姿，13 个配对全部 −1），且在 S3 内，结果无效。单独重扫（bodyscan verify_redo，退出码 0）：0 碰撞、0 错误，替换该行（替换前 bodyscan_verify_merged_before_redo.csv）。
- selfcol_check 第 4 次，退出码 0：map 7752（S3 内 6258，碰撞 0）、refine 2959（S3 内 1097，碰撞 0）、verify 6000（S3 内 4337，碰撞 0；20 个碰撞全在 S3 外；布尔错误 0）。**S3 验收通过**，S3 数值不变。v2.3 时的验收结果另存 results\selfcol_check_v2.3.txt。
- SPEC 第 5b 节补充 v3.0 最终外形复核；3b_3c_report、检查清单更新。

## 3f 工程图（2026-10-31 下午）

- 用户：“继续推进，按照你的思路来”，并问模型放在哪里（`03_六轴/cad/`：14 个零件 `.SLDPRT`/`.STEP`、`robot6.SLDASM`）。
- 新增 `cad/Draw6.cs`，`run_cad.ps1` 新增 `-Mode drawing [-Arg1 列表]`；`Asm6.cs` 新增只读的 `ZeroPoseDeviation`。探测脚本在 scratchpad：读到中文视图名（*前视/*上视/*左视/*等轴测）、GB 模板第一角投影，以及标题栏 `$PRPSHEET` 字段。第一次探测因 .ps1 无 BOM 导致中文路径乱码（已知坑 2），加 BOM 后正常。
- 编译错误：GetVisibleEntities2 需要 Component2 类型；SetProperties2 返回 void；AutoBalloon5 参数类型；Environment 与 SolidWorks.Interop 同名歧义；两次 Python 写入把 `\r\n` 写成了真换行。均为编译期错误，无运行结果。之后先用 scratchpad\compile.ps1 编译检查。
- drawing ga 第 3 次运行：内存中的 robot6.SLDASM 处于另一个姿态（q1 约 56°，有未保存修改，偏差 0.498 m）。保护检查生效，未出图。只读读取各零件位置确认是用户拖动所致；**经用户同意**，不保存关闭 robot6（磁盘文件仍是零位），从磁盘重新打开。
- 第 4/5 次：NullReference（绘图视图的组件不带变换），改为从装配体的同名组件取变换，并加出错时写报告。第 8 次退出码 0，5 个尺寸正确。之后在图面上修正：
  - 比例栏显示 1:5：第一个视图插入时 SolidWorks 自动改了图纸比例。改为插入视图后重设图纸比例并让视图跟随图纸，读回核对。
  - 明细栏代号和名称是占位符：按每行的零件填写（GetComponents2）。
  - J2 高度从底座倒角边量成 192：改为从桌面平面 y = 0 量，结果 200 = d1。
  - Ø 在 GB 字体中显示成 Θ：改用 `<MOD-DIAM>`。
  - 布局：总装图 1:3，等轴测 1:8，序号放在等轴测图上方。
- 零件图第 1 次：小臂“总长”找不到 r25 的叉耳圆弧，失败 1 项。原因是我的预期值写错：外端被 r26.5 的 J5 轴承环挡住，真实总长 = 28 + 220 + 26.5 = 274.5。改为标轴承环，预期 274.5（不是放宽阈值）。法兰等轴测图 2:1 压到标题栏，改为 1:1。
- 最终 `run_cad.ps1 -Mode drawing` 退出码 0：4 张图，25 个尺寸全部一致（`cad/drawings/drawings_report.txt`）。所有中间运行的控制台输出保留在 `cad/drawing_*_console.txt`；被覆盖的上一轮图另存 `cad/drawings/prev/`（26 个文件，11 MB，不提交）。
- Mechanics Explorer 截图：新增 `simscape/preview_arm6.m`（先确认 results_3d 为 PASS，再用验证 B 的姿态 [20 40 −80 30 50 0]° 和 m_p = 0.5 kg 打开 Explorer，不保存模型）。`matlab -desktop -r preview_arm6 -logfile preview_arm6_log.txt` 已到 PREVIEW_READY。computer-use 申请 MATLAB 操作权限时用户拒绝，所以没有操作界面、没有截图；MATLAB 会话保持打开，截图待用户决定。

## Mechanics Explorer 截图（2026-10-31 晚）

- 用户回复“允许你操作 MATLAB”。computer-use request_access 授权 MATLAB R2024b；窗口实际由 `bin\win64\matlab.exe` 持有，再授权该进程。
- `open_application Matlab` 意外启动了第二个 MATLAB 实例（只显示正在初始化，无任何用户文档）；立即点其关闭按钮退出，进程列表核对只剩原会话（PID 24836）。原会话窗口被最小化，用 user32 SetForegroundWindow 只读恢复到前台（scratchpad\win.ps1），未改动系统设置。
- 原会话中 Mechanics Explorer 停靠在 MATLAB 桌面内，显示 arm6 验证 B 初始姿态。操作：最大化 MATLAB 窗口 → MECHANICS EXPLORERS 选项卡 → View convention 由 Z up (XY Top) 改为 **Y up (XY Front)**（build_arm6.m 重力为 [0 −9.81 0]）→ View → Standard Views → Isometric View → View → Fit to View。坐标三角确认绿色 Y 轴向上。时间 0。
- 截图工具返回 JPEG 帧（1389×868），原样复制为 `simscape/mechanics_explorer_Yup_source.jpg`（SHA256 455DEEB7…26D1）。新增 `simscape/convert_explorer_shot.m`：`matlab -batch "convert_explorer_shot"` 退出码 0，输出 `simscape/convert_explorer_shot_console.txt`：PNG 1389×868、24 位真彩色，像素与解码后的 JPEG 完全一致（控制台中文路径为 CP936 乱码，不影响结果）。
- arm6.slx 未保存（Simulink 标题 `arm6 *` 只是预览脚本写入模型工作区所致）；MATLAB 会话保持打开。
- 更新 `simscape/3d_report.md`（新增截图一节）和检查清单。

## 积分与负载辨识控制器（2026-10-31 晚）

- 用户选择“加积分/负载辨识控制器”。设计两种控制器，新增参数事先按规则定，不按结果调：
  - PID+G：Ki = diag M·4ωn³/27，每关节极点 −ωn/3（二重）、−4ωn/3。
  - 自适应：Slotine–Li，只辨识末端负载质量；Λ = Kp/Kd = ωn/2；γ 按起始姿态重力回归量取 ωa = ωn/4。
  - Kp、Kd、名义负载 0.25 kg、实际负载 0/0.25/0.5 kg、无饱和，都与 3e 相同。
- 新文件：
  - `control/build_ctrl4_model.m`：由 `simscape/arm6.slx` 生成 `arm6_ctrl4.slx`，加 7 维控制器状态的 Integrator 回路和 ctrl_state 记录；`arm6_ctrl.slx` 不动。
  - `control/ctrl6x.m`，模式 2/3 同 ctrl6，4 = PID+G，5 = 自适应。
  - `control/body_terms_6r.m`：用 Christoffel 符号计算 M a + C v + G。
  - `control/run_3e4.m`。
- `matlab -batch build_ctrl4_model` 退出码 0，输出 BUILD_CTRL4=PASS（`build_ctrl4_run.txt`）。
- `matlab -batch run_3e4` 退出码 0（后台运行，控制台 `run_3e4_console.txt`，结果 `results_3e4.txt`、`summary_3e4.csv`、`tcp_error_3e4.png`、`mhat_3e4.png`）：
  - 自检 PASS：v = q̇ 时与 RNE 相差 ≤ 5e-16 N·m；负载线性；|xᵀ(Ṁ−2C)x|/|Ṁ| ≤ 1.5e-9。
  - 新模型中 PD+G、CT 与 summary_3e.csv 相差 ≤ 4.5e-7 mm。
  - PID+G：RMS 8.5/7.7/8.4 mm，终值 0.92/1.27/1.51 mm。
  - 自适应：RMS 1.95/<1e-6/1.87 mm，终值 < 1e-6 mm，m̂ 终值 0.000000/0.250000/0.500000 kg。
  - 电机峰值都在 3b 需求以内（PASS，最大比值 M1 0.755）。
- 控制台有 readtable VariableNamingRule 警告（CP936 乱码），只涉及列名，读取的需求值与 run_3e 相同。
- 更新 `control/3e_report.md` 和检查清单。

## 笛卡尔直线接近（2026-10-31 晚）

- 用户回复“按照你推荐的来”，即上一轮推荐的第一项：笛卡尔直线接近。SPEC 没有规定插补方式，不涉及 SPEC 修改。
- 修改与新增文件：
  - `control/task_traj_6r.m`：新增可选参数 `'cartesian'`，不带参数时与原来完全相同。
  - `control/ref_6r.m`：对标记为 cart 的段做逐点 IK，再由雅可比求 q̇、q̈；新增可选参数 kseg，用于强制指定段号。
  - `control/ctrl6x.m`：补上模式 1（PD）。
  - 新增 `control/run_3e5.m`。
- 试算（`traj_cart_probe_console.txt`，退出码 0）：笛卡尔段时长仍为 0.55 s，关节插补轨迹的段时长不变。
- `matlab -batch run_3e5` 退出码 0（后台运行，控制台 `run_3e5_console.txt`）：
  - 参考轨迹核验 PASS：直线偏差 2.5e-13 mm（原 5.019 mm），姿态偏差 1e-15 rad，连续性 8.9e-16 rad，导数一致性 2.4e-9 / 2.8e-8；速度、限位、奇异余量、S1/S2、S3 都满足。
  - 15 次闭环仿真：名义负载下 CT 和自适应误差 < 1e-6 mm；自适应终值 < 1e-6 mm，m̂ 精确收敛；其余控制器与关节插补时基本相同。
  - 电机 PASS（M2 峰值 9.041 N·m，比值 0.333）。
- readtable 显式 'modify' 后仍有列名警告，数值不受影响。
- 更新 `control/3e_report.md` 和检查清单。

## M6 选型（2026-10-31 晚）

- 用户回复“做 M6 选型”。SPEC 中负载是 TCP 点质量，J6 力矩约为 0，所以增加选型用负载假设（不改 SPEC）：0.5 kg、Ø60 × 50 mm 圆柱、质心偏离 J6 轴 e = 0/10/20 mm，设计工况取 10 mm。
- 新增 `kinematics/m6_sizing.m`。`matlab -batch m6_sizing` 退出码 0（`results/m6_sizing.txt`、`.csv`、`_console.txt`）。
  - 工况：3e 关节插补和笛卡尔两种轨迹、J6 单独转 180°（限速）、静态最坏。
  - 设计工况需求（SF2，下限 0.05）：0.0988 N·m @ 15 rpm；e = 20 mm 时 0.197 N·m。
- 网上查询产品数据：maxon 官网产品页（GPX 22 二级 21:1：L1 26.4 mm、0.7 N·m；三级 111:1：L1 32.2 mm、1.2 N·m；ECX FLAT 22 L：28.8 mN·m、6.82 g·cm²）。电机长度官网产品页没有给出，按系列范围 14–21.2 mm 两端核对。Faulhaber 2214 BXT 只有经销商数据，仅作参考。
- 新增 `kinematics/m6_candidates.m`。`matlab -batch m6_candidates` 退出码 0（`results/m6_candidates.txt`）：
  - 两种组合的力矩、转速余量都很大；
  - 但总长 40.4–47.6 / 46.2–53.4 mm，都超过现有腕壳的 37 mm。按 SPEC 第 9 节停下报告；
  - 内孔加深进 J5 轮毂后有 52 mm，推荐的二级方案可以放下。
- 写 `kinematics/m6_report.md`，更新检查清单。未改 CAD，等用户决定。

## M6 内孔加深与重跑（2026-10-31 晚，进行中）

- 用户回复“加深内孔并重跑”。
- 修改 `cad/Robot6.cs`：
  - wrist 增加 CutCyl(X, r 11.5, x 10–25)，把内孔加深进 J5 轮毂，离 J5 轴（r 8）留 2 mm 壁。r 11.5 在 x < 22 处全部落在轮毂内（x² + y² ≤ 25²），外形不变。
  - m6 改为 Ø22 × 47.6 mm（x 12.4–60，按电机最长型号），输出轴 r 4、x 60–62。
- `m6_candidates.m` 修正可用长度的定义：机身前端在壳体端面 x = 60，不是法兰 x = 62。改前 35 mm，加深后 50 mm。
- 暂存试建：`run_cad.ps1 -Mode parts -Arg1 staging_v7 -Arg2 wrist,m6` 退出码 0（`staging_v7_console.txt`）。wrist 0.2813 → 0.2653 kg，m6 0.1573 → 0.1437 kg。
- 中途应用退出过一次（此时只完成了试建；MATLAB 会话随之关闭）。
- 新增 `cad/rerun_v7_cad.ps1`（依次执行原位重建零件 → 装配 → check all → section → checklist softlimit，遇到失败即停）。
  - 第 1 次：parts 退出码 1，报 “robot6.SLDASM has unsaved changes”，零件未重建。
  - 但 BuildParts 在检查前已打开 massprops_parts.csv，把它截断成只剩表头。截断文件和日志保存为 `parts_v7_fail1_unsaved_asm_*`，然后用 git 恢复 massprops_parts.csv 和 cad_parts_log.txt。
- 只读探测（scratchpad\probe_asm.ps1）：
  - robot6.SLDASM 和 14 个零件在内存中都带未保存标志；
  - 另有两个未保存、无路径的工程图“工程图2”“工程图3”；
  - robot6 零位偏差 1.1e-16 m（仍在零位）。
- 这些不是本次运行产生的，可能是用户的操作。没有关闭任何文档，停下来请用户决定。
- 修正 Robot6.BuildParts：装配体和零件的未保存检查提前到打开任何输出文件之前，避免再次截断 massprops_parts.csv（只改检查顺序）。
- 用户回复“我先处理工程图”，随后又回复“你来处理”。我准备先把工程图2/3 备份到 `cad/user_unsaved_backup_20261031/`，再不保存关闭 robot6 和零件。该操作被权限检查判为不可逆，未执行；改为请用户手动关闭。
- 用户依次回复“已关闭，继续”和“robot6 已关闭”。只读探测：第一次时工程图2/3 已关闭，但 robot6 仍有窗口；第二次 SolidWorks 已完全退出（MK_E_UNAVAILABLE，无 SLDWORKS 进程）。
- `rerun_v7_cad.ps1` 第 2 次运行（自动启动 SolidWorks），全部退出码 0：
  - parts：原位重建全部零件和 STEP。质量表与基线比较，只有 wrist 0.28132 → 0.26526 kg、m6 0.15725 → 0.14374 kg 两行数值变化，其余零件的数值相同。
  - assembly：25 个配合全部成功，零位偏差 0，WhatsWrong 0。
  - check all：12 个位姿干涉 0。只有已被 S1/S2 排除的 q2 = −45°、q3 = −150° 位姿体积变化（29 → 27 对，涉及 wrist、m6）。
  - section：剖视图已重新导出。
  - checklist softlimit：`interference_softlimit.csv` 与基线逐字节相同。
- 后台 MATLAB 链 `03_六轴/rerun_v7_matlab.ps1`（状态 `rerun_v7_matlab_status.txt`，各步控制台 `*_v7_console.txt`），11 步全部退出码 0：
  - run_3b_dynamics：需求 M2 26.86（原 27.17）、M3 9.53、M4/M5 2.30 N·m；自写 RNE 与 rigidBodyTree 相差 7.1e-15。
  - m5_table_scan。
  - build_arm6、verify_arm6：A 最大相对误差 5.6e-11 %，TCP 6.0e-14 m；B 漂移 3.16e-8；3D_VALIDATION=PASS。
  - build_ctrl_model、run_3e：参考轨迹核验 PASS，电机 PASS。
  - build_ctrl4_model、run_3e4：自检 PASS，自适应 m̂ 精确收敛，电机 PASS。
  - run_3e5：参考轨迹核验 PASS，电机 PASS。
  - m6_sizing、m6_candidates：需求不变，0.0988 N·m；可用长度 50 mm，推荐组合可以放下。
- m6_sizing 输出中的空间说明改为 v7 尺寸后重跑，退出码 0（`kinematics/m6_sizing_v7_console.txt`）。
- `bodyscan_vs_idm`（cwd kinematics）退出码 0：69 个位姿与 IDM 的是否碰撞判定 69/69 一致，体积差最大 0.001 mm³，布尔错误 0。
- S3 验收重扫 `rerun_v7_scan.ps1`：
  - 先保留 v6 结果为 `bodyscan_validation_v6.csv`、`bodyscan_verify_v6.csv`；
  - validation 退出码 0；
  - verify 在第 3362 个位姿报 NullReferenceException，退出码 1（22:34），SolidWorks 进程随之消失。前 3361 行保存为 `bodyscan_verify_v7_part1.csv`，控制台保存为 `bodyscan_verify_v7_part1_fail_console.txt`。
  - 剩余 2639 个位姿写入 `kinematics/results/selfcol_verify_poses_v7_part2.csv`，在新的 SolidWorks 会话中续扫（tag verify_v7_part2）。这是本轮第一次失败；如果续扫再失败，就停下报告。
- 续扫：`run_cad.ps1 -Mode bodyscan -Arg1 ..\kinematics\results\selfcol_verify_poses_v7_part2.csv -Arg2 verify_v7_part2` 退出码 0，共 2639 个位姿，9 个碰撞，用时 1169 s，内存约 2 GB，保存标志 False。
- 与 part1 合并为 `bodyscan_verify.csv`（6000 行，编号不重复）。
- `selfcol_check`（cwd kinematics）退出码 0（`results/selfcol_check_v7_console.txt`）：verify 6000 个，S3 内 4337 个，碰撞 0；20 个碰撞全在 S3 外；布尔错误 0。**S3 验收通过**。
- 与 `bodyscan_verify_v6.csv` 逐个位姿比较：碰撞对数、总体积（差 0 mm³）、配对列表全部相同，外形未变得到确认。
- 工程图：`run_cad.ps1 -Mode drawing` 退出码 0（`drawing_v7_console.txt`）：总装 10.568 kg，明细栏中腕部壳体 0.27 kg、J6 电机 0.14 kg，25 个尺寸 0 失败。上一版图由 Save 自动另存到 `drawings/prev/`。
- 更新 m6_report（决定与实施，以及长度定义从 37/52 mm 改为 35/50 mm）、3b_3c_report、3d_report、3e_report、检查清单。照片级渲染未重做（外形不变）。`cad/staging_v7/` 是试建产物，不提交。
## 清理不必要的文件（2026-11-01，用户要求）

- 用户要求“把这个文件夹里面不必要的文件删去”。范围选择：中间产物加上已提交的失败记录和旧版备份；用户自己的文件全部保留。这里有意偏离 AGENTS.md 中“原始诊断与失败结果保留”的规则，由用户明确选择。
- 范围只限 `03_六轴`。00/01/02 是前几个阶段的归档（01 的 validation_STEP_inertia 不得删除；阶段 2 还要核验 01 的哈希），没有动。`参考/`（SPEC 历史）也没有动。
- 从 git 移除 201 个已提交文件（`git rm`）：
  - 各版本的失败和调试控制台：`*_fail*`、`*_run1`、`drawing_ga_run*`、`staging_*_console`、`v2–v6` 各轮的 parts/assembly/check 控制台；
  - 旧版结果和图：`views_run1`、`views_render_*`、`interference_all_v1/v3/v4_*`、`*_before_*`、`*_v5_m5long*`、`selfcol_check_v2.3/v3_*`、`bodyscan_vs_idm_v3*`；
  - 扫描分段文件：`bodyscan_verify_part1/2`、`_v7_part1/2`、`_redo`、`_merged_before_redo`，合并结果仍在 `bodyscan_verify.csv`；
  - 重复文件 `bodyscan_map_v6_design.csv`（与 bodyscan_map.csv 哈希相同）；
  - 试建目录 `staging_v2/v3/v6`、旧版归档 `v1_primitive/`；
  - 3d、3e 的失败输出。
  - 删除前先检查过程序引用：被 .m/.cs/.ps1/.py 引用的 8 个文件保留（bodyscan_*_v6.csv 和参考/ 中的文件）；当前的 `selfcol_map_view_v6.txt` 也保留。
  - 这些文件仍可从提交 48dec98 恢复。
- 删除未提交的中间产物：
  - `cad/drawings/prev/`（13 MB，旧版工程图）；
  - `cad/staging_v7/`；
  - `cad/render/glb_v6_predetail/`；
  - `cad/render/out/` 中的测试图和视频（只保留 *_console.txt 日志）；
  - control、simscape 的 Simulink 缓存（slprj/、*.slxc）。
- 03_六轴 占用约 135 MB → 68 MB。
- 未删除：用户的 工程图2/3.SLDDRW、零件11/326.SLDPRT；SolidWorks 正在打开的 `~$*` 锁文件。
- 核对：`matlab -batch "selfcol_check; bodyscan_vs_idm"` 退出码 0，S3 验收 true，69/69 一致；`selfcol_check.txt` 内容不变。
## 整理文件夹结构（2026-11-01，用户要求“全都整理一下”）

- 用户选择“归类日志 + 总目录”。范围仍只限 03_六轴，用户文件和 00/01/02 不动。
- 移动日志：各文件夹中的运行控制台（`*_console.txt`、`*_run.txt`、`*_log.txt`）共 67 个，移入所属阶段的 `logs/`：cad/logs 36 个、kinematics/logs 14 个、control/logs 11 个、simscape/logs 5 个、渲染日志 1 个。
  - 已提交的用 `git mv` 移动；`cad/render/out/` 里 14 个从未提交的渲染日志移入 `cad/logs/render_out/`，`out/` 目录删除。
  - 被程序读写的日志留在原处：`cad_parts_log.txt`、`cad_run_log.txt`、`rerun_v7_*_status.txt`、`preview_arm6_log.txt`。
- 删除剩余的旧试建目录 `cad/staging_final`、`staging_v4`、`staging_v5`，旧版渲染图 `cad/views_render_v5/`，以及 Python 缓存 `cad/render/__pycache__/`。
- 三个 rerun 脚本的控制台输出路径改为 `logs\`。报告中引用移动后日志的路径已更新；引用已删除失败记录的地方注明“可从 48dec98 恢复”。
- 新增 `03_六轴/README.md`：列出交付物位置、各文件夹用途和重跑方法。
- 核对：`matlab -batch "selfcol_check; m6_candidates"` 结果不变（S3 验收 true；m6_candidates 只有时间戳变化）。同一条命令中我手写的轨迹检查因未 addpath 报 params_6r 未定义（我的命令错误，项目脚本自带 addpath）；加 addpath 后重跑，退出码 0，TRAJ_OK 9.60。
## 抓放演示：电机驱动 + 物体搬运（2026-11-01 至 11-02）

- 用户看了 `preview_arm6` 的自由摆动录屏，认为不行，要求“把电机加上去，至少要完成抓取物品的动作”。我从录屏中抽了 12 帧核对：那次仿真本身已正常跑完（t 0 → 5 s），但视图是 Z up，而且这个模型本来就是不加驱动的自由摆动。
- 探测 Simscape 块参数（scratchpad\probe_demo.m，退出码 0）。新增：
  - `control/build_demo_model.m`
  - `demo_ctrl.m`、`demo_payload.m`、`demo_object.m`
  - `demo_pickplace.m`
  - 模型 `arm6_demo.slx`
- `matlab -batch build_demo_model` 退出码 0，输出 BUILD_DEMO=PASS。
- 第 1 版：物体位姿用实测关节角，负载力用实测 TCP 加速度。batch 退出码 0：0.25 / 0.5 kg 物体都搬到位，TCP 误差 0.05 / 0.10 mm，未触及力矩上限；但有 2 个代数环警告。输出另存为 `logs/demo_pickplace_batch_run1_algloop_console.txt`。
- 第 2 版：加单步 Memory，第一组 17 分钟未完成。停止我自己启动的 batch 进程（PID 36976/14036），控制台另存为 `logs/demo_pickplace_batch_run2_memory_stalled_console.txt`。
- 第 3 版：物体位姿和负载加速度改为只依赖时间（参考轨迹），没有代数环。batch 退出码 0，每次约 41 s：
  - 0 kg：TCP 误差 7e-7 mm；
  - 0.25 kg：0.052 mm；
  - 0.5 kg：0.103 mm；
  - 三种质量下物体都从抓取台搬到放置台，峰值力矩都在上限内（M2 最大 8.62 N·m，上限 26.86）。
- 中途误用 Write 工具在桌面建了一个空文件 `milestone_placeholder_do_not_create.txt`（0 字节），已立即删除。
- 界面核对：另启动一个 MATLAB 桌面实例（PID 8504，未动用户原来的 MATLAB）。
  - Start-Process 把 `-r` 参数拆开了，只执行了 cd；我用 computer-use 在该实例的命令行输入 `demo_pickplace`，正常运行，Explorer 打开。
  - Explorer 设为 Y up (XY Front)、Isometric、Fit to View，在 Time 框输入 1 / 4 / 10.1 截取真实窗口。
  - 结果：物体在抓取台上 → 夹在两指之间搬运 → 放在放置台上，机械臂回到初始位。
  - 截图保存在 `control/demo_frames/`（源 JPEG 和 PNG，PNG 像素一致，`logs/demo_frames_convert_console.txt`）。
- 更新 `control/3e_report.md`（抓放演示一节）和 `README.md`。该 MATLAB 实例保持打开，供用户回放。- 用户确认：根目录 3 个参考文件夹的移除、CAD 零件和 robot6.SLDASM 在 2026-11-01 23:25 的保存、simscape/arm6.slx 在 23:40 的保存，都是用户自己做的，保留。这些改动未提交，也未还原。

## 抓放演示扩展：夹爪张合 + 三物体叠放（2026-11-02）

- 用户：“钳子部分在夹物品和放物品时没有张合动作，显得有点假，优化一下，并适当拓展另外一些动作或功能”。
- **可动夹爪零件：** 在 `Robot6.cs` 中新增 9 个演示用零件，几何与 gripper 相同：grip_palm、grip_link_ap/bp/an/bn（带销孔）、grip_finger_p/n、grip_pad_p/n。
  - 编译检查：0 错误。
  - 生成：`run_cad.ps1 -Mode parts -Arg1 demo_gripper -Arg2 <9 个零件>`，退出码 0（`cad/logs/parts_demo_gripper_console.txt`）。
  - 质量合计 0.21848 kg，原一体 gripper 0.21788 kg。
  - 零件不进入主装配体，主模型和已验收结果不变。
- **`task_traj_6r` 增加可选参数：** 路点 W、直线段 cartSeg、停留时长 dwell。
  - 用 git HEAD 中的旧版作对照（scratchpad\oldtraj），默认参数下关节插补和笛卡尔两种模式的结果都 isequal = 1。
- **新增 `demo_task.m`：** 3 个物体，叠放 3 层，总时长 30.4 s。核验：
  - 关节速度与限值之比最大 0.997；
  - 关节限位、软限位 S1/S2（最小余量 −1.4e-17 m）、腕部 S3 都满足；
  - min|sin q5| = 0.465。
- **新增 `demo_grip.m`：** 平行四边形连杆运动，δ_open = 20.8°，齿垫间距 18 → 38 mm。
- **改写演示代码：** `demo_object`（3 个物体）、`demo_payload`、`demo_ctrl`（夹爪惯量改用 DEMO.gripBody，避免与夹爪动作表 DEMO.grip 重名）、`build_demo_model`（换成可动夹爪、3 个物体和 4 个台子、零件上色）、`demo_pickplace`。
- **`build_demo_model`：** 退出码 0，输出 BUILD_DEMO=PASS。
- **批量运行（0.25 / 0.5 kg）：** 退出码 0，每次约 2 分钟。
  - TCP 跟踪误差最大 0.118 / 0.172 mm，终值 0.039 mm；
  - 3 个物体都到位；
  - 齿垫间距：待机 18 mm，张开 38 mm，夹住 18 mm；
  - 力矩没有触及上限（M2 最大 8.62 N·m）。
- **界面核对：** 在我启动的 MATLAB 实例（PID 8504）中运行 demo_pickplace。
  - 第 1 次：Explorer 正常，截取 8 帧（设为 Y up、Isometric，特写用 Zoom Region），保存在 `control/demo_frames/`，PNG 像素一致。旧的单物体 3 帧已从 git 移除（可从 a4d32e0 恢复）。
  - 后续在同一会话中重复运行时，Explorer 没有弹出：
    - 第 2 次用 sim()：Explorer 面板为空；
    - 改为 SimulationCommand start 后第 3 次：先关闭再重新打开模型，面板仍为空；
    - 改为“窗口模式下复用已打开的模型 + start”后第 4 次：Explorer 正常弹出并播放，命令行结果与批量运行相同（maxErr 1.1753e-4，padOpen 38.0，padClosed 18，saturated 0）。
  - 有一次 ctrl+0 后输入的文字落在了 Explorer 上，没有进入命令行；核对 build_arm6.m 等源文件，均未被修改。
  - demo_pickplace 不接收返回值时不再打印 ans。
- 更新 `control/3e_report.md`（扩展一节）和 `README.md`。
## 演示模型 Y 轴朝上的尝试（2026-11-02，失败，已放弃）

- 用户问为什么在 Explorer 里看不到机械臂：默认视图约定是 Z up，相机等于从桌面下方往上看。已告诉用户手动切换的方法。
- 我尝试在 `build_demo_model` 中加一个显示坐标系，把整个场景挂在 World·Rx(90°) 下：
  - 第 1 次：把 World 连线全部删除时只删掉了一条，重连 Gravity 时报“端口已连接”（`control/logs/build_demo_yup_fail1_worldlines_console.txt`）；
  - 第 2 次：改为循环删除，仍然报同样的错误。
  - 同一方法失败两次，按规则停下报告。
- **问题：** `build_demo_model` 的第一步就把 arm6 另存为 arm6_demo.slx，所以两次失败都已经用 arm6 的普通副本覆盖了 arm6_demo.slx。我当时向用户报告“磁盘上仍是上一个可用版本”，这是错的。之后导出网页数据失败（找不到 tau_cmd）时才发现。
- **处理：** 用 git 恢复 `build_demo_model.m` 和 `arm6_demo.slx`（提交 fcb5d5d 中的版本）。失败的脚本另存为 `control/logs/build_demo_model_yup_attempt_failed.m.txt`。恢复后重跑演示，结果与之前相同（最大误差 0.118 mm）。

## 交互式 3D 网页（2026-11-02，用户要求）

- 用户发来参考视频（离线 HTML 的涡扇发动机交互页：部件树、整机 / 轴向拆解 / 零件平铺、零件信息、运行控制和流程条）。我用 MATLAB 读视频抽取 12 帧查看，按同样的思路为本机械臂做网页。
- **几何：** 需要每个零件单独成节点、在本体坐标系中的 GLB。
  - `Asm6.cs` 新增 `ExportGlbAsSaved`（只读）。用户保存的 robot6.SLDASM 不在零位（偏差 0.193 m），导出被拒绝，未做任何修改。该调用打开的装配体之后由我确认没有未保存修改，再关闭（scratchpad\close_clean.ps1）。
  - 新增 `ExportPartsGlb`（单个零件逐个导出）：
    - 第 1 次：装配体还开着，导出的是当前活动文档（14 个文件同为 2.46 MB）；
    - 加入激活零件文档的步骤后，第 2 次：单零件 GLB 只有 JSON 头，没有几何数据（例如 7348 字节，却声明 156216 字节的缓冲区），文件不可用；
    - 两次失败的产物保存在 `cad/logs/web_*_glb_fail*`。
  - 改用 `ExportWebGlb`：新建一个不保存的临时装配体，23 个零件都放在原点（单位变换、不加配合），导出为 1 个 GLB，然后关闭临时装配体和我打开的零件文档。
    - 命令 `run_cad.ps1 -Mode glbweb`，退出码 0；
    - 输出 `web/assets/robot6_parts.glb`：2.5 MB，23 个节点，每个零件一个，平移均为 0，位置单位为 m。
  - run_cad.ps1 新增 glbsaved、glbparts、glbweb 三种模式，编译检查 0 错误。
- **数据（`web/export_web_data.m`）：** `demo_pickplace` 新增返回时间序列（实测 q、TCP、施加力矩）。脚本运行演示（3 × 0.25 kg），按 30 Hz 重采样，输出 `web/assets/robot_data.js`：
  - 928 个采样点；
  - 关节角、力矩、夹爪开度、3 个物体的位姿（四元数）；
  - 25 段任务阶段；
  - 22 个零件的 SolidWorks 质量属性和说明；
  - 关节参数、软限位参数、力矩上限。
  - 第 1 版中文在浏览器里显示为乱码：文件本身是 UTF-8，但服务器没有声明 charset。改为把所有非 ASCII 字符写成 \uXXXX 转义，输出纯 ASCII，任何方式打开都能正确解码。
- **网页：**
  - `web/index.html`（发布版）和 `web/六轴机械臂实验台.html`（本地版，由 `make_local.ps1` 加上文档骨架）。
  - three.js r128 从 jsDelivr 载入。GLB 以 base64 封装在 `assets/robot6_parts_glb.js` 中，双击本地文件也能用。
  - 功能：
    - 部件树（按关节分组，可搜索）和零件信息（质量、材料、质心、说明；电机零件还显示实时 / 峰值 / 上限力矩）；
    - 三种显示：整机、爆炸视图（按零位展开，电机沿关节轴拉出）、零件平铺；
    - 6 个关节滑块和夹爪开度滑块；TCP 坐标；软限位 S1/S2 和 S3a/S3b 实时判定；
    - 预设姿态（零位、初始位、抓取位、放置位）；
    - 任务回放：播放 / 暂停、0.5–4 倍速、可拖动的阶段时间轴、当前阶段和物体序号、6 个电机力矩条、TCP 误差；
    - 关节标注、软限位面、TCP 轨迹（Simscape 实测）；单击三维零件可选中。
- **验证：** 用本地静态服务器（.claude/launch.json，python http.server，仅 127.0.0.1）在浏览器面板中核对：
  - 整机、播放（t = 4 s 时物体夹在夹爪中搬运）、爆炸、平铺、手机宽度（无横向滚动）都正常，控制台无错误；
  - 修正了爆炸方向、平铺布局和视角，以及预设按钮把物体复位到台子上。
- **发布：** https://claude.ai/artifact/E9ypZgb7W4fqa2NiA54Kzv（私有）。
## 交互式网页 第 2 版：打磨 + 新功能（2026-11-02，用户要求“再优化，加一些创新元素”）

- **新增 `web/export_workspace.m`（matlab -batch，退出码 0，1.7 s）：** 计算夹爪竖直向下时的可达工作空间。
  - 网格：20 mm 步长，高度 80–400 mm 共 9 层；
  - 判定：ik_6r 的 8 组解中，至少有 1 组同时满足关节限位、软限位 S1/S2 和 S3；
  - 每个可达点记录 Yoshikawa 可操作度 √det(JJᵀ)（几何雅可比，归一化）；
  - 结果：36441 个候选点中 13319 个可达；
  - 另取 12 个可达目标作为网页逆解的核对样本，每个 FK 回代误差都 < 1e-9 m（断言）。
  - 输出 `web/assets/workspace.js`（241 kB）。
- **网页新增：**
  - **末端拖拽：** 把 ik_6r（Pieper）和 fk_6r 移植到 JavaScript。设定 X/Y/Z/偏航，或在三维中拖动目标球，求 8 组解，取满足全部限制且离当前姿态最近的一组，显示解分支、可达或违反限制的原因，以及三维模型回代误差。
    - 页面载入时用 12 个样本与 MATLAB 核对：12/12 一致，最大差 5.0e-7°。
    - 实测三种情况：(700, 400, 0) mm 超出臂展；(150, 60, 0) mm 几何可达但违反限制（低于 80 mm）；(250, 120, 200) mm 可达，回代误差 1.5e-13 mm。
  - **工作空间点云：** 按层显示（默认 80 mm 抓取高度层，1740 点），用颜色表示可操作度。
  - **剖切：** Z 向剖切面，可在 ±60 mm 内移动。
  - **关键姿态残影：** 3 次抓取和 3 次释放时刻的半透明机械臂。
  - **关节曲线：** 选中零件后，显示其关节整段任务的角度和 |τ| 曲线，带播放头。电机按它驱动的关节显示：第一次测试时 m2 显示成了 J1，已修正。
  - **打磨：** ACES 色调映射与 RoomEnvironment 环境光（曝光从 1.05 调到 0.78，原先颜色发白）；悬停显示零件名；双击聚焦（相机平滑过渡）；快捷键：空格播放，1/2/3 切换视图，I 切换末端拖拽。
- **浏览器核对（本地静态服务器）：** 控制台无错误；手机宽度无横向滚动。
  - 残影第 1 版不透明度 0.16 太淡，固定的底座叠画 6 次显得发虚，改为 0.3，并从残影中去掉底座和转台；在抓取位与主机械臂对比，位置重合。
  - 工作空间第 1 版全部层一起显示太密，改为按层显示。
- 重新发布同一 Artifact（版本 2）。
## 网页零件平铺修正（2026-11-02）

- **问题（用户截图）：** 零件平铺页中有的零件互相重叠，或一部分陷到桌面以下。
  - 原因：旧版按固定网格摆放，没有按零件的实际尺寸排；包围盒是在保留装配位姿的克隆上计算的，以装配原点而不是包围盒底面落桌。
- **修正（`web/index.html` 的 buildTile）：**
  - 克隆先清零位置和旋转再算包围盒，用包围盒中心和底面定位，使每个零件底面高出桌面 2 mm。
  - 按缩放后的实际占地宽度、深度逐行排布（行宽不超过 0.82 m，间隔 35 mm），各行按该行最大深度错开，所以包围盒之间不会重叠。
  - 最大尺寸大于 100 mm 的零件等比缩小到 100 mm。
  - 相机按排布的总宽度和总深度取景。
  - 每个零件下方加名称标签，选中的零件标签高亮；离开平铺视图时清除标签。
- **核对：**
  - 运行 make_local.ps1 生成本地版，用本地静态服务器打开，在 1440×900 下切到零件平铺：零件都在桌面上方、彼此分开，标签显示正常，控制台无错误。
  - 第一次发布 Artifact 报 "Socket is closed"，重试成功（版本 3）。

## 项目文件夹迁移（2026-11-29）

- **用户要求：** 把项目文件夹改名为“机械手臂”，放进 `C:\Users\HJK\Desktop\项目`，本对话随之切换。
- **直接移动失败两次（按“同一种方法失败 2 次就停”停下报告）：**
  - Git Bash `mv`：`Device or resource busy`；
  - 本对话切到 `桌面\项目` 后用 PowerShell `Move-Item`：`The process cannot access the file because it is being used by another process`。
  - 当时 SolidWorks、MATLAB 都未运行，终端面板无标签页；后台约 12:58 启动的多个 claude 进程很可能把旧文件夹作为工作目录。同盘移动是一次改名，两次失败都没有移动任何文件。
- **用户选择复制：** `robocopy /E /COPY:DAT /DCOPY:DAT` 复制到 `C:\Users\HJK\Desktop\项目\机械手臂`（退出码 1 = 已复制；233 个目录，1010 个文件，246.17 MB）。
  - 核对：两边 1010 个文件逐个 SHA256 一致；新位置 `git fsck --no-dangling` 退出码 0。
  - 第一次核对脚本把函数命名为 `H`，与 PowerShell 内置别名（Get-History）冲突而没有运行，改名后重跑通过。
  - 旧文件夹 `C:\Users\HJK\Desktop\机器人期末作业` 原样保留，由用户退出 Claude 应用后自行删除。
- **模型中的 STEP 绝对路径：** 6 个 .slx 在 File Solid 的 `ExtGeomFileName` 中保存了旧的绝对路径（00、01 的模型用相对文件名，不受影响）。
  - 新增 `relocate_step_paths.m`：按项目根目录下 `0X_` 阶段文件夹之后的相对部分找到新位置的同一文件，只改这一参数；保存前把原文件复制为 `<名>.slx.bak`。
  - 第 1 次运行（`simscape/logs/relocate_step_paths_run1_failed_console.txt`）没有保存任何模型：把 00/01 的相对文件名误判为无法解析，且未解析计数跨模型累计。修正后第 2 次运行：02 的 `arm2_ctrl`、`arm2_ctrl_supp` 各 2 个，03 的 `arm6_ctrl`、`arm6_ctrl4`、`arm6` 各 14 个，`arm6_demo` 22 个，共 66 个路径更新，MATLAB 退出码 0。
  - 解压扫描所有 .slx：不再含旧路径。
  - 编译核对（update diagram，不保存，`simscape/logs/relocate_compile_check_console.txt`）：5/6 直接通过；`arm6_ctrl4` 报 `Ctrl states` 的 InitialCondition 无效，原因是 `z0` 由 `run_3e4` 在运行前写入模型工作区，与迁移无关；按 `run_3e4` 的做法设定 `z0` 后编译通过，6/6 通过。
  - `simscape/arm6.slx` 有用户自己未提交的修改，本次只改了其中的 STEP 路径，没有提交。
- **说明文件：** `00_单摆验证/README_RUN.md`、`02_控制/CONTROL.md` 中的示例路径改为新位置。01 的 README 是阶段 2 哈希核对的基线，`CONTROL_before_supp.md` 和各运行日志是历史记录，都保持原样。02 中较早的完整性快照（`supp_integrity_*.json`）记录的是迁移前的哈希，重跑那些核对时 02 的两个模型会显示为已变化，这是本次路径修正造成的。
- SolidWorks 装配体和工程图按零件文件名在自身文件夹中查找引用，不需要修改。