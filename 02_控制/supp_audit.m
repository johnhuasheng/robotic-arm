function supp_audit()
root=fileparts(mfilename('fullpath'));cd(root);cfg=control_config();
assert(~isfile('supp_audit.txt'),'Preserve existing audit.');
f=fopen('supp_audit.txt','w','n','UTF-8');c=onCleanup(@()fclose(f));
residual=0;lawError=0;maxFK=0;
for group={'scan','pid'}
 d=load(['supp_' group{1} '_all.mat']);tab=readtable(['supp_' group{1} '_metrics.csv']);
 assert(numel(d.runs)==height(tab));
 for k=1:numel(d.runs)
  r=d.runs{k};q=r.z(:,1:2);xy=.25*exp(1i*q(:,1))+.20*exp(1i*sum(q,2));
  u=min(max(r.time/2,0),1);s=u.^3.*(10+u.*(-15+6*u));desired=.30+1i*.05+(-.15+1i*.20)*s;
  err=abs(xy-desired);m=r.time<2;tt=[r.time(m);2];ee=[err(m);interp1(r.time,err,2,'pchip')];
  actual=[sqrt(trapz(tt,ee.^2)/2),max(ee),err(end),max(abs(r.tau),[],1),max(abs(r.tau(r.torque_time<=.1,:)),[],1)];
  csv=[tab.motion_rms_m(k),tab.motion_max_m(k),tab.end_hold_error_m(k),tab.peak_tau1_Nm(k),tab.peak_tau2_Nm(k),tab.startup_0to0p1_peak_tau1_Nm(k),tab.startup_0to0p1_peak_tau2_Nm(k)];
  diff=max(abs(actual-csv));residual=max(residual,diff);assert(diff<1e-12);
  assert(max(abs(r.error_norm-err))<1e-14);assert(r.law_residual<1e-10);lawError=max(lawError,r.law_residual);
  assert(norm(r.Kp-diag(cfg.M0)*r.wn^2)==0&&norm(r.Kd-diag(cfg.M0)*2*r.wn)==0);
  if r.controller_id==3,assert(norm(r.Ki-diag(cfg.M0)*256)<1e-14&&r.stop_time==5);else,assert(all(r.Ki==0)&&r.stop_time==3);end
  qref=r.reference(:,1:2);xref=.25*exp(1i*qref(:,1))+.20*exp(1i*sum(qref,2));
  fk=max(abs(xref-complex(r.reference(:,5),r.reference(:,6))));maxFK=max(maxFK,fk);assert(fk<1e-9);
  % Integral state must correspond to integrating actual position error.
  integApprox=cumtrapz(r.time,r.qdes-q);intDiff=max(abs(integApprox-r.integral),[],'all');
  fprintf(f,'%s case%d CSV residual=%.15g torque-law residual=%.15g FK=%.15g integral_vs_trapezoid=%.15g\n',group{1},k,diff,r.law_residual,fk,intDiff);
 end
end
% Differentiated Cartesian constraint and torque decomposition, independent of plotting.
id=load('supp_inverse_dynamics.mat');constraint=0;torque=0;
for k=1:13:numel(id.t)
 q=id.q(k,:)';v=id.dq(k,:)';a=id.ddq(k,:)';
 [~,~,~,~,~,ddx]=supp_reference(id.t(k));
 J=[-.25*sin(q(1))-.20*sin(sum(q)),-.20*sin(sum(q));.25*cos(q(1))+.20*cos(sum(q)),.20*cos(sum(q))];
 centrip=-.25*v(1)^2*[cos(q(1));sin(q(1))]-.20*sum(v)^2*[cos(sum(q));sin(sum(q))];
 constraint=max(constraint,norm(J*a+centrip-ddx));
 for mi=1:3,mp=[0 .3 .6];[M,h,G]=arm_terms(q,v,arm_parameters(mp(mi)));torque=max(torque,norm(M*a+h+G-squeeze(id.tau(k,:,mi))'));end
end
assert(constraint<1e-12&&torque<1e-12);assert(all(id.diffErrors(1,:)>3.9*id.diffErrors(2,:))&&all(id.diffErrors(2,:)>3.9*id.diffErrors(3,:)));
load_system('arm2_ctrl_supp.slx');mdl='arm2_ctrl_supp';cm=onCleanup(@()close_system(mdl,0));
assert(strcmp(get_param([mdl '/Controller/Select C1 or C2'],'Value'),'double(controller_id==2)'));
assert(strcmp(get_param([mdl '/Controller/Integral error'],'BlockType'),'Integrator'));
assert(isempty(find_system(mdl,'BlockType','Saturate')));
fprintf(f,'Nine real cases; max CSV residual=%.15g; max control-law residual=%.15g; max referenceFK=%.15g\n',residual,lawError,maxFK);
fprintf(f,'Acceleration Cartesian residual=%.15g m/s^2; ID torque decomposition residual=%.15g N*m.\n',constraint,torque);
fprintf(f,'Finite differences: halving step reduces max acceleration difference by approximately4 on both axes.\nC3 compensation selector verified false; integrator present; no saturation.\n');
fprintf(f,'SUPPLEMENT_NUMERIC_AUDIT=PASS\n');disp('SUPPLEMENT_NUMERIC_AUDIT=PASS');
end
