function preview_mechanics()
root=fileparts(mfilename('fullpath'));cd(root);
assert(contains(fileread('results_stage1.txt'),'STAGE1_DYNAMICS=PASS'),'Validation must pass before screenshot preview.');
load_system('arm2.slx');
ws=get_param('arm2','ModelWorkspace');assignin(ws,'q_initial',deg2rad([30 -45]));assignin(ws,'m_p',.3);
open_system('arm2');
set_param('arm2','SimMechanicsOpenEditorOnUpdate','on');
set_param('arm2','SimulationCommand','update');
fprintf('PREVIEW_READY: actual Mechanics Explorer for arm2, q=[30 -45] deg, mp=0.3kg.\n');
% Leave this user-visible desktop session open for real window screenshots.
end
