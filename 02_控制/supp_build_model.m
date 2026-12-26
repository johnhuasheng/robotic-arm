function supp_build_model()
root=fileparts(mfilename('fullpath'));cd(root);mdl='arm2_ctrl_supp';
assert(~isfile([mdl '.slx']),'New model name required; do not overwrite.');
copyfile('arm2_ctrl.slx',[mdl '.slx']);load_system([mdl '.slx']);
c=onCleanup(@()close_system(mdl,0));ws=get_param(mdl,'ModelWorkspace');
assignin(ws,'ctrl_wn',12);assignin(ws,'controller_id',1);assignin(ws,'m_p',.6);
set_param(mdl,'InitFcn','addpath(fileparts(get_param(bdroot,''FileName''))); supp_init_model(bdroot);');
supp_init_model(mdl);ctrl=[mdl '/Controller'];
set_param([ctrl '/Select C1 or C2'],'Value','double(controller_id==2)');
set_param([ctrl '/Torque command'],'Inputs','+++');
add_block('simulink/Continuous/Integrator',[ctrl '/Integral error'],'InitialCondition','[0;0]','Position',[420 520 460 550]);
add_block('simulink/Math Operations/Gain',[ctrl '/Ki'],'Gain','Ki','Multiplication','Element-wise(K.*u)','Position',[550 520 630 550]);
add_block('simulink/Sinks/To Workspace',[ctrl '/Integral data'],'VariableName','integral_error','SaveFormat','Timeseries','MaxDataPoints','inf','Position',[700 550 810 580]);
add_line(ctrl,'Position error/1','Integral error/1','autorouting','on');
add_line(ctrl,'Integral error/1','Ki/1','autorouting','on');
add_line(ctrl,'Integral error/1','Integral data/1','autorouting','on');
add_line(ctrl,'Ki/1','Torque command/3','autorouting','on');
set_param(mdl,'SimMechanicsOpenEditorOnUpdate','off','StopTime','3');
notes=find_system(mdl,'FindAll','on','Type','annotation');for h=notes',o=get_param(h,'Object');o.Text='Supplement: scan wn12/24/48, C1/C2; C3 pure PID, no model compensation. Source model preserved.';end
Simulink.BlockDiagram.arrangeSystem(ctrl);set_param(mdl,'SimulationCommand','update');save_system(mdl);
disp('SUPPLEMENT_BUILD=PASS');
end
