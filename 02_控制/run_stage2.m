function run_stage2()
root=fileparts(mfilename('fullpath'));cd(root);addpath(root);
check_reference();
if ~isfile('arm2_ctrl.slx'),build_control();end
run_experiments();
end
