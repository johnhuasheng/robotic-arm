function verify_dynamics()
root=fileparts(mfilename('fullpath'));cd(root);
f=fopen('results_stage1.txt','w','n','UTF-8');
fprintf(f,'2R stage1 actual-run report %s\n',char(datetime('now')));
fprintf(f,'Angles: q1 from +X, q2 relative, CCW+. Gravity [0 -9.81 0].\n');
fprintf(f,'A criterion <0.1%% each joint; B drift <1e-5. No threshold relaxation.\n');
fprintf(f,'File Solid: STEP geometry for visuals; Custom inertia entirely from massprops_table.csv.\n');
fprintf(f,'Mass kg, COM m, COM inertia kg*m^2. Simscape products=-[SW_Iyz SW_Izx SW_Ixy].\n');
if isfile('kinematics_results.txt'),fprintf(f,'\n%s\n',fileread('kinematics_results.txt'));end
fclose(f);
try
 audit_sw_inertia();
 verify_A();
 verify_B();
 verify_C();
 f=fopen('results_stage1.txt','a');fprintf(f,'\nSTAGE1_DYNAMICS=PASS\n');fclose(f);
catch e
 f=fopen('LOG.md','a','n','UTF-8');fprintf(f,'\nDynamics stopped:\n```\n%s\n```\n',getReport(e,'extended','hyperlinks','off'));fclose(f);
 f=fopen('results_stage1.txt','a');fprintf(f,'\nRUN_STOPPED: %s\n',e.message);fclose(f);
 if bdIsLoaded('arm2'),close_system('arm2',0);end
 rethrow(e);
end
end

function verify_A()
load_system('arm2.slx');mdl='arm2';
ws=get_param(mdl,'ModelWorkspace');assignin(ws,'q_hold',[0 0]);
for name={'Shoulder','Elbow'}
 b=[mdl '/' name{1}];
 set_param(b,'PositionTargetSpecify','off','VelocityTargetSpecify','off','MotionActuationMode','InputMotion','TorqueActuationMode','ComputedTorque');
 p0=get_param(b,'PortHandles');set_param(b,'SenseTorqueForce','on');p1=get_param(b,'PortHandles');tp=newport(p0,p1);
 % The prescribed-motion input is the unique physical input on the left after B.
 mp=p1.LConn(2);k=find(strcmp(name{1},{'Shoulder','Elbow'}));
 c=[mdl '/Hold ' num2str(k)];add_block('simulink/Sources/Constant',c,'Value',sprintf('q_hold(%d)',k),'Position',[30 330+70*k 100 360+70*k]);
 cv=[mdl '/Command ' num2str(k)];add_block('nesl_utility/Simulink-PS Converter',cv,'Unit','rad','FilteringAndDerivatives','zero', ...
  'Position',[130 330+70*k 210 360+70*k]);
 ph=get_param(cv,'PortHandles');add_line(mdl,[get_param(c,'Name') '/1'],[get_param(cv,'Name') '/1'],'autorouting','on');
 add_line(mdl,ph.RConn,mp,'autorouting','on');
 sc=[mdl '/Torque sensor ' num2str(k)];add_block('nesl_utility/PS-Simulink Converter',sc,'Unit','N*m','Position',[350 600+60*k 430 630+60*k]);
 ps=get_param(sc,'PortHandles');add_line(mdl,tp,ps.LConn,'autorouting','on');
 out=[mdl '/Torque data ' num2str(k)];add_block('simulink/Sinks/To Workspace',out,'VariableName',sprintf('tau%d',k), ...
  'SaveFormat','Timeseries','MaxDataPoints','inf','Position',[500 600+60*k 600 630+60*k]);
 add_line(mdl,[get_param(sc,'Name') '/1'],[get_param(out,'Name') '/1'],'autorouting','on');
end
poses=deg2rad([0 0;30 -45;-60 30;120 -60;-120 75]);
actual=zeros(5,2,2);analytic=actual;errors=actual;
for im=1:2
 mp=[0 .3];p=arm_parameters(mp(im));assignin(ws,'m_p',mp(im));
 for k=1:5
  assignin(ws,'q_hold',poses(k,:));set_param(mdl,'StopTime','0.02');o=sim(mdl);
  t1=o.get('tau1');t2=o.get('tau2');s=o.get('arm_state');
  assert(max(abs(s.Data(end,1:2)-poses(k,:)))<1e-9,'Prescribed posture mismatch.');
  actual(k,:,im)=[t1.Data(end) t2.Data(end)];[~,~,G]=arm_terms(poses(k,:),[0 0],p);
  analytic(k,:,im)=G';errors(k,:,im)=abs(actual(k,:,im)-G')./abs(G');
 end
end
save('validation_A_data.mat','poses','actual','analytic','errors');
f=fopen('results_stage1.txt','a');fprintf(f,'\nA: static gravity torque; applied actuation torque to hold pose\n');
for im=1:2
 fprintf(f,'mp=%.1f kg\n',(im-1)*.3);
 for k=1:5
  fprintf(f,'q=[%g,%g] deg; tau_sim=[%.12g,%.12g]; tau_analytic=[%.12g,%.12g] N*m; errors=[%.12g,%.12g] %%\n', ...
   rad2deg(poses(k,:)),actual(k,:,im),analytic(k,:,im),100*errors(k,:,im));
 end
end
mx=max(errors,[],'all');fprintf(f,'A maximum relative error=%.12g %%\nA_PASS=%d\n',100*mx,mx<.001);fclose(f);
fig=figure('Visible','off','Color','w','Position',[100 100 1100 700]);
for im=1:2
 subplot(2,1,im);plot(1:5,analytic(:,:,im),'-o','LineWidth',1.1);hold on;plot(1:5,actual(:,:,im),'x','MarkerSize',10,'LineWidth',1.5);
 grid on;ylabel('Hold torque (N m)');xlabel('Pose index');title(sprintf('Static gravity torque, m_p=%.1f kg',(im-1)*.3));
 legend('Analytic shoulder','Analytic elbow','Simscape shoulder','Simscape elbow','Location','best');
end
exportgraphics(fig,'validation_A_gravity.png','Resolution',160);close(fig);
close_system(mdl,0);
if ~(mx<.001),error('Stage1:AcceptanceStop','A FAILED: relative torque error %.12g%% >=0.1%%. User confirmation required.',100*mx);end
fprintf('VALIDATION_A=PASS max error=%.12g %%\n',100*mx);
end

function verify_B()
[time,z]=free_run(deg2rad([30 -45]),5,.3);p=arm_parameters(.3);E=zeros(size(time));K=E;V=E;
for k=1:numel(time)
 [M,~,~,V(k)]=arm_terms(z(k,1:2),z(k,3:4),p);K(k)=.5*z(k,3:4)*M*z(k,3:4)';E(k)=K(k)+V(k);
end
den=abs(E(1));assert(den>1e-8,'Initial energy denominator near zero.');drift=abs(E-E(1))/den;mx=max(drift);
save('validation_B_data.mat','time','z','E','K','V','drift','mx','p');
fig=figure('Visible','off','Color','w','Position',[100 100 1100 700]);
subplot(2,1,1);plot(time,[K V E],'LineWidth',1.1);grid on;ylabel('Energy (J)');legend('K','V','E');
subplot(2,1,2);plot(time,drift,'LineWidth',1.1);hold on;yline(1e-5,'r--','Acceptance limit');grid on;xlabel('Time (s)');ylabel('|E-E0|/|E0|');
exportgraphics(fig,'validation_B_energy.png','Resolution',160);close(fig);
f=fopen('results_stage1.txt','a');fprintf(f,'\nB: mp=0.3kg, q0=[30 -45]deg, dq0=0, actual end=%.12g s; samples=%d\n',time(end),numel(time));
fprintf(f,'V zero at shoulder Y=0; E0=%.15g J; denominator abs(E0), no baseline shifting.\n',E(1));
fprintf(f,'B maximum relative energy drift=%.15g; threshold <1e-5; B_PASS=%d\n',mx,mx<1e-5);fclose(f);
if ~(mx<1e-5),error('Stage1:AcceptanceStop','B FAILED: energy relative drift %.12g >=1e-5. User confirmation required; C not run.',mx);end
fprintf('VALIDATION_B=PASS drift=%.12g\n',mx);
end

function verify_C()
caseq={deg2rad([-85 0]),deg2rad([30 -45])};dur=[5 1];labels={'small','large'};
for c=1:2
 [time,z]=free_run(caseq{c},dur(c),.3);p=arm_parameters(.3);
 [~,ref]=ode113(@(t,z)arm_ode(t,z,p),time,[caseq{c}(:);0;0],odeset('RelTol',1e-11,'AbsTol',1e-13));
 delta=z-ref;angleError=max(abs(delta(:,1:2)),[],1);velocityError=max(abs(delta(:,3:4)),[],1);
 save(['validation_C_' labels{c} '_data.mat'],'time','z','ref','delta','angleError','velocityError','p');
 fig=figure('Visible','off','Color','w','Position',[100 100 1100 700]);
 for j=1:2
  subplot(2,1,j);plot(time,rad2deg(z(:,j)),'b-','LineWidth',1.1);hold on;plot(time,rad2deg(ref(:,j)),'r--');grid on;
  ylabel(sprintf('q_%d (deg)',j));legend('Simscape STEP + SW inertia','Independent ode113');
 end
 xlabel('Time (s)');exportgraphics(fig,['validation_C_' labels{c} '.png'],'Resolution',160);close(fig);
 f=fopen('results_stage1.txt','a');fprintf(f,'\nC %s: duration=%g s, max |q_sim-q_ode|=[%.12g %.12g] rad, max |dq_sim-dq_ode|=[%.12g %.12g] rad/s\n',labels{c},dur(c),angleError,velocityError);fclose(f);
end
f=fopen('results_stage1.txt','a');fprintf(f,'Large-amplitude double-pendulum motion can be chaotic and amplify small model/integration differences; compare only first 1s as requested. No trajectory-specific chaos proof claimed.\n');fclose(f);
end

function [time,z]=free_run(q0,duration,mp)
mdl='arm2';load_system('arm2.slx');ws=get_param(mdl,'ModelWorkspace');
assignin(ws,'q_initial',q0);assignin(ws,'m_p',mp);set_param(mdl,'StopTime',num2str(duration));
o=sim(mdl);s=o.get('arm_state');time=s.Time;z=s.Data;
assert(abs(time(end)-duration)<1e-9,'Incomplete simulation.');
assert(max(abs(z(1,1:2)-q0))<1e-8,'Wrong initial angle.');assert(max(abs(z(1,3:4)))<1e-8,'Wrong initial velocity.');
close_system(mdl,0);
end
function h=newport(a,b),h=setdiff([b.LConn b.RConn],[a.LConn a.RConn]);assert(numel(h)==1);end
