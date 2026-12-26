# 阶段2：二自由度机械臂轨迹跟踪控制

本阶段在 `02_控制/` 内进行。复用01的SLX、STEP、CSV与动力学函数，01除用户要求的Y-up截图对之外保持只读。阶段1截图旧版备份在 `stage1_screenshot_backup/`，受版本管理文件的前后SHA256用于收尾核验。

## 轨迹、分支和坐标

运动平面XY，重力 `[0 -9.81 0] m/s²`。q1相对+X、q2相对大臂、逆时针正；Explorer统一 **Y up (XY Front)**。
起点A=(0.30,0.05)m，终点B=(0.15,0.25)m。0≤t≤2s时u=t/2，

```
s(u) = 10u^3 - 15u^4 + 6u^5
x_d(t) = A + (B-A)*s(u)
dx_d(t) = (B-A)*(30u^2-60u^3+30u^4)/2
```

2～3s保持B，期望速度为零。五次函数使两端速度、加速度均为零。`reference_2r.m`在MATLAB Function块内实时计算，不通过离散关节轨迹插值来近似直线。
逆解固定选负q2：`q2=atan2(-sqrt(1-c2^2),c2)`，`q1=atan2(y,x)-atan2(L2*sin(q2),L1+L2*cos(q2))`；期望角速度用 `J(qd)\dx_d`。肘上按肩到目标射线的上方定义，目标射线与肘位置的二维叉积全程为正。
全路径半径精确界为0.27～0.304138126515m，在工作空间开区间(0.05,0.45)m内；q2为−107.2175°～−95.7392°，不会经过q2=0或±180°。最小|sin(q2)|=0.95518794。
离线30001点最大FK回代误差1.2412670766e-16m；6次实际Simulink运行输出中的最大回代误差不超过1.3877787808e-16m，满足 `<1e-9m`，未改阈值。

## 模型与固定增益设计

`build_control.m`将01的 `arm2.slx` 复制为 `arm2_ctrl.slx` 后只修改副本：保留File Solid的SW CSV自定义惯量、Z轴关节及+10mm错层；将两关节设为力矩输入、运动由动力学计算，并输出q、dq。
`init_control_model.m`从01的 `massprops_table.csv` 读取质量/质心/完整惯量；惯性积继续用 `-[SW_Iyz SW_Izx SW_Ixy]`。没有为匹配结果重建或修改01的零件、模型或参数文件。

名义负载固定 `m_p_nom=0.3kg`。起点逆解：

```
qA = [0.878404902816970; -1.67096374795646] rad
M(qA, mp_nom) = [0.0468586600248918  0.0128581774043893;
                0.0128581774043893  0.0148373915642575] kg*m²
```

局部对角近似 `D=diag(M11,M22)` 下，每轴近似为 `Dii*e_ddot+Kd_i*e_dot+Kp_i*e=0`。匹配 `s²+2ζωn*s+ωn²`，取ωn=12rad/s、ζ=1：

```
Kp_i = Mii * wn²
Kd_i = Mii * 2*zeta*wn
Kp = diag(6.74764704358442, 2.13658438525309) N*m/rad
Kd = diag(1.12460784059740, 0.356097397542181) N*m*s/rad
```

非对角耦合仍完整保留在真实Simscape动力学中；该设计只是起点附近的对角近似，不能声称整个运动过程两个真实模态都精确等于12rad/s。
两个控制器始终共用以上Kp/Kd，不随实际负载变化。模型工作区 `controller_id=1/2` 经Switch选择：

```
C1: tau = Kp*(qd-q) + Kd*(dqd-dq)
C2: tau = Kp*(qd-q) + Kd*(dqd-dq) + G(q,mp_nom)
```

PD由Simulink Sum/Gain实现，重力补偿块使用实际q和从名义SW参数计算的两个常量重力系数。实际末端点质量 `m_p` 独立设0/0.3/0.6kg；没有使用实际负载更新补偿项，没有惯性/加速度前馈，没有积分环节，没有力矩饱和。
积分器ode15s，RelTol=1e-9、AbsTol=1e-11、MaxStep=0.0005s，实际每组运行3s，初态为起点逆解且速度零。

## 六次真实结果

RMS为运动段0～2s末端误差范数的时间加权均方根，即 `sqrt(integral(||x-xd||²dt)/2)`；保持段误差指实际t=3s的误差范数，并非无限时间稳态极限。各原始变步长时刻保存在6份 `run_C*_mp_*.mat` 中。CSV使用米、N*m，以下表格位置误差换算为mm便于阅读。

| 控制器 | 实际负载kg | 运动RMS mm | 运动最大mm | t=3s误差mm | 关节1峰值N*m | 关节2峰值N*m |
|---|---:|---:|---:|---:|---:|---:|
| C1 PD | 0 | 24.757317 | 33.022482 | 18.505811 | 0.683524 | 0.187694 |
| C1 PD | 0.3 | 72.159190 | 82.447394 | 78.128177 | 1.783408 | 0.721497 |
| C1 PD | 0.6 | 105.791828 | 123.675737 | 118.906963 | 2.917483 | 1.107883 |
| C2 PD+G | 0 | 68.843653 | 77.528795 | 63.480674 | 1.496778 | 0.545224 |
| C2 PD+G | 0.3 | 2.071123 | 3.420780 | 0.000134154 | 1.529395 | 0.779265 |
| C2 PD+G | 0.6 | 53.276770 | 61.174769 | 62.951805 | 2.570720 | 1.309656 |

结果符合检查预期，没有据此调整增益：C1的保持段误差随负载增大。C2名义负载下t=3s误差1.3415358946e-7m，接近零但不是人为置零；有限1s保持时间仍可能包含残余瞬态。
C2在0kg时实际末端误差向量为(−0.024668914,+0.058491373)m，在0.6kg时为(+0.007711830,−0.062477655)m，方向归一化点积−0.962070，确为相反方向；不完全反对称来自重力非线性、姿态变化、惯性耦合与有限保持时间。
C2不保证所有失配负载下都优于C1：0kg时名义0.3kg补偿会过补偿，故此处误差反而更大；保留这一结果。
静态关系是 `Kp*(qd-q)+Gnom(q)-Gactual(q)=0`，局部近似 `delta_q≈−Kp^(-1)*DeltaG`，说明无积分PD在补偿失配时为何有残余偏差。

## 电机力矩结论

六组真实运行中，全局关节峰值为(2.91748263236,1.30965641042)N*m。按安全系数2，至少按 **关节输出端峰值(5.83496526472,2.61931282084)N*m** 估算，即约5.84和2.62N*m。
这不是直接给电机额定扭矩定值；若有减速比N和效率η，电机轴峰值需求至少为对应关节需求/(Nη)。本阶段未包含摩擦、转子惯量、传动损耗和持续发热约束，选型还需据实际传动和工作制核定连续额定能力。

## 输出、日志与复现

- `results_stage2.csv`：6行真实指标；`experiments_all.mat`与6份run MAT：原始状态、实际力矩、参考输出及误差。
- `xy_paths.png`：期望与6条实际XY路径；`position_error.png`：末端误差随时间；`joint_torques.png`：两轴实际输入力矩。
- `reference_check.txt`：轨迹、分支、奇异性、增益的真实检查。
- `LOG.md`：每次命令、报错与修改。最初矩阵信号按6×1×N储存，而评估代码误按N×6读取，导致无效的在线回代断言；已保留错误版本及日志，并只修正解码方式。模型/增益/轨迹/阈值未因此改变。
- `stage1_screenshot_backup/`：01原截图；`stage1_integrity_before.json`与收尾检查记录源文件只读边界。

```powershell
Set-Location -LiteralPath 'C:\Users\HJK\Desktop\机器人期末作业\02_控制'
& 'C:\MATLAB\MATLAB2024b\bin\matlab.exe' -batch run_stage2 -logfile rerun_stage2.txt
# 只从已保存数据重画图，不重新仿真：
& 'C:\MATLAB\MATLAB2024b\bin\matlab.exe' -batch "run_experiments('plots_only')"
```

重跑会更新02内同名结果，请先保留需要的用户改动。`build_control`拒绝静默覆盖已有控制模型；常规重跑复用已生成模型。

## 动画实际状态与限制

`C2_mp03_Yup.mp4`是实际C2、实际负载0.3kg场景经`smwritevideo`导出，960×720、30fps，91帧全部解码，容器时长3.0333s（含t=0与t=3的端点帧）。左下坐标标识确认Y向上。它可以播放，但**起点附近小臂末端被右边界裁切，未通过完整取景的视觉检查**，不能把数值验证通过等同于动画交付全部通过。`video_first_frame.png`、`video_last_frame.png`是该视频实际解码画面。

本机使用旧版Mechanics Explorer，不能调用新版`sm.gui.internal.MultibodyExplorer`访问器；切换至MATLAB命令窗口会折叠Explorer视图区，使部分导出成为细条。异步导出还曾与同名旧视频读取冲突。已改用唯一候选文件、绝对路径、等待落盘和全帧验证，保留全部失败日志/候选；最后一次完整取景重导仍生成细条，停止继续试错，按用户“做不到说明原因”记录限制。

如需手动补齐完整取景：在MATLAB桌面当前02目录运行`export_control_video('prepare')`；双击Mechanics Explorers标题展开，确认选中`arm2_ctrl`页，设置**Y up (XY Front)**及View→Standard Views→Front View；回放定位0，Fit to View后适当缩小直到起终姿态均有边距；保持Explorer展开，在其Tools→Video Creator中导出到02内新文件名，30fps、960×720、PlaybackSpeedRatio=1。随后用`validate_control_video(新文件绝对路径)`检查并实际查看首末帧。自动解码PASS只验证文件/帧，不替代完整取景的人工视觉检查。

`audit_stage2.txt`的PASS专指数值与控制律。动画单独状态见`video_export.txt`。01旧桌面预览进程以`-logfile`启动，曾将后续GUI输出附加进01的`mechanics_preview.txt`；完整附加日志已备份02，提交前按原始SHA256精确恢复。后续请避免继续用这个旧预览实例输出日志到01，独立启动新的02批处理可重跑六组实验。

API依据：[MATLAB Function程序化配置](https://www.mathworks.com/help/simulink/ug/configure-matlab-function-blocks-programmatically.html)、[smwritevideo](https://www.mathworks.com/help/sm/ref/smwritevideo.html)；参数名和接口另与本机R2024b库核对。
