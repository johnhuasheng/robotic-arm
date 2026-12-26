function build_control()
root=fileparts(mfilename('fullpath'));cd(root);stage1=fullfile(fileparts(root),'01_二自由度');
addpath(root,stage1);mdl='arm2_ctrl';
if bdIsLoaded(mdl),close_system(mdl,0);end
assert(~isfile([mdl '.slx']),'Control model already exists; archive it before rebuilding.');
copyfile(fullfile(stage1,'arm2.slx'),[mdl '.slx']);load_system([mdl '.slx']);
set_param(mdl,'InitFcn','addpath(fileparts(get_param(bdroot,''FileName''))); init_control_model(bdroot);');
cfg=control_config();ws=get_param(mdl,'ModelWorkspace');
assignin(ws,'q_initial',cfg.q0');assignin(ws,'m_p',.3);assignin(ws,'controller_id',2);
init_control_model(mdl);
set_param([mdl '/Upper STEP'],'ExtGeomFileName',fullfile(stage1,'upper_arm.STEP'));
set_param([mdl '/Forearm STEP'],'ExtGeomFileName',fullfile(stage1,'forearm.STEP'));
torquePorts=zeros(1,2);names={'Shoulder','Elbow'};
for i=1:2
 b=[mdl '/' names{i}];p0=get_param(b,'PortHandles');
 set_param(b,'TorqueActuationMode','InputTorque','MotionActuationMode','ComputedMotion');
 p1=get_param(b,'PortHandles');h=setdiff([p1.LConn p1.RConn],[p0.LConn p0.RConn]);
 assert(numel(h)==1,'Cannot identify new torque input.');torquePorts(i)=h;
end
ctrl=[mdl '/Controller'];add_block('built-in/Subsystem',ctrl,'Position',[450 810 750 1000]);
add_block('built-in/Inport',[ctrl '/q'],'Port','1','Position',[20 90 50 110]);
add_block('built-in/Inport',[ctrl '/dq'],'Port','2','Position',[20 200 50 220]);
add_block('built-in/Outport',[ctrl '/tau'],'Port','1','Position',[1040 170 1070 190]);
add_block('built-in/Outport',[ctrl '/desired'],'Port','2','Position',[1040 340 1070 360]);
add_block('simulink/Sources/Clock',[ctrl '/Clock'],'Position',[20 20 50 50]);
ref=[ctrl '/Quintic elbow-up reference'];add_block('simulink/User-Defined Functions/MATLAB Function',ref,'Position',[100 15 285 70]);
chart=find(sfroot,'-isa','Stateflow.EMChart','Path',ref);
chart.Script=sprintf('function [qd,dqd,xd]=reference(t)\n[qd,dqd,xd]=reference_2r(t);\nend\n');
add_block('simulink/Math Operations/Sum',[ctrl '/Position error'],'Inputs','+-','Position',[350 80 375 115]);
add_block('simulink/Math Operations/Sum',[ctrl '/Velocity error'],'Inputs','+-','Position',[350 190 375 225]);
add_block('simulink/Math Operations/Gain',[ctrl '/Kp'],'Gain','Kp','Multiplication','Element-wise(K.*u)','Position',[420 80 500 115]);
add_block('simulink/Math Operations/Gain',[ctrl '/Kd'],'Gain','Kd','Multiplication','Element-wise(K.*u)','Position',[420 190 500 225]);
add_block('simulink/Math Operations/Sum',[ctrl '/PD'],'Inputs','++','Position',[555 125 585 175]);
add_block('simulink/Sources/Constant',[ctrl '/Nominal gravity coefficients'],'Value','g_coeff','Position',[310 400 460 435]);
grav=[ctrl '/G nominal'];add_block('simulink/User-Defined Functions/MATLAB Function',grav,'Position',[510 330 665 400]);
ch=find(sfroot,'-isa','Stateflow.EMChart','Path',grav);
ch.Script=sprintf(['function G=gravity(q,c)\n' ...
 'G=[c(1)*cos(q(1))+c(2)*cos(q(1)+q(2));c(2)*cos(q(1)+q(2))];\nend\n']);
add_block('simulink/Sources/Constant',[ctrl '/Select C1 or C2'],'Value','controller_id-1','Position',[650 250 760 280]);
add_block('simulink/Sources/Constant',[ctrl '/No compensation'],'Value','[0;0]','Position',[650 440 760 470]);
add_block('simulink/Signal Routing/Switch',[ctrl '/Gravity switch'],'Threshold','0.5','Position',[810 320 855 395]);
add_block('simulink/Math Operations/Sum',[ctrl '/Torque command'],'Inputs','++','Position',[940 155 970 205]);
add_block('simulink/Signal Routing/Mux',[ctrl '/Desired mux'],'Inputs','3','Position',[925 320 930 385]);
wire(ctrl,'Clock/1','Quintic elbow-up reference/1');
wire(ctrl,'Quintic elbow-up reference/1','Position error/1');wire(ctrl,'q/1','Position error/2');
wire(ctrl,'Quintic elbow-up reference/2','Velocity error/1');wire(ctrl,'dq/1','Velocity error/2');
wire(ctrl,'Position error/1','Kp/1');wire(ctrl,'Velocity error/1','Kd/1');
wire(ctrl,'Kp/1','PD/1');wire(ctrl,'Kd/1','PD/2');wire(ctrl,'q/1','G nominal/1');
wire(ctrl,'Nominal gravity coefficients/1','G nominal/2');
wire(ctrl,'G nominal/1','Gravity switch/1');wire(ctrl,'Select C1 or C2/1','Gravity switch/2');wire(ctrl,'No compensation/1','Gravity switch/3');
wire(ctrl,'PD/1','Torque command/1');wire(ctrl,'Gravity switch/1','Torque command/2');wire(ctrl,'Torque command/1','tau/1');
for i=1:3,wire(ctrl,['Quintic elbow-up reference/' num2str(i)],['Desired mux/' num2str(i)]);end
wire(ctrl,'Desired mux/1','desired/1');
add_block('simulink/Signal Routing/Demux',[mdl '/Split q dq'],'Outputs','[2 2]','Position',[300 800 305 930]);
wire(mdl,'State mux/1','Split q dq/1');wire(mdl,'Split q dq/1','Controller/1');wire(mdl,'Split q dq/2','Controller/2');
add_block('simulink/Signal Routing/Demux',[mdl '/Split torques'],'Outputs','2','Position',[850 800 855 900]);
wire(mdl,'Controller/1','Split torques/1');
for i=1:2
 b=[mdl '/Torque input ' num2str(i)];add_block('nesl_utility/Simulink-PS Converter',b,'Unit','N*m', ...
  'Position',[100+150*(i-1) 570 190+150*(i-1) 610]);
 pp=get_param(b,'PortHandles');wire(mdl,['Split torques/' num2str(i)],['Torque input ' num2str(i) '/1']);
 add_line(mdl,pp.RConn,torquePorts(i),'autorouting','on');
end
add_block('simulink/Sinks/To Workspace',[mdl '/Torque data'],'VariableName','tau_command','SaveFormat','Timeseries', ...
 'MaxDataPoints','inf','Position',[1020 800 1130 840]);wire(mdl,'Controller/1','Torque data/1');
add_block('simulink/Sinks/To Workspace',[mdl '/Reference data'],'VariableName','reference_data','SaveFormat','Timeseries', ...
 'MaxDataPoints','inf','Position',[1020 930 1130 970]);wire(mdl,'Controller/2','Reference data/1');
set_param(mdl,'StopTime','3','RelTol','1e-9','AbsTol','1e-11','MaxStep','0.0005','SimMechanicsOpenEditorOnUpdate','off');
annotations=find_system(mdl,'FindAll','on','Type','annotation');
for h=annotations'
 a=get_param(h,'Object');a.Text=sprintf(['2R torque-controlled arm; STEP visuals + read-only phase1 SW inertia\n' ...
 'C1=PD, C2=PD+G(q,mp_nom=0.3kg); shared fixed Kp/Kd\n' ...
 'Quintic Cartesian line A->B: 2s motion, 1s hold; negative-q2 elbow-up\n' ...
 'q1 from +X, q2 relative, gravity -Y; no torque saturation']);
end
Simulink.BlockDiagram.arrangeSystem(ctrl);
save_system(mdl);set_param(mdl,'SimulationCommand','update');save_system(mdl);
fprintf('CONTROL_BUILD=PASS; source copied, two torque inputs, q/dq feedback, switchable C1/C2\n');
close_system(mdl,0);
end
function wire(mdl,a,b),add_line(mdl,a,b,'autorouting','on');end
