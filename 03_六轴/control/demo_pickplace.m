function R = demo_pickplace(mObj, showGui)
% Pick-and-place demo in Simscape: motors drive the six joints (computed torque, motor torque limits), the gripper
% fingers open and close (parallelogram linkage), and the arm picks three objects from their stands and stacks them on
% the place stand (Cartesian straight approach and retreat; task from demo_task).
%   demo_pickplace            % opens arm6_demo with the Mechanics Explorer and runs it (objects 0.25 kg each)
%   demo_pickplace(0.5)       % heavier objects
%   R = demo_pickplace(0.25, false)   % without opening any window (batch check)
% Mechanics Explorer: View convention -> Y up (XY Front), View -> Standard Views -> Isometric, View -> Fit to View.
% Before running once: build_demo_model (creates arm6_demo.slx from simscape\arm6.slx and cad\demo_gripper).
if nargin < 1, mObj = 0.25; end
if nargin < 2, showGui = true; end
global DEMO
root = fileparts(mfilename('fullpath')); kin = fullfile(fileparts(root), 'kinematics'); addpath(root, kin);
P = params_6r(); M = cad_mass_model_6r(fullfile(fileparts(root), 'cad', 'massprops_parts.csv'));
D = demo_task(P); TR = D.TR;
L = M.load; L.m(6) = 0;
DEMO = D;                                    % task, schedule and gripper transitions (DEMO.grip, used by demo_grip)
DEMO.P = P; DEMO.arm = M.arm; DEMO.gripBody = M.grip; DEMO.load = L; DEMO.mObj = mObj; DEMO.kp = 144; DEMO.kd = 24;
% motor torque limits: 3b requirement (SF 2) per drive, M6 from m6_sizing (the 3b value is a placeholder)
Dq = readtable(fullfile(kin, 'results', '3b_drive_requirements.csv'), 'TextType', 'string', 'VariableNamingRule', 'preserve');
S6 = readtable(fullfile(kin, 'results', 'm6_sizing.csv')); tauMax = Dq.required_SF2_Nm.';
tauMax(6) = max(tauMax(6), S6.required_SF2_Nm(S6.e_mm == 10));
mdl = 'arm6_demo';
if showGui   % an open model is reused: after close_system + reopen in one session the Explorer did not reappear
    open_system(fullfile(root, [mdl '.slx']));
else
    if bdIsLoaded(mdl), close_system(mdl, 0); end
    load_system(fullfile(root, [mdl '.slx']));
end
ws = get_param(mdl, 'ModelWorkspace'); assignin(ws, 'q0', TR.Q(1,:)); assignin(ws, 'm_p', 0); assignin(ws, 'tau_max', tauMax);
set_param(mdl, 'StopTime', num2str(TR.tend + 0.5), 'SimMechanicsOpenEditorOnUpdate', onoff(showGui));
fprintf('demo: 3 objects of %.2f kg, grip at t = [%s] s, release at t = [%s] s, end %.2f s\n', mObj, ...
    sprintf(' %.2f', D.tAttach), sprintf(' %.2f', D.tDetach), TR.tend + 0.5);
if showGui   % start like the Run button: the Mechanics Explorer opens and animates also on repeated runs in one session
    set_param(mdl, 'SimulationCommand', 'start'); pause(1);
    while ~strcmp(get_param(mdl, 'SimulationStatus'), 'stopped'), pause(0.5); end
    o = evalin('base', get_param(mdl, 'ReturnWorkspaceOutputsName'));
else
    o = sim(mdl);
end
s = o.get('arm_state'); u = o.get('tau_cmd'); t = s.Time; X = s.Data; U = squeeze(u.Data); if size(U,1) ~= numel(u.Time), U = U.'; end
er = zeros(numel(t),1); for k = 1:numel(t), Kr = fk_6r(ref_6r(TR, t(k)), P); er(k) = norm(X(k,13:15).' - Kr.TCP); end
tcpAt = @(tt) interp1(t, X(:,13:15), tt).';                     % measured TCP (Simscape sensor)
gA = zeros(1,3); gD = gA; obj = demo_object(t(end));
for i = 1:3
    Kp = fk_6r(D.qPick(i,:), P); Kl = fk_6r(D.qPlace(i,:), P);
    gA(i) = norm(tcpAt(D.tAttach(i)) - Kp.TCP); gD(i) = norm(tcpAt(D.tDetach(i)) - Kl.TCP);
end
w0 = demo_grip(0); wo = demo_grip(D.tAttach(1) - D.tClose - 0.05); wc = demo_grip(D.tAttach(1));
pad = @(y) 18 + 2000*y(4);                                       % distance between the pads (mm)
R = struct('t', t, 'err', er, 'maxErr', max(er), 'finalErr', er(end), 'peakTau', max(abs(U)), 'tauMax', tauMax, ...
    'gripAtAttach', gA, 'gripAtDetach', gD, 'objEnd', reshape(obj, 6, 3)', 'padOpen', pad(wo), 'padClosed', pad(wc), ...
    'saturated', any(abs(U) >= tauMax - 1e-12, 'all'), ...
    'q', X(:,1:6), 'tcp', X(:,13:15), 'tauTime', u.Time, 'tau', U);   % time series (Simscape), used by web/export_web_data
fprintf('TCP tracking error (measured vs reference): max %.3g mm, final %.3g mm\n', 1000*R.maxErr, 1000*R.finalErr);
fprintf('gripper pads: %.1f mm at home, %.1f mm open, %.1f mm closed on the 18 mm object\n', pad(w0), R.padOpen, R.padClosed);
for i = 1:3
    fprintf('object %d: from [%s] mm to [%s] mm; measured TCP at grip %.3g mm, at release %.3g mm from the object\n', i, ...
        sprintf(' %.1f', 1000*D.pick(i,:)), sprintf(' %.1f', 1000*R.objEnd(i,1:3)), 1000*gA(i), 1000*gD(i));
end
fprintf('peak motor torque M1..M6 = [%s] N*m, limits [%s] N*m, limit reached: %d\n', sprintf(' %.3f', R.peakTau), sprintf(' %.3f', tauMax), R.saturated);
if ~showGui, close_system(mdl, 0); end
if nargout == 0, clear R; end                % plain 'demo_pickplace' prints the summary only
end
function s = onoff(b), if b, s = 'on'; else, s = 'off'; end, end
