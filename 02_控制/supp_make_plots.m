function supp_make_plots()
root=fileparts(mfilename('fullpath'));cd(root);cfg=control_config();
a=load('supp_scan_all.mat');b=load('supp_pid_all.mat');s=a.metrics;p=b.metrics;
assert(~isfile('supp_scan_scaling.png'),'Preserve existing supplementary plots.');
fig=figure('Visible','off','Color','w','Position',[100 100 1100 740]);
wn=s.wn_rad_s(1:3);e=s.end_hold_error_m(1:3);co=polyfit(log(wn),log(e),1);
subplot(2,2,1);loglog(wn,1000*e,'o-','LineWidth',1.5);hold on;loglog(wn,1000*e(1)*(wn(1)./wn).^2,'k--');grid on;
xlabel('omega_n (rad/s)');ylabel('C1 end error at3s (mm)');legend('Actual simulations','Anchored inverse-square');title(sprintf('Actual log-log slope %.4f',co(1)));
subplot(2,2,2);plot(wn,e.*wn.^2,'o-','LineWidth',1.5);grid on;xlabel('omega_n (rad/s)');ylabel('end error * omega_n^2');
subplot(2,2,3);plot(wn,s.peak_tau1_Nm(1:3),'o-',wn,s.peak_tau2_Nm(1:3),'s-');grid on;xlabel('omega_n');ylabel('C1 whole-run peak (N m)');legend('Joint1','Joint2');
subplot(2,2,4);plot(wn,s.startup_0to0p1_peak_tau1_Nm(1:3),'o-',wn,s.startup_0to0p1_peak_tau2_Nm(1:3),'s-');grid on;xlabel('omega_n');ylabel('C1 startup0-0.1s peak (N m)');
exportgraphics(fig,'supp_scan_scaling.png','Resolution',150);close(fig);
fig=figure('Visible','off','Color','w','Position',[100 100 1100 750]);
for ci=1:2,subplot(2,1,ci);hold on;for k=(ci-1)*3+(1:3),r=a.runs{k};plot(r.time,1000*r.error_norm,'LineWidth',1.2);end;grid on;xline(2,':');xlabel('Time(s)');ylabel(sprintf('C%d error(mm)',ci));legend('wn12','wn24','wn48');end
exportgraphics(fig,'supp_scan_errors.png','Resolution',150);close(fig);
fig=figure('Visible','off','Color','w','Position',[100 100 1100 800]);
for k=1:3
 r=b.runs{k};subplot(2,2,1);hold on;semilogy(r.time,max(r.error_norm*1000,1e-10),'LineWidth',1.2);
 subplot(2,2,2);hold on;plot(r.xy(:,1),r.xy(:,2),'LineWidth',1.2);
 subplot(2,2,3);hold on;plot(r.torque_time,r.tau(:,1),'LineWidth',1.2);
 subplot(2,2,4);hold on;plot(r.torque_time,r.tau(:,2),'LineWidth',1.2);
end
subplot(2,2,1);grid on;xline(2,':');xlabel('Time(s)');ylabel('PID Cartesian error(mm)');legend('mp0','mp0.3','mp0.6');
subplot(2,2,2);plot([.30 .15],[.05 .25],'k--','LineWidth',1.2);grid on;axis equal;xlabel('X(m)');ylabel('Y(m)');legend('mp0','mp0.3','mp0.6','Desired');
for j=1:2,subplot(2,2,j+2);grid on;xline(2,':');xlabel('Time(s)');ylabel(sprintf('PID joint%d torque(N m)',j));end
exportgraphics(fig,'supp_pid_comparison.png','Resolution',150);close(fig);
rows=cell(3,1);[qb,~,~]=reference_2r(3);[~,~,g]=arm_terms(qb,[0;0],arm_parameters(.6));
J=[-.25*sin(qb(1))-.20*sin(sum(qb)),-.20*sin(sum(qb));.25*cos(qb(1))+.20*cos(sum(qb)),.20*cos(sum(qb))];
for k=1:3,r=a.runs{k};linear=-J*(g./r.Kp);rows{k}={wn(k),e(k),e(k)*wn(k)^2,e(k)/e(1),(12/wn(k))^2,norm(linear),norm(r.z(end,3:4)),norm(r.qdes(end,:)-r.z(end,1:2))};end
scaling=cell2table(vertcat(rows{:}),'VariableNames',{'wn_rad_s','C1_end_error_m','error_times_wn2','actual_relative_to_wn12','inverse_square_prediction_ratio','linearized_static_error_m','end_dq_norm_rad_s','end_joint_error_norm_rad'});
writetable(scaling,'supp_scaling_check.csv');
f=fopen('supp_findings.txt','w','n','UTF-8');c=onCleanup(@()fclose(f));
fprintf(f,'Actual C1 log-log slope end_error vs wn = %.15g (inverse-square target -2 is a qualitative check, not tuned).\n',co(1));
fprintf(f,'wn [12 24 48], actual C1 end errors(m)=%s\n',mat2str(e',15));
fprintf(f,'C1 end_error*wn^2=%s; ratios to wn12=%s; ideal ratios=[1 .25 .0625].\n',mat2str((e.*wn.^2)',15),mat2str((e/e(1))',15));
fprintf(f,'Inverse-square argument is a small-error static linearization. Gravity and FK are nonlinear, and t=3s is finite, so exact scaling is not imposed.\n');
fprintf(f,'PID: unchanged original wn12 Kp/Kd; Ki=diag(M0)*256. Diagonal nominal polynomial=(s+4)^2(s+16).\n');
fprintf(f,'No torque or integrator saturation is implemented, thus actuator-saturation windup is not present by construction; physical limits are not assessed.\n');
for k=1:3
 r=b.runs{k};e3=interp1(r.time,r.error_norm,3,'pchip');
 fprintf(f,'PID mp%.1f: err2=%.12g err3=%.12g err5=%.12g m; hold overshoot beyondB along path=%.12g m; integral peak=%s rad*s end=%s; integral torque peak=%s Nm.\n',r.mp,p.error_at2s_m(k),e3,p.end_hold_error_m(k),r.hold_overshoot_along_path_m,mat2str(max(abs(r.integral),[],1),12),mat2str(r.integral(end,:),12),mat2str(max(abs(r.integral.*r.Ki'),[],1),12));
end
fprintf(f,'All trajectories and metrics are actual Simscape runs. PID held for3s (end5s); C1/C2 scan held for1s (end3s).\n');
disp('SUPPLEMENT_PLOTS_COMPLETE');
end
