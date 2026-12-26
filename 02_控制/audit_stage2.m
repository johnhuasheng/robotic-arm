function audit_stage2()
% Audit saved actual trajectories against analytic geometry and controller law.
root=fileparts(mfilename('fullpath'));cd(root);cfg=control_config();
d=load('experiments_all.mat','runs','cfg');t=readtable('results_stage2.csv');
assert(height(t)==6&&numel(d.runs)==6);
assert(isequal(cfg.Kp,d.cfg.Kp)&&isequal(cfg.Kd,d.cfg.Kd));
f=fopen('audit_stage2.txt','w','n','UTF-8');cleanup=onCleanup(@()fclose(f));
maxControlResidual=0;maxCsvResidual=0;
for k=1:6
 r=d.runs{k};ci=1+(k>3);mp=[0 .3 .6];mp=mp(mod(k-1,3)+1);
 assert(r.controller_id==ci&&r.mp==mp&&t.mp_actual_kg(k)==mp);
 assert(all(diff(r.time)>0)&&abs(r.time(1))<1e-12&&abs(r.time(end)-3)<1e-12);
 % Independent forward geometry as complex vectors.
 q=r.z(:,1:2);xy=.25*exp(1i*q(:,1))+.20*exp(1i*sum(q,2));
 u=min(max(r.time/2,0),1);s=u.^3.*(10+u.*(-15+6*u));
 desired=(.30+1i*.05)+(-.15+1i*.20)*s;
 err=abs(xy-desired);assert(max(abs(err-r.error_norm))<1e-14);
 m=r.time<2;tt=[r.time(m);2];ee=[err(m);interp1(r.time,err,2,'pchip')];
 values=[sqrt(trapz(tt,ee.^2)/2) max(ee) err(end) max(abs(r.tau),[],1)];
 csvValues=[t.motion_rms_m(k),t.motion_max_m(k),t.end_hold_error_m(k),t.peak_tau1_Nm(k),t.peak_tau2_Nm(k)];
 delta=max(abs(values-csvValues));maxCsvResidual=max(maxCsvResidual,delta);assert(delta<1e-12);
 assert(r.max_reference_fk_error_m<1e-9);
 % Check recorded input torque against exactly PD + selected nominal G.
 assert(isequal(r.time,r.torque_time));
 qd=zeros(size(q));dqd=qd;
 for j=1:numel(r.time),[qr,vr]=reference_2r(r.time(j));qd(j,:)=qr';dqd(j,:)=vr';end
 law=(qd-q).*cfg.Kp'+(dqd-r.z(:,3:4)).*cfg.Kd';
 if ci==2
  g2=cfg.g_coeff(2)*cos(sum(q,2));law=law+[cfg.g_coeff(1)*cos(q(:,1))+g2,g2];
 end
 residual=max(abs(law-r.tau),[],'all');maxControlResidual=max(maxControlResidual,residual);
 assert(residual<1e-10,'Actual torque differs from configured control law.');
 fprintf(f,'Case%d controller=%d mp=%.1f samples=%d CSV_residual=%.15g torque_law_residual=%.15g\n',k,ci,mp,numel(r.time),delta,residual);
end
load_system('arm2_ctrl.slx');mdl='arm2_ctrl';c=onCleanup(@()close_system(mdl,0));init_control_model(mdl);
ws=get_param(mdl,'ModelWorkspace');
assert(isequal(evalin(ws,'Kp'),cfg.Kp)&&isequal(evalin(ws,'Kd'),cfg.Kd));
assert(isequal(evalin(ws,'g_coeff'),cfg.g_coeff));
assert(strcmp(get_param([mdl '/Upper STEP'],'InertiaType'),'Custom'));
assert(strcmp(get_param([mdl '/Forearm STEP'],'InertiaType'),'Custom'));
assert(isequal(evalin(ws,'sw_upper'),read_sw_inertia('upper_arm')));
assert(isequal(evalin(ws,'sw_forearm'),read_sw_inertia('forearm')));
for name={'Shoulder','Elbow'}
 b=[mdl '/' name{1}];assert(strcmp(get_param(b,'TorqueActuationMode'),'InputTorque'));
 assert(strcmp(get_param(b,'MotionActuationMode'),'ComputedMotion'));
end
assert(isempty(find_system(mdl,'BlockType','Saturate')));
for name={'xy_paths.png','position_error.png','joint_torques.png','video_first_frame.png','video_last_frame.png'}
 info=imfinfo(name{1});assert(info.Width>500&&info.Height>400);
end
% Animation visual acceptance is separate from numerical/control acceptance.
assert(isfile('C2_mp03_Yup.mp4'));
fprintf(f,'Common fixed gains verified; actual recorded torque laws checked for all six cases.\n');
fprintf(f,'Custom inertia matches phase1 CSV; torque-input joints; no Saturation blocks.\n');
fprintf(f,'Max CSV residual=%.15g; max actual control-law residual=%.15g N*m\n',maxCsvResidual,maxControlResidual);
fprintf(f,'AUDIT_STAGE2_NUMERICS=PASS\nAnimation visual acceptance: see video_export.txt; not included in numeric PASS.\n');disp('AUDIT_STAGE2_NUMERICS=PASS');
end
