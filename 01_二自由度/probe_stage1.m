function probe_stage1()
root=fileparts(mfilename('fullpath')); cd(root);
fprintf('MATLAB %s\n',version); disp(ver('robotics'));
robot=rigidBodyTree('DataFormat','row');
fprintf('rigidBodyTree instantiated, NumBodies=%d\n',robot.NumBodies);
load_system('sm_lib'); load_system('nesl_utility');
for name={'sm_lib/Joints/Revolute Joint','nesl_utility/Simulink-PS Converter','sm_lib/Body Elements/Inertia'}
 b=name{1}; fprintf('\nBLOCK %s\n',b); p=get_param(b,'DialogParameters');
 for key=fieldnames(p)'
  fprintf('%s=',key{1}); disp(get_param(b,key{1}));
 end
end
fprintf('STAGE1_ENVIRONMENT=PASS\n');
end
