function diagnose_signal_shapes()
% Compile/read only. Do not run another experiment after the stop condition.
root=fileparts(mfilename('fullpath'));cd(root);mdl='arm2_ctrl';load_system([mdl '.slx']);
f=fopen('signal_shape_diagnosis.txt','w','n','UTF-8');clean=onCleanup(@()fclose(f));
fprintf(f,'DIAGNOSTIC ONLY: compilation and port metadata, no simulation.\n');
feval(mdl,[],[],[],'compile');term=onCleanup(@()feval(mdl,[],[],[],'term'));
for name={'State mux','Controller/Quintic elbow-up reference','Controller/Desired mux','Controller/Torque command','Controller'}
 b=[mdl '/' name{1}];p=get_param(b,'CompiledPortDimensions');
 fprintf(f,'\n%s\n%s\n',b,evalc('disp(p)'));
end
for name={'State data','Reference data','Torque data'}
 b=[mdl '/' name{1}];ps=get_param(b,'DialogParameters');
 fprintf(f,'\n%s\n',b);
 for key=fieldnames(ps)'
  if contains(lower(key{1}),{'save','format','dimension'}),fprintf(f,'%s=%s\n',key{1},string(get_param(b,key{1})));end
 end
end
clear term;close_system(mdl,0);
fprintf(f,'DIAGNOSTIC_COMPLETE; no gain, threshold, model file or phase1 file changed.\n');
end
