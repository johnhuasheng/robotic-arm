function verify_arm6()
% 3d validation of arm6.slx against the independent MATLAB model (kinematics\fk_6r, rne_6r with the same
% SolidWorks inertia via cad_mass_model_6r). Criteria reused from stage 1 (not relaxed):
%  A static gravity torque relative error < 0.1 % (|tau| < 1e-6 N*m reported as absolute) and TCP < 1e-9 m;
%  B 5 s free-motion energy drift |E-E0|/|E0| < 1e-5 (potential zero at the table plane Y = 0);
%  C first 1 s of free motion compared with an independent ode113 forward-dynamics run (reported, no threshold).
root = fileparts(mfilename('fullpath')); cd(root);
addpath(fullfile(fileparts(root), 'kinematics'));
P = params_6r(); M = cad_mass_model_6r(fullfile(fileparts(root), 'cad', 'massprops_parts.csv'));
f = fopen('results_3d.txt', 'w', 'n', 'UTF-8'); cl = onCleanup(@() fclose(f));
say = @(varargin) lg(f, sprintf(varargin{:}));
say('3d Simscape validation %s  MATLAB %s', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), version);
fails = {};
%% A: static holds
mdl = 'arm6'; load_system(fullfile(root, 'arm6.slx')); ws = get_param(mdl, 'ModelWorkspace'); assignin(ws, 'q_hold', zeros(1,6));
for k = 1:6
    b = sprintf('%s/J%d', mdl, k);
    set_param(b, 'PositionTargetSpecify', 'off', 'VelocityTargetSpecify', 'off', 'MotionActuationMode', 'InputMotion', 'TorqueActuationMode', 'ComputedTorque');
    p0 = get_param(b, 'PortHandles'); set_param(b, 'SenseTorqueForce', 'on'); p1 = get_param(b, 'PortHandles'); tp = setdiff([p1.LConn p1.RConn], [p0.LConn p0.RConn]);
    mp = p1.LConn(2);
    c = sprintf('%s/Hold %d', mdl, k); add_block('simulink/Sources/Constant', c, 'Value', sprintf('q_hold(%d)', k), 'Position', [30 1300+70*k 100 1330+70*k]);
    cv = sprintf('%s/Command %d', mdl, k); add_block('nesl_utility/Simulink-PS Converter', cv, 'Unit', 'rad', 'FilteringAndDerivatives', 'zero', 'Position', [130 1300+70*k 210 1330+70*k]);
    add_line(mdl, sprintf('Hold %d/1', k), sprintf('Command %d/1', k), 'autorouting', 'on');
    pc = get_param(cv, 'PortHandles'); add_line(mdl, pc.RConn, mp, 'autorouting', 'on');
    sc = sprintf('%s/Torque sensor %d', mdl, k); add_block('nesl_utility/PS-Simulink Converter', sc, 'Unit', 'N*m', 'Position', [350 1300+70*k 430 1330+70*k]);
    ps = get_param(sc, 'PortHandles'); add_line(mdl, tp, ps.LConn, 'autorouting', 'on');
    out = sprintf('%s/Torque data %d', mdl, k); add_block('simulink/Sinks/To Workspace', out, 'VariableName', sprintf('tau%d', k), 'SaveFormat', 'Timeseries', 'MaxDataPoints', 'inf', 'Position', [500 1300+70*k 600 1330+70*k]);
    add_line(mdl, sprintf('Torque sensor %d/1', k), sprintf('Torque data %d/1', k), 'autorouting', 'on');
end
poses = deg2rad([0 0 0 0 0 0; 30 60 -100 0 -40 0; 26.5651 59.8132 -118.0895 0 -31.7237 26.5651; -120 20 -60 45 60 30; 90 120 -30 -90 90 -45]);
mxRel = 0; mxAbs = 0; mxTcp = 0;
for mpv = [0 0.5]
    assignin(ws, 'm_p', mpv); Ld = M.load; Ld.m(6) = mpv;
    for k = 1:size(poses,1)
        assignin(ws, 'q_hold', poses(k,:)); set_param(mdl, 'StopTime', '0.02'); o = sim(mdl);
        s = o.get('arm_state'); ts = zeros(1,6); for j = 1:6, v = o.get(sprintf('tau%d', j)); ts(j) = v.Data(end); end
        assert(max(abs(s.Data(end,1:6) - poses(k,:))) < 1e-9, 'prescribed pose mismatch');
        z = zeros(1,6); ta = rne_6r(poses(k,:), z, z, P, M.arm) + rne_6r(poses(k,:), z, z, P, M.grip) + rne_6r(poses(k,:), z, z, P, Ld);
        K = fk_6r(poses(k,:), P); dt = norm(s.Data(end,13:15).' - K.TCP); mxTcp = max(mxTcp, dt);
        big = abs(ta) >= 1e-6; rel = abs(ts - ta)./abs(ta); rel(~big) = 0; ab = abs(ts - ta); ab(big) = 0;
        mxRel = max(mxRel, max(rel)); mxAbs = max(mxAbs, max(ab));
        say('A m_p=%.1f q=[%s] deg: tau_sim=[%s] tau_rne=[%s] N*m, max rel %.3e %%, TCP err %.2e m', mpv, sprintf(' %g', round(rad2deg(poses(k,:)), 4)), ...
            sprintf(' %.9g', ts), sprintf(' %.9g', ta), 100*max(rel), dt);
    end
end
say('A: max relative error %.6e %% (limit 0.1 %%), max abs error on |tau|<1e-6 %.3e N*m, max TCP error %.3e m (limit 1e-9) -> %s', 100*mxRel, mxAbs, mxTcp, pf(mxRel < 1e-3 && mxTcp < 1e-9));
if ~(mxRel < 1e-3 && mxTcp < 1e-9), fails{end+1} = 'A'; end
close_system(mdl, 0);
%% B: free motion energy, C: comparison with ode113
q0 = deg2rad([20 40 -80 30 50 0]); mpv = 0.5; Ld = M.load; Ld.m(6) = mpv;
load_system(fullfile(root, 'arm6.slx')); ws = get_param(mdl, 'ModelWorkspace');
assignin(ws, 'q0', q0); assignin(ws, 'm_p', mpv); set_param(mdl, 'StopTime', '5');
o = sim(mdl); s = o.get('arm_state'); t = s.Time; Z = s.Data; close_system(mdl, 0);
assert(abs(t(end) - 5) < 1e-9 && max(abs(Z(1,1:6) - q0)) < 1e-8 && max(abs(Z(1,7:12))) < 1e-8, 'free run start/end mismatch');
sets = {M.arm, M.grip, Ld}; E = zeros(size(t));
for k = 1:numel(t), E(k) = energy(Z(k,1:6), Z(k,7:12), P, sets); end
drift = abs(E - E(1))/abs(E(1));
say('B: q0=[20 40 -80 30 50 0] deg, m_p=0.5, %d samples to t=%.3f s; E0=%.12g J (zero at Y=0, denominator |E0|); max drift %.6e (limit 1e-5) -> %s', numel(t), t(end), E(1), max(drift), pf(max(drift) < 1e-5));
if ~(max(drift) < 1e-5), fails{end+1} = 'B'; end
tc = t(t <= 1);
[~, ref] = ode113(@(tt, x) fd(x, P, sets), tc, [q0 zeros(1,6)].', odeset('RelTol', 1e-11, 'AbsTol', 1e-13));
dq = max(abs(Z(1:numel(tc),1:6) - ref(:,1:6))); dv = max(abs(Z(1:numel(tc),7:12) - ref(:,7:12)));
say('C: first 1 s vs ode113 + own RNE: max |dq| = [%s] rad, max |dqdot| = [%s] rad/s', sprintf(' %.3e', dq), sprintf(' %.3e', dv));
save('validation_3d_data.mat', 'poses', 't', 'Z', 'E', 'drift', 'tc', 'ref');
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [0 0 900 700]);
subplot(3,1,1); plot(t, rad2deg(Z(:,1:6))); grid on; ylabel('q / deg'); legend(arrayfun(@(i) sprintf('q%d', i), 1:6, 'UniformOutput', false), 'Location', 'eastoutside'); title('Simscape free motion (no actuation, no damping)');
subplot(3,1,2); semilogy(t, max(drift, 1e-16)); hold on; yline(1e-5, 'r--', 'limit'); grid on; ylabel('|E-E_0|/|E_0|');
subplot(3,1,3); plot(tc, rad2deg(Z(1:numel(tc),1:6) - ref(:,1:6))); grid on; ylabel('q_{sim} - q_{ode} / deg'); xlabel('t / s');
exportgraphics(fig, 'validation_3d.png', 'Resolution', 150); close(fig);
if isempty(fails), say('3D_VALIDATION=PASS'); else, say('3D_VALIDATION=FAIL (%s)', strjoin(fails, ',')); error('3d validation failed: %s', strjoin(fails, ',')); end
end

function E = energy(q, qd, P, sets)
P0 = P; P0.g = [0; 0; 0]; Mq = zeros(6); z = zeros(1,6);
for i = 1:6, e = z; e(i) = 1; for s = 1:numel(sets), Mq(:,i) = Mq(:,i) + rne_6r(q, z, e, P0, sets{s}).'; end, end
K = fk_6r(q, P); V = 0;
for s = 1:numel(sets), for i = 1:6, c = K.p(:,i) + K.R(:,:,i)*sets{s}.c(:,i); V = V + sets{s}.m(i)*9.81*c(2); end, end
E = 0.5*qd(:).'*Mq*qd(:) + V;
end
function dx = fd(x, P, sets)
q = x(1:6).'; qd = x(7:12).'; P0 = P; P0.g = [0; 0; 0]; Mq = zeros(6); h = zeros(6,1); z = zeros(1,6);
for s = 1:numel(sets)
    h = h + rne_6r(q, qd, z, P, sets{s}).';
    for i = 1:6, e = z; e(i) = 1; Mq(:,i) = Mq(:,i) + rne_6r(q, z, e, P0, sets{s}).'; end
end
dx = [qd(:); -(Mq\h)];
end
function s = pf(b), if b, s = 'PASS'; else, s = 'FAIL'; end, end
function lg(f, s), fprintf(f, '%s\n', s); fprintf('%s\n', s); end
