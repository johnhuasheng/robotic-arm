function supp_experiments(group)
root=fileparts(mfilename('fullpath'));cd(root);cfg=control_config();mdl='arm2_ctrl_supp';
if strcmp(group,'scan'),cases=[1 12 .6 3;1 24 .6 3;1 48 .6 3;2 12 .6 3;2 24 .6 3;2 48 .6 3];
elseif strcmp(group,'pid'),cases=[3 12 0 5;3 12 .3 5;3 12 .6 5];else,error('Unknown group');end
assert(~isfile(['supp_' group '_metrics.csv']),'New result name required.');
rows=cell(size(cases,1),1);runs=rows;
for k=1:size(cases,1)
 ci=cases(k,1);wn=cases(k,2);mp=cases(k,3);stop=cases(k,4);
 file=sprintf('run_supp_%s_C%d_wn%02d_mp%03d.mat',group,ci,wn,round(mp*100));assert(~isfile(file),'Preserve existing run.');
 load_system([mdl '.slx']);cleanup=onCleanup(@()close_system(mdl,0));ws=get_param(mdl,'ModelWorkspace');
 assignin(ws,'controller_id',ci);assignin(ws,'ctrl_wn',wn);assignin(ws,'m_p',mp);assignin(ws,'q_initial',cfg.q0');
 set_param(mdl,'StopTime',num2str(stop));o=sim(mdl);
 [time,z]=timeseries_matrix(o.get('arm_state'),4);[torque_time,tau]=timeseries_matrix(o.get('tau_command'),2);
 [reference_time,reference]=timeseries_matrix(o.get('reference_data'),6);[integral_time,integral]=timeseries_matrix(o.get('integral_error'),2);
 assert(abs(time(end)-stop)<1e-10&&all(isfinite([z(:);tau(:);integral(:)])),'Incomplete/nonfinite run; stop.');
 q=z(:,1:2);xy=[.25*cos(q(:,1))+.20*cos(sum(q,2)),.25*sin(q(:,1))+.20*sin(sum(q,2))];
 desired=zeros(size(xy));qdes=desired;dqd=desired;
 for j=1:numel(time),[qr,vr,xr]=reference_2r(time(j));desired(j,:)=xr';qdes(j,:)=qr';dqd(j,:)=vr';end
 ev=xy-desired;err=vecnorm(ev,2,2);m=time<2;tt=[time(m);2];ee=[err(m);interp1(time,err,2,'pchip')];
 refq=reference(:,1:2);refxy=[.25*cos(refq(:,1))+.20*cos(sum(refq,2)),.25*sin(refq(:,1))+.20*sin(sum(refq,2))];
 fk=max(vecnorm(refxy-reference(:,5:6),2,2));assert(fk<1e-9,'Reference acceptance failed; stop.');
 kp=evalin(ws,'Kp');kd=evalin(ws,'Kd');ki=evalin(ws,'Ki');
 law=(qdes-q).*kp'+(dqd-z(:,3:4)).*kd';
 if ci==2,g=cfg.g_coeff;g2=g(2)*cos(sum(q,2));law=law+[g(1)*cos(q(:,1))+g2,g2];end
 assert(isequal(time,torque_time)&&isequal(time,integral_time));law=law+integral.*ki';
 lawResidual=max(abs(law-tau),[],'all');assert(lawResidual<1e-10,'Control implementation mismatch.');
 peak=max(abs(tau),[],1);startup=max(abs(tau(torque_time<=.1,:)),[],1);tau0=tau(1,:);
 % Overshoot beyond terminal B along A->B direction, only during hold.
 along=(xy-[.15 .25])*[-.6;.8];holdOvershoot=max([0;along(time>=2)]);
 run=struct('controller_id',ci,'wn',wn,'mp',mp,'stop_time',stop,'time',time,'z',z,'xy',xy,'desired',desired, ...
 'qdes',qdes,'dqd',dqd,'error_vector',ev,'error_norm',err,'torque_time',torque_time,'tau',tau, ...
 'reference_time',reference_time,'reference',reference,'integral_time',integral_time,'integral',integral, ...
 'Kp',kp,'Kd',kd,'Ki',ki,'law_residual',lawResidual,'hold_overshoot_along_path_m',holdOvershoot);
 save(file,'run');runs{k}=run;
 rows{k}={sprintf('C%d',ci),mp,sqrt(trapz(tt,ee.^2)/2),max(ee),err(end),ev(end,1),ev(end,2),peak(1),peak(2),fk, ...
 wn,stop,tau0(1),tau0(2),startup(1),startup(2),holdOvershoot,max(abs(integral(:,1))),max(abs(integral(:,2))),err(find(time>=2,1))};
 fprintf('%s case%d C%d wn%d mp%.1f: RMS=%g end=%g peaks=[%g %g], startup=[%g %g]\n',group,k,ci,wn,mp,rows{k}{3},err(end),peak,startup);
 clear cleanup;
end
names={'controller','mp_actual_kg','motion_rms_m','motion_max_m','end_hold_error_m','end_error_x_m','end_error_y_m','peak_tau1_Nm','peak_tau2_Nm','reference_fk_max_error_m', ...
 'wn_rad_s','end_time_s','tau1_t0_Nm','tau2_t0_Nm','startup_0to0p1_peak_tau1_Nm','startup_0to0p1_peak_tau2_Nm','hold_overshoot_along_path_m','peak_integral_error1_rad_s','peak_integral_error2_rad_s','error_at2s_m'};
metrics=cell2table(vertcat(rows{:}),'VariableNames',names);writetable(metrics,['supp_' group '_metrics.csv']);
save(['supp_' group '_all.mat'],'runs','metrics');disp(metrics);fprintf('SUPPLEMENT_%s=PASS\n',upper(group));
end
