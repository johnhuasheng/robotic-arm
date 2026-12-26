function run_experiments(mode)
root=fileparts(mfilename('fullpath'));cd(root);cfg=control_config();
if nargin>0&&strcmp(mode,'plots_only'),data=load('experiments_all.mat','runs');make_plots(data.runs);return;end
assert(contains(fileread('reference_check.txt'),'REFERENCE_STATUS=PASS'));
controllers={'C1_PD','C2_PD_Gravity'};loads=[0 .3 .6];runs=cell(6,1);rows=cell(6,1);idx=0;
for ci=1:2
 for mi=1:3
  idx=idx+1;load_system('arm2_ctrl.slx');ws=get_param('arm2_ctrl','ModelWorkspace');
  assignin(ws,'controller_id',ci);assignin(ws,'m_p',loads(mi));assignin(ws,'q_initial',cfg.q0');
  o=sim('arm2_ctrl');s=o.get('arm_state');torque=o.get('tau_command');ref=o.get('reference_data');
  [time,z]=timeseries_matrix(s,4);[torqueTime,tau]=timeseries_matrix(torque,2);[referenceTime,referenceValues]=timeseries_matrix(ref,6);
  assert(abs(time(end)-3)<1e-10,'Incomplete 3s experiment.');
  assert(all(isfinite([z(:);tau(:)])),'Nonfinite simulation data.');
  q=z(:,1:2);xy=[.25*cos(q(:,1))+.20*cos(sum(q,2)),.25*sin(q(:,1))+.20*sin(sum(q,2))];
  desired=zeros(size(xy));qdes=desired;
  for k=1:numel(time),[qr,~,xr]=reference_2r(time(k));desired(k,:)=xr';qdes(k,:)=qr';end
  ev=xy-desired;err=vecnorm(ev,2,2);
  mask=time<2;tm=[time(mask);2];em=[err(mask);interp1(time,err,2,'pchip')];
  rms=sqrt(trapz(tm,em.^2)/2);mx=max(em);ss=err(end);peak=max(abs(tau),[],1);
  refq=referenceValues(:,1:2);refxy=referenceValues(:,5:6);
  ref_fk=[.25*cos(refq(:,1))+.20*cos(sum(refq,2)),.25*sin(refq(:,1))+.20*sin(sum(refq,2))];
  maxFK=max(vecnorm(ref_fk-refxy,2,2));
  if ~(maxFK<1e-9)
   save('reference_threshold_failure.mat','referenceTime','referenceValues','ref_fk','maxFK');
   close_system('arm2_ctrl',0);error('Stage2:AcceptanceStop','Actual reference FK error %.15g >=1e-9m.',maxFK);
  end
  run=struct('controller',controllers{ci},'controller_id',ci,'mp',loads(mi),'time',time,'z',z, ...
   'xy',xy,'desired',desired,'qdes',qdes,'error_vector',ev,'error_norm',err, ...
   'torque_time',torqueTime,'tau',tau,'reference_time',referenceTime,'reference',referenceValues, ...
   'rms_motion_m',rms,'max_motion_m',mx,'end_hold_error_m',ss,'peak_torque_Nm',peak,'max_reference_fk_error_m',maxFK);
  runs{idx}=run;
  rows{idx}={controllers{ci},loads(mi),rms,mx,ss,ev(end,1),ev(end,2),peak(1),peak(2),maxFK};
  save(sprintf('run_C%d_mp_%03d.mat',ci,round(100*loads(mi))),'run');
  fprintf('RUN %d/6 %s mp=%.1f: RMS=%.9g m, max=%.9g m, end=%.9g m, peaks=[%.9g %.9g] Nm\n',idx,controllers{ci},loads(mi),rms,mx,ss,peak);
  close_system('arm2_ctrl',0);
 end
end
metrics=cell2table(vertcat(rows{:}),'VariableNames',{'controller','mp_actual_kg','motion_rms_m','motion_max_m', ...
 'end_hold_error_m','end_error_x_m','end_error_y_m','peak_tau1_Nm','peak_tau2_Nm','reference_fk_max_error_m'});
writetable(metrics,'results_stage2.csv');save('experiments_all.mat','runs','metrics','cfg');
make_plots(runs);write_findings(runs,metrics,cfg);
fprintf('SIX_EXPERIMENTS=PASS (completed and reference threshold passed; trend expectations analyzed separately)\n');
end

function make_plots(runs)
colors=lines(3);labels=cell(7,1);labels{1}='Desired straight line';
fig=figure('Visible','off','Color','w','Position',[100 100 1100 780]);
plot([.30 .15],[.05 .25],'k-','LineWidth',2.3);hold on;
for k=1:6
 mi=mod(k-1,3)+1;if k<=3,sty='--';else,sty='-';end
 r=runs{k};plot(r.xy(:,1),r.xy(:,2),sty,'Color',colors(mi,:),'LineWidth',1.3);labels{k+1}=sprintf('%s, m_p=%.1fkg',r.controller,r.mp);
end
allxy=cell2mat(cellfun(@(r)r.xy,runs,'UniformOutput',false));
grid on;axis equal;xlim([min(allxy(:,1))-.02,max(allxy(:,1))+.02]);ylim([min(allxy(:,2))-.02,max(allxy(:,2))+.02]);
xlabel('X (m)');ylabel('Y (m)');title('Cartesian tracking: 2s motion + 1s hold');legend(labels,'Interpreter','none','Location','eastoutside');
exportgraphics(fig,'xy_paths.png','Resolution',160);close(fig);
fig=figure('Visible','off','Color','w','Position',[100 100 1100 700]);hold on;
for k=1:6,mi=mod(k-1,3)+1;if k<=3,sty='--';else,sty='-';end;r=runs{k};plot(r.time,1000*r.error_norm,sty,'Color',colors(mi,:),'LineWidth',1.2);end
xline(2,'k:','End of motion');grid on;xlabel('Time (s)');ylabel('Cartesian error norm (mm)');legend(labels(2:end),'Interpreter','none','Location','eastoutside');
exportgraphics(fig,'position_error.png','Resolution',160);close(fig);
fig=figure('Visible','off','Color','w','Position',[100 100 1100 800]);
for j=1:2
 subplot(2,1,j);hold on;
 for k=1:6,mi=mod(k-1,3)+1;if k<=3,sty='--';else,sty='-';end;r=runs{k};plot(r.torque_time,r.tau(:,j),sty,'Color',colors(mi,:),'LineWidth',1.1);end
 grid on;xline(2,'k:');xlabel('Time (s)');ylabel(sprintf('Joint %d torque (N m)',j));
 if j==1,legend(labels(2:end),'Interpreter','none','Location','eastoutside');end
end
exportgraphics(fig,'joint_torques.png','Resolution',160);close(fig);
end

function write_findings(runs,metrics,cfg)
f=fopen('control_findings.txt','w','n','UTF-8');clean=onCleanup(@()fclose(f));
fprintf(f,'ACTUAL RESULTS; fixed gains and nominal compensation were not tuned after observation.\n');
fprintf(f,'Motion RMS=sqrt(integral_0^2 ||x-xd||^2 dt / 2), trapezoidal time weighting.\n');
fprintf(f,'Motion max over actual samples plus interpolated t=2 boundary. End-hold error is at actual t=3.\n');
fprintf(f,'Kp=%s, Kd=%s; mp_nom=0.3 throughout all six runs.\n',mat2str(cfg.Kp',17),mat2str(cfg.Kd',17));
fprintf(f,'C1 end errors for mp=0/0.3/0.6 (m): %.12g %.12g %.12g\n',metrics.end_hold_error_m(1:3));
fprintf(f,'C1 load-monotonic end-error check=%d\n',all(diff(metrics.end_hold_error_m(1:3))>0));
fprintf(f,'C2 nominal end error=%.12g m; no integral term, only 1s hold, so residual finite-time transient need not be exactly zero.\n',metrics.end_hold_error_m(5));
e0=runs{4}.error_vector(end,:);e6=runs{6}.error_vector(end,:);
fprintf(f,'C2 mismatch residual e(mp=0)=[%.12g %.12g] m; e(mp=.6)=[%.12g %.12g] m\n',e0,e6);
fprintf(f,'Residual direction normalized dot product=%.12g (negative indicates opposite directions).\n',dot(e0,e6)/(norm(e0)*norm(e6)));
fprintf(f,'Static interpretation: Kp*(qd-q)+G_nom(q)-G_actual(q)=0; approximately delta_q=-Kp^(-1)*DeltaG.\n');
fprintf(f,'Mass matrix coupling, gravity nonlinearity and finite holding time prevent exact antisymmetry. No parameters changed to force expected trends.\n');
peaks=[max(metrics.peak_tau1_Nm) max(metrics.peak_tau2_Nm)];
fprintf(f,'Across all 6 real runs, joint peaks=[%.12g %.12g] N*m.\nSafety factor 2 -> required joint-output torque=[%.12g %.12g] N*m.\n',peaks,2*peaks);
fprintf(f,'These are joint-output peak requirements for these trajectories/loads, without saturation. For gear ratio N and efficiency eta, motor shaft torque >= joint requirement/(N*eta); friction, rotor inertia and thermal/continuous-rating selection remain separate.\n');
end
