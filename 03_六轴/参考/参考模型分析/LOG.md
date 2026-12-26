# 参考模型只读分析 LOG

依据 03_六轴\参考\BRIEF_reference_review.json（2026-10-29）。只读打开参考装配体；不保存、不另存、不修复参考文件。所有命令以 powershell.exe(5.1) 运行 tools\run_inspect.ps1，结果自动追加于此。

[2026-10-29 22:17:37] powershell.exe -File tools\run_inspect.ps1 -Mode hash -Model robotopia -Arg1 'ref_hash_before.csv' -Arg2 '' -Arg3 ''
hash: 182 files -> ref_hash_before.csv

[2026-10-29 22:17:45] powershell.exe -File tools\run_inspect.ps1 -Mode deps -Model robotopia -Arg1 '' -Arg2 '' -Arg3 ''
result: deps written

[2026-10-29 22:17:52] powershell.exe -File tools\run_inspect.ps1 -Mode deps -Model R350 -Arg1 '' -Arg2 '' -Arg3 ''
result: deps written

[2026-10-29 22:18:02] powershell.exe -File tools\run_inspect.ps1 -Mode open -Model robotopia -Arg1 '' -Arg2 '' -Arg3 ''
result: file=C:\Users\HJK\Desktop\机器人期末作业\六轴机械臂\6 axis robot\robotopia.SLDASM; OpenDoc6 errors=0 warnings=0 seconds=10.2; title=robotopia.SLDASM readOnly=True saveFlag=True; WhatsWrongCount=0; assemblyBox_mm min=(-1669.997,-8.778,-2332.937) max=(237.381,2095.627,276.233); components(all levels)=13 topLevel=13; 

[2026-10-29 22:19:13] powershell.exe -File tools\run_inspect.ps1 -Mode views -Model robotopia -Arg1 'iso=7;front=1;right=4;top=5' -Arg2 '' -Arg3 ''
result: iso SaveAs3=True err=0 warn=0 exists=True bytes=231436; front SaveAs3=True err=0 warn=0 exists=True bytes=260731; right SaveAs3=True err=0 warn=0 exists=True bytes=286020; top SaveAs3=True err=0 warn=0 exists=True bytes=304728; 

[2026-10-29 22:19:43] powershell.exe -File tools\run_inspect.ps1 -Mode views -Model robotopia -Arg1 'profile_J2axis=1:0:56.8' -Arg2 '' -Arg3 ''
result: profile_J2axis SaveAs3=True err=0 warn=0 exists=True bytes=252503; 

[2026-10-29 22:19:58] powershell.exe -File tools\run_inspect.ps1 -Mode close -Model robotopia -Arg1 '' -Arg2 '' -Arg3 ''
ERROR: Exception calling "Close" with "1" argument(s): "The object invoked has disconnected from its clients. (Exception from 
HRESULT: 0x80010108 (RPC_E_DISCONNECTED))"
At C:\Users\HJK\Desktop\机器人期末作业\03_六轴\参考\参考模型分析\tools\run_inspect.ps1:46 char:17
+   'close'     { $r=[RefInspect]::Close($file) }
+                 ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    + CategoryInfo          : NotSpecified: (:) [], MethodInvocationException
    + FullyQualifiedErrorId : COMException
 


[2026-10-29 22:20:01] powershell.exe -File tools\run_inspect.ps1 -Mode open -Model R350 -Arg1 '' -Arg2 '' -Arg3 ''
ERROR: Exception calling "OpenInspect" with "3" argument(s): "Unable to cast object of type 'System.DBNull' to type 'System.Do
uble[]'."
At C:\Users\HJK\Desktop\机器人期末作业\03_六轴\参考\参考模型分析\tools\run_inspect.ps1:41 char:17
+   'open'      { [RefInspect]::OpenInspect($file,$sub,$Model); $r=[IO. ...
+                 ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    + CategoryInfo          : NotSpecified: (:) [], MethodInvocationException
    + FullyQualifiedErrorId : InvalidCastException
 


[2026-10-29 22:21:03] powershell.exe -File tools\run_inspect.ps1 -Mode open -Model R350 -Arg1 '' -Arg2 '' -Arg3 ''
result: file=C:\Users\HJK\Desktop\机器人期末作业\六轴工业机器人Vika-350\六轴工业机器人Vika-350（内部传动结构完整）\R-350.SLDASM; OpenDoc6 errors=-1 warnings=0 seconds=0.0; title=R-350.SLDASM readOnly=True saveFlag=False; WhatsWrongCount=0; assemblyBox_mm min=(-2320,0,-1768.585) max=(6820,2621.802,1420.415); components(all levels)=572 topLevel=148; 

[2026-10-29 22:23:02] powershell.exe -File tools\run_inspect.ps1 -Mode axes -Model R350 -Arg1 'Rulman_200;RU_228X;RU_228(G);RE_13025;RU_66;RU_281G;RB13020;SwingGear;SUN;SSAY1-80;SI1_5;SIR2-120;AGDL2;KWGDL2;mmsa2;MMSG2.5;UniversalJoint;BeltDrive;AEG-69;SSA;SUS;GM3Z;KSS' -Arg2 'axes' -Arg3 ''
result: axes -> R350_axes.csv

[2026-10-29 22:25:44] powershell.exe -File tools\run_inspect.ps1 -Mode axes -Model R350 -Arg1 'Rulman_200;_Outer;SwingGear;SUN;SSAY1-80;SI1_5;SIR2-120;AGDL2;KWGDL2;mmsa2;MMSG2.5;UniversalJoint;BeltDrive;AEG-69;SSA;SUS;GM3Z;KSS;GearKeeper' -Arg2 'axes' -Arg3 ''
result: axes -> R350_axes.csv

[2026-10-29 22:33:49] powershell.exe -File tools\run_inspect.ps1 -Mode hide -Model R350 -Arg1 'WorkArea_SafetyBarrier' -Arg2 '' -Arg3 ''
result: hidden WorkArea_SafetyBarrier-1; 

[2026-10-29 22:33:57] powershell.exe -File tools\run_inspect.ps1 -Mode views -Model R350 -Arg1 'iso=7;front=1;right=4;top=5;profile_J2axis=1:0:42.2' -Arg2 '' -Arg3 ''
result: iso SaveAs3=True err=0 warn=0 exists=True bytes=133547; front SaveAs3=True err=0 warn=0 exists=True bytes=140469; right SaveAs3=True err=0 warn=0 exists=True bytes=141390; top SaveAs3=True err=0 warn=0 exists=True bytes=201697; profile_J2axis SaveAs3=True err=0 warn=0 exists=True bytes=131496; 

[2026-10-29 22:34:27] powershell.exe -File tools\run_inspect.ps1 -Mode hide -Model R350 -Arg1 'Body_1;Body_2;Body3;Body4;MotorGuard;Cap;BaseCover;Base_Top;GearBox_2_Top;GearBox5_Cover;GearBox5_CoverPart2;Axis5_Cap;Axis6Cap;Brand_Cap;AccumulatorGuard' -Arg2 '' -Arg3 ''
result: hidden GearBox2-1/GearBox_2_Top-1; hidden GearBox3-1/Body3-1; hidden Body_1-1; hidden Body_2-1; hidden Cap-1; hidden GearBox4_5_6-1/GearBox5_Cover-1; hidden GearBox4_5_6-1/GearBox5_CoverPart2-1; hidden Axis5-1/Body4-1; hidden Axis5-1/Brand_Cap-1; hidden Axis5-1/Axis5_Cap-1; hidden Axis5-1/Axis6Cap-1; hidden MotorGuard-1; hidden BaseCover-1; hidden Base_Top-1; hidden AccumulatorGuard-1; 

[2026-10-29 22:34:40] powershell.exe -File tools\run_inspect.ps1 -Mode views -Model R350 -Arg1 'internal_hidden_shells_iso=7;internal_hidden_shells_profile=1:0:42.2' -Arg2 '' -Arg3 ''
result: internal_hidden_shells_iso SaveAs3=True err=0 warn=0 exists=True bytes=125720; internal_hidden_shells_profile SaveAs3=True err=0 warn=0 exists=True bytes=127544; 

[2026-10-29 22:35:32] powershell.exe -File tools\run_inspect.ps1 -Mode show -Model R350 -Arg1 'Body_1;Body_2;Body3;Body4;MotorGuard;Cap;BaseCover;Base_Top;GearBox_2_Top;GearBox5_Cover;GearBox5_CoverPart2;Axis5_Cap;Axis6Cap;Brand_Cap;AccumulatorGuard' -Arg2 '' -Arg3 ''
result: shown GearBox2-1/GearBox_2_Top-1; shown GearBox3-1/Body3-1; shown Body_1-1; shown Body_2-1; shown Cap-1; shown GearBox4_5_6-1/GearBox5_Cover-1; shown GearBox4_5_6-1/GearBox5_CoverPart2-1; shown Axis5-1/Body4-1; shown Axis5-1/Brand_Cap-1; shown Axis5-1/Axis5_Cap-1; shown Axis5-1/Axis6Cap-1; shown MotorGuard-1; shown BaseCover-1; shown Base_Top-1; shown AccumulatorGuard-1; 

[2026-10-29 22:35:44] powershell.exe -File tools\run_inspect.ps1 -Mode section -Model R350 -Arg1 '2' -Arg2 '0' -Arg3 'false:-42.2'
ERROR: Exception calling "Section" with "5" argument(s): "The server threw an exception. (Exception from HRESULT: 0x80010105 (
RPC_E_SERVERFAULT))"
At C:\Users\HJK\Desktop\机器人期末作业\03_六轴\参考\参考模型分析\tools\run_inspect.ps1:44 char:147
+ ... g2,[bool]::Parse($sp[0]),[double]$(if($sp.Count -gt 1){$sp[1]}else{0} ...
+                                                            ~~~~~~
    + CategoryInfo          : NotSpecified: (:) [], MethodInvocationException
    + FullyQualifiedErrorId : COMException
 


[2026-10-29 22:36:47] powershell.exe -File tools\run_inspect.ps1 -Mode views -Model R350 -Arg1 'section_armplane_profile=1:0:42.2;section_armplane_iso=7' -Arg2 '' -Arg3 ''
result: section_armplane_profile SaveAs3=True err=0 warn=0 exists=True bytes=132590; section_armplane_iso SaveAs3=True err=0 warn=0 exists=True bytes=126095; 

[2026-10-29 22:37:34] powershell.exe -File tools\run_inspect.ps1 -Mode unsection -Model R350 -Arg1 '' -Arg2 '' -Arg3 ''
result: RemoveSectionView=False

[2026-10-29 22:37:35] powershell.exe -File tools\run_inspect.ps1 -Mode section -Model R350 -Arg1 '2' -Arg2 '-0.127' -Arg3 'false:-42.2'
result: plane=Front Plane axis=2 offset=-0.127 reverse=False rotY=-42.2 CreateSectionView=True normal=(GetFirstPlaneParameters failed: The server threw an exception. (Exception from HRESULT: 0x80010105 (RPC_E_SERVERFAULT)))

[2026-10-29 22:37:35] powershell.exe -File tools\run_inspect.ps1 -Mode views -Model R350 -Arg1 'section2_profile=1:0:42.2' -Arg2 '' -Arg3 ''
result: section2_profile SaveAs3=True err=0 warn=0 exists=True bytes=130953; 

[2026-10-29 22:38:02] powershell.exe -File tools\run_inspect.ps1 -Mode unsection -Model R350 -Arg1 '' -Arg2 '' -Arg3 ''
result: RemoveSectionView=False

[2026-10-29 22:38:02] powershell.exe -File tools\run_inspect.ps1 -Mode close -Model R350 -Arg1 '' -Arg2 '' -Arg3 ''
result: closed readOnly=True hadDisplayChanges=True (discarded, not saved) stillOpen=False

[2026-10-29 22:38:25] powershell.exe -File tools\run_inspect.ps1 -Mode hash -Model robotopia -Arg1 'ref_hash_after.csv' -Arg2 '' -Arg3 ''
hash: 182 files -> ref_hash_after.csv

### 手工补记（2026-10-29 22:42）
- 环境：SolidWorks 2025 SP05（revision 33.5.0）启动前未运行；由 deps 命令经 COM 启动。
- robotopia：open/views 成功。close 时报 RPC_E_DISCONNECTED (0x80010108)：SolidWorks 进程在关闭最后一个文档时退出（经 COM 启动且 UserControl=False）。随后的 open R350 重新启动了 SolidWorks（22:20:02）。robotopia 未保存，前后哈希一致。修复：Connect() 中设置 UserControl=true；之后 R350 close 正常，SW 保持运行且无打开文档。
- R350 首次 open：文档已只读打开，但组件导出时 GetBox 返回 DBNull，强制转换失败。修复为 'as double[]'，并允许复用本工具已只读打开的文档（open_report 中 errors=-1 表示复用）。
- R350 axes 首次只得到 36 行：232 个组件为轻化状态，没有 B-rep。修复：Axes 中先在内存中 ResolveAllLightWeightComponents(false)（返回 0），重跑得到 60 行。另有 54 个组件在保存配置中为压缩状态，未改变。
- axis_geometry.ps1 修复了三类 PowerShell 错误后才运行成功：数组字面量中逗号优先级高于算术运算（加括号）；变量名不区分大小写导致 $a/、$j/ 冲突（改名）；[math]::Min(1, x) 选中 Int32 重载把 0.9 截成 1（改为 [double]1.0）。最终结果见 *_geometry.txt，所有角度/距离均为最终版脚本的真实输出。
- 命令：powershell.exe -File tools\axis_geometry.ps1 -Model robotopia -GroundY -8.778；-Model R350 -GroundY 0。退出码 0。
- R350 内部视图：方法1 隐藏 15 个外壳件后导出两张，成功。方法2 纯图形剖切（Front Plane 绕 Y 转 −42.2°，法向平行 J2）：偏移 0 时 Section 调用整体报 RPC_E_SERVERFAULT，但剖切已生效（来自 GetFirstPlaneParameters）；偏移 −0.127 m 时 CreateSectionView=True，GetFirstPlaneParameters 再次 RPC_E_SERVERFAULT。两次都没剖到侧置大臂，按简报停止剖切试错，剖视图仅作补充。RemoveSectionView 两次返回 False，但关闭文档时一并丢弃。
- 截图：robotopia 1739×1035，R350 1195×983（SW 重启后窗口尺寸不同），背景同为 SW 默认渐变；已逐张查看。
- 只读核验：ref_hash_before.csv 与 ref_hash_after.csv 182 个文件的 path/bytes/lastWrite/sha256 全部相同。
- 本阶段不建模、不提出最终方案。SolidWorks 保持运行，无打开文档。