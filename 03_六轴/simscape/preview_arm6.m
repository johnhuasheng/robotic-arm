function preview_arm6()
% 3d: opens the real Mechanics Explorer of arm6 in a desktop MATLAB session for the screenshot (results_3d.txt must pass);
% pose and load of validation B (q0 = [20 40 -80 30 50 0] deg, m_p = 0.5 kg). The model is not saved.
% Run: matlab -desktop -r preview_arm6 -logfile preview_arm6_log.txt; then View convention Y up (XY Front), isometric, Fit to View.
root = fileparts(mfilename('fullpath')); cd(root);
r = fileread(fullfile(root, 'results_3d.txt'));
assert(~contains(r, 'FAIL') && contains(r, 'PASS'), 'Simscape validation must pass before the screenshot preview.');
mdl = 'arm6'; load_system(fullfile(root, 'arm6.slx'));
ws = get_param(mdl, 'ModelWorkspace'); assignin(ws, 'q0', deg2rad([20 40 -80 30 50 0])); assignin(ws, 'm_p', 0.5);
open_system(mdl);
set_param(mdl, 'SimMechanicsOpenEditorOnUpdate', 'on');
set_param(mdl, 'SimulationCommand', 'update');
fprintf('PREVIEW_READY: Mechanics Explorer for arm6, q0 = [20 40 -80 30 50 0] deg, m_p = 0.5 kg\n');
end
