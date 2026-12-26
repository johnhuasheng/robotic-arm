function build_arm2()
root=fileparts(mfilename('fullpath'));cd(root);mdl='arm2';
if bdIsLoaded(mdl),close_system(mdl,0);end
load_system('sm_lib');load_system('nesl_utility');new_system(mdl);
ws=get_param(mdl,'ModelWorkspace');
assignin(ws,'m_p',.3);assignin(ws,'q_initial',deg2rad([30 -45]));
assignin(ws,'sw_upper',read_sw_inertia('upper_arm'));
assignin(ws,'sw_forearm',read_sw_inertia('forearm'));
set_param(mdl,'InitFcn','addpath(fileparts(get_param(bdroot,''FileName''))); arm2_load_inertia(bdroot);');
add_block('sm_lib/Frames and Transforms/World Frame',[mdl '/World'],'Position',[40 185 75 215]);
add_block('sm_lib/Utilities/Mechanism Configuration',[mdl '/Gravity'],'Position',[30 50 115 95], ...
 'GravityVector','[0 -9.81 0]','GravityVectorUnits','m/s^2');
add_block('nesl_utility/Solver Configuration',[mdl '/Solver'],'Position',[155 50 215 95]);
j1=make_joint(mdl,'Shoulder',250,180,'q_initial(1)');
s1=make_solid(mdl,'Upper STEP','upper_arm.STEP','sw_upper',415,60);
r1=make_offset(mdl,'Elbow offset',[.25 0 .01],420,180);
j2=make_joint(mdl,'Elbow',620,180,'q_initial(2)');
s2=make_solid(mdl,'Forearm STEP','forearm.STEP','sw_forearm',780,60);
r2=make_offset(mdl,'Tool offset',[.2 0 0],790,180);
add_block('sm_lib/Body Elements/Inertia',[mdl '/Payload mp'],'Position',[980 165 1050 235], ...
 'InertiaType','PointMass','Mass','m_p','MassUnits','kg','CenterOfMass','[0 0 0]','CenterOfMassUnits','m');
w=ph(mdl,'World');g=ph(mdl,'Gravity');sv=ph(mdl,'Solver');p=ph(mdl,'Payload mp');
link(mdl,w.RConn,j1.B);link(mdl,w.RConn,g.RConn);link(mdl,w.RConn,sv.RConn);
link(mdl,j1.F,s1.RConn);link(mdl,j1.F,r1.LConn);link(mdl,r1.RConn,j2.B);
link(mdl,j2.F,s2.RConn);link(mdl,j2.F,r2.LConn);link(mdl,r2.RConn,p.RConn);
add_block('simulink/Signal Routing/Mux',[mdl '/State mux'],'Inputs','4','Position',[1040 370 1045 470]);
add_block('simulink/Sinks/To Workspace',[mdl '/State data'],'VariableName','arm_state','SaveFormat','Timeseries', ...
 'MaxDataPoints','inf','Position',[1110 400 1220 440]);
ports=[j1.q,j2.q,j1.v,j2.v];units={'rad','rad','rad/s','rad/s'};
for k=1:4
 b=[mdl '/Sense ' num2str(k)];add_block('nesl_utility/PS-Simulink Converter',b,'Unit',units{k}, ...
  'Position',[820 320+60*k 900 350+60*k]);
 pp=get_param(b,'PortHandles');link(mdl,ports(k),pp.LConn);
 add_line(mdl,[get_param(b,'Name') '/1'],['State mux/' num2str(k)],'autorouting','on');
end
add_line(mdl,'State mux/1','State data/1','autorouting','on');
set_param(mdl,'SolverType','Variable-step','Solver','ode15s','StopTime','5', ...
 'RelTol','1e-10','AbsTol','1e-12','MaxStep','0.0005','ReturnWorkspaceOutputs','on', ...
 'SimMechanicsOpenEditorOnUpdate','off');
an=Simulink.Annotation(mdl,sprintf(['2R vertical-plane arm; q1 from +X, q2 relative; Z axes\n' ...
 'Gravity [0 -9.81 0] m/s^2; STEP visuals, custom SW CSV inertias\n' ...
 'Forearm offset +0.010 m Z; terminal point mass m_p\n' ...
 'No controller, no actuation torque, zero damping/springs']));an.Position=[300 10 1020 45];
save_system(mdl,fullfile(root,'arm2.slx'));
fprintf('BUILD_ARM2=PASS (saved; simulation compilation checked separately)\n');
close_system(mdl,0);
end
function p=make_joint(mdl,name,x,y,q)
b=[mdl '/' name];add_block('sm_lib/Joints/Revolute Joint',b,'Position',[x y x+65 y+100]);
p0=get_param(b,'PortHandles');p.B=p0.LConn(1);p.F=p0.RConn(1);
set_param(b,'PositionTargetSpecify','on','PositionTargetValue',q,'PositionTargetValueUnits','rad', ...
 'PositionTargetPriority','High','VelocityTargetSpecify','on','VelocityTargetValue','0', ...
 'VelocityTargetValueUnits','rad/s','VelocityTargetPriority','High','TorqueActuationMode','NoTorque', ...
 'MotionActuationMode','ComputedMotion','DampingCoefficient','0','SpringStiffness','0','SensePosition','on');
p1=get_param(b,'PortHandles');p.q=added(p0,p1);p0=p1;
set_param(b,'SenseVelocity','on');p1=get_param(b,'PortHandles');p.v=added(p0,p1);
end
function h=added(a,b)
h=setdiff([b.LConn b.RConn],[a.LConn a.RConn]);assert(numel(h)==1);
end
function p=make_solid(mdl,name,file,var,x,y)
b=[mdl '/' name];add_block('sm_lib/Body Elements/File Solid',b,'Position',[x y x+100 y+60], ...
 'ExtGeomFileName',file,'UnitType','FromFile','InertiaType','Custom', ...
 'Mass',[var '.mass'],'MassUnits','kg','CenterOfMass',[var '.com'],'CenterOfMassUnits','m', ...
 'MomentsOfInertia',[var '.moments'],'MomentsOfInertiaUnits','kg*m^2', ...
 'ProductsOfInertia',[var '.products'],'ProductsOfInertiaUnits','kg*m^2');p=get_param(b,'PortHandles');
end
function p=make_offset(mdl,name,vec,x,y)
b=[mdl '/' name];add_block('sm_lib/Frames and Transforms/Rigid Transform',b,'Position',[x y x+90 y+65], ...
 'TranslationMethod','Cartesian','TranslationCartesianOffset',mat2str(vec),'TranslationCartesianOffsetUnits','m');p=get_param(b,'PortHandles');
end
function p=ph(mdl,name),p=get_param([mdl '/' name],'PortHandles');end
function link(mdl,a,b),add_line(mdl,a(1),b(1),'autorouting','on');end
