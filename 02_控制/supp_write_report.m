function supp_write_report()
root=fileparts(mfilename('fullpath'));cd(root);cfg=control_config();
id=readtable('supp_inverse_dynamics_peaks.csv');old=readtable('supp_motor_comparison.csv');
scan=readtable('supp_scan_metrics.csv');pid=readtable('supp_pid_metrics.csv');sc=readtable('supp_scaling_check.csv');
assert(~isfile('supp_control_addendum.md'),'Preserve existing supplementary report.');
f=fopen('supp_control_addendum.md','w','n','UTF-8');c=onCleanup(@()fclose(f));
fprintf(f,'\n\n## 阶段2补充：逆动力学、增益扫描、纯PID及数据动画\n\n');
fprintf(f,'本节是新的真实运行结果。原results_stage2.csv、原run MAT/图片/模型均不覆盖；只追加本文及02/LOG.md，全部新结果使用supp_或run_supp_命名。\n\n');
fprintf(f,'### 完美跟踪的逆动力学力矩\n\n');
fprintf(f,'沿原期望直线与肘上逆解计算：`tau=M(qd)*ddqd+h(qd,dqd)+G(qd,mp)`。解析加速度由 `J*ddqd+Jdot*dqd=ddxd` 得到 `ddqd=J\\(ddxd-Jdot*dqd)`；`ddxd=(B-A)*(60u-180u²+120u³)/4`，2s后为零。Jdot各项直接对sin/cos求导，程序见supp_reference.m。\n\n');
fprintf(f,'对解析dqd做中心差分交叉检查，步长0.001/0.0005/0.00025s，使用[h,2-h]内样本避免跨越分段端点；误差约四倍收敛，最细步长两轴最大差分别为%.12g、%.12g rad/s²。另用Cartesian加速度约束独立复核，见supp_audit.txt。\n\n',readDiff());
fprintf(f,'| 实际负载kg | 关节1峰值N·m | 关节2峰值N·m | 轴1峰值时刻s | 轴2峰值时刻s | 安全系数2轴1/轴2N·m |\n|---:|---:|---:|---:|---:|---|\n');
for k=1:3,fprintf(f,'| %.1f | %.9f | %.9f | %.6f | %.6f | %.9f / %.9f |\n',id{k,:});end
fprintf(f,'\nID以0.00025s网格搜索峰值，再对网格最大值附近用fminbnd细化；保持段也纳入，不只看运动段。完整时间序列在supp_inverse_dynamics.mat。\n\n');
fprintf(f,'原“六组实验实测峰值×2”为 **%.9f / %.9f N·m**；0.6kg完美跟踪ID峰值×2为 **%.9f / %.9f N·m**，并列见supp_motor_comparison.csv。\n\n',old.safety2_joint1_Nm(1),old.safety2_joint2_Nm(1),old.safety2_joint1_Nm(2),old.safety2_joint2_Nm(2));
fprintf(f,'逆动力学对“完成指定轨迹需要多大力矩”更合理：它沿要求的qd/dqd/ddqd计算，包含惯性、科氏/离心和重力。原反馈实验存在明显轨迹误差，峰值既受控制器瞬态影响，也来自另一条实际运动轨迹，因此可能高估某轴、低估另一轴；本次ID轴1较原估算低、轴2较原估算高。ID是理想跟踪的设计基准，不保证覆盖任意控制器超调。本补充9组实测最大峰值×2另为 %.9f / %.9f N·m；选定实际控制器后仍须核对其启动/超调峰值、摩擦、减速器效率及持续热额定能力，不能用ID取代这些检查。\n\n',2*max([scan.peak_tau1_Nm;pid.peak_tau1_Nm]),2*max([scan.peak_tau2_Nm;pid.peak_tau2_Nm]));
fprintf(f,'### 固定公式的增益扫描\n\n');
fprintf(f,'全部mp=0.6kg；沿用原名义0.3kg起点M对角，Kp=Mii*wn²、Kd=2*Mii*wn；wn=12/24/48，C2始终只加名义0.3kg的G，未随实际负载改补偿。原12的Kp/Kd分别乘1/4/16与1/2/4。C1/C2仍为2s运动+1s保持。\n\n');
fprintf(f,'“启动瞬间”单列t=0输入值；额外启动峰值严格定义为0≤t≤0.1s各轴|tau|最大值，整体峰值覆盖0~3s。C1初始误差和速度误差均为零，因此t0两轴严格为零；C2 t0为Gnom，不能把t0值与随后启动峰值混为一谈。\n\n');
writeTable(f,scan);
co=polyfit(log(sc.wn_rad_s),log(sc.C1_end_error_m),1);
fprintf(f,'\nC1的3s末端误差为%.9f、%.9f、%.9f mm；相对wn12实际比为1、%.9f、%.9f，理想反平方比为1、0.25、0.0625；实际对数拟合斜率 **%.6f**。wn从24到48时误差约缩小%.6f倍，接近4。\n\n',1000*scan.end_hold_error_m(1:3),sc.actual_relative_to_wn12(2:3),co(1),scan.end_hold_error_m(2)/scan.end_hold_error_m(3));
fprintf(f,'这支持“大致反平方、误差较小时更接近”的解释，而不是精确比例。静态方程Kp*(qd-q)=Gactual(q)，在小误差下delta_q约为-Kp逆乘G(qd)，再经J映射为末端误差，故首阶随1/wn²；wn12偏差很大，重力/FK非线性以及有限保持时间都会使比例偏离。实际e*wn²和末速见supp_scaling_check.csv，原始点及参考线见supp_scan_scaling.png；未为关系调参。\n\n');
fprintf(f,'### C3：纯PID，5s实际仿真\n\n');
fprintf(f,'在线控制严格为 `tau=Kp*(qd-q)+Kd*(dqd-dq)+Ki*integral(qd-q)`，无G/M/h前馈。离线增益沿用原设计惯量；Kp、Kd保持wn12原值，新增Ki取256*Mii，即 **[%.12g, %.12g] N·m/(rad·s)**，初始积分为零。\n\n',diag(cfg.M0)*256);
fprintf(f,'名义对角近似的三阶特征式为 `s³+24s²+144s+Ki/Mii`。选 `Ki/Mii=256` 后恰为 `(s+4)²(s+16)`，名义极点−4、−4、−16；一般写为 `(s+wn/3)²(s+4wn/3)`，Ki=(4/27)*Mii*wn³。该选法保留原PD增益并给积分一个明确稳定的局部设计依据；耦合/变姿态/负载失配仍保留于Simscape，不能把这些名义极点当作整个运动的精确模态。\n\n');
writeTable(f,pid);
fprintf(f,'\nPID保持3s，故终值在t=5s；原C1/C2终值在t=3s，不直接把两种终值当作相同时长的对照。supp_findings.txt另列PID在t=2、3、5s误差，supp_pid_comparison.png展示整个收敛过程。\n\n');
fprintf(f,'三档PID保持段沿A→B方向越过终点的最大投影分别为%.9f、%.9f、%.9f mm，属于实际超调，未改参数消除。模型没有执行器力矩或积分状态限幅，因此未出现限幅造成的积分饱和；积分峰值、终值与积分力矩峰值均已记录，不能据此声称真实电机不会饱和。\n\n',1000*pid.hold_overshoot_along_path_m);
fprintf(f,'### 由真实仿真数据绘制的2D动画\n\n');
fprintf(f,'使用原run_C1_mp_060.mat和run_C2_mp_060.mat，左C1右C2，mp=0.6kg。plot线框为实际q，叠加期望直线/期望末端/实际末端轨迹，按实际q的PCHIP插值到30fps；它是数据绘图，不是Mechanics Explorer。视频标题和文件名均标明“由仿真数据绘制”。全程原点、肘点、末端和期望线的包络加0.06m余量，固定坐标范围，不逐帧追随缩放。\n\n');
fprintf(f,'导出与全帧解码记录见supp_video_status.txt，首末帧PNG由最终视频解码。视觉检查结论另记该状态文件。视频方法失败计数独立记录，最多2次失败即停止。\n\n');
fprintf(f,'### 文件与复现\n\n');
fprintf(f,'supp_inverse_dynamics_peaks.csv / supp_motor_comparison.csv / supp_acceleration_difference.csv；supp_scan_metrics.csv(6行)、supp_pid_metrics.csv(3行)；9份run_supp_*.mat；supp_scan_scaling.png / supp_scan_errors.png / supp_pid_comparison.png / supp_inverse_dynamics_torques.png。\n\n');
fprintf(f,'首次生成命令：在02目录运行 `matlab -batch supp_run_numeric -logfile supp_numeric_batch_v1.txt`，随后 `matlab -batch "supp_make_plots; supp_video_2d" -logfile supp_render_batch_v1.txt`。这些脚本拒绝覆盖已有补充结果；再次实验应先选新的结果名/受保护的新副本，不运行旧run_experiments覆盖原实验。审计命令 `matlab -batch supp_audit -logfile supp_audit_batch_v1.txt`。全部实际命令、错误和修复在02/LOG.md。\n');
disp('SUPPLEMENT_REPORT_WRITTEN');
end
function values=readDiff()
t=readtable('supp_acceleration_difference.csv');values=[t.max_ddq1_abs_error_rad_s2(end) t.max_ddq2_abs_error_rad_s2(end)];
end
function writeTable(f,t)
fprintf(f,'| 控制器 | wn | 负载kg | RMS mm | 最大mm | 终值mm | 整体峰值轴1/轴2N·m | 启动0~0.1s峰值轴1/轴2N·m |\n|---|---:|---:|---:|---:|---:|---|---|\n');
for k=1:height(t),fprintf(f,'| %s | %g | %.1f | %.9f | %.9f | %.9f | %.9f / %.9f | %.9f / %.9f |\n',t.controller{k},t.wn_rad_s(k),t.mp_actual_kg(k),1000*t.motion_rms_m(k),1000*t.motion_max_m(k),1000*t.end_hold_error_m(k),t.peak_tau1_Nm(k),t.peak_tau2_Nm(k),t.startup_0to0p1_peak_tau1_Nm(k),t.startup_0to0p1_peak_tau2_Nm(k));end
end
