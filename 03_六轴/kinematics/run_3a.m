function run_3a
% SPEC_3a v2 section 8 acceptance checks + preliminary drive sizing. Run: matlab -batch run_3a
% Writes results/ (3a_results.txt, CSVs, figures). Errors at the end if any SPEC check fails.
here = fileparts(mfilename('fullpath')); res = fullfile(here, 'results');
if ~exist(res, 'dir'), mkdir(res); end
fid = fopen(fullfile(res, '3a_results.txt'), 'w', 'n', 'UTF-8'); cl = onCleanup(@() fclose(fid));
say = @(varargin) logline(fid, sprintf(varargin{:}));
P = params_6r(); rng(20261030, 'twister'); fails = {};
say('3a run %s  MATLAB %s', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), version);
say('Robotics_System_Toolbox license test = %d', license('test', 'Robotics_System_Toolbox'));
v = ver('robotics'); say('ver robotics: %s %s', v.Name, v.Version);
tree0 = tree_6r(P); say('rigidBodyTree instantiated: %d bodies', tree0.NumBodies);

%% 1 zero pose
K = fk_6r(zeros(1,6), P);
ref = {'J2', [0.060 0.200 0]; 'J3', [0.310 0.200 0]; 'J4', [0.310 0.240 0]; 'W', [0.530 0.240 0]; 'F', [0.600 0.240 0]; 'TCP', [0.700 0.240 0]};
e1 = 0;
for i = 1:size(ref,1)
    x = K.(ref{i,1}); e = norm(x(:).' - ref{i,2}); e1 = max(e1, e);
    say('  zero %-3s = (%.6f, %.6f, %.6f) m  err %.2e', ref{i,1}, x, e);
end
eR = norm(K.Rtool - eye(3), 'fro');
say('[1] zero pose: max point error %.3e m (limit 1e-9), tool frame error %.3e', e1, eR);
if ~(e1 < 1e-9 && eR < 1e-12), fails{end+1} = '1 zero pose'; end

%% 2 positive directions (right-hand rule about SPEC axes, +1 deg per joint)
o = [0 0 0; 0.06 0.2 0; 0.31 0.2 0; 0.31 0.24 0; 0.53 0.24 0; 0.53 0.24 0].';
w = [0 1 0; 0 0 1; 0 0 1; 1 0 0; 0 0 1; 1 0 0].';
del = deg2rad(1); K0 = fk_6r(zeros(1,6), P); pts0 = testPoints(K0); ok2 = true;
for i = 1:6
    q = zeros(1,6); q(i) = del; pts1 = testPoints(fk_6r(q, P)); msg = '';
    for k = 1:size(pts0, 2)
        d = pts1(:,k) - pts0(:,k); e = cross(w(:,i), pts0(:,k) - o(:,i))*del;
        if (k == 1 && i >= 3) || (k == 2 && i >= 4), e = zeros(3,1); end   % point upstream of joint i
        if norm(e) > 1e-9
            cs = dot(d, e)/(norm(d)*norm(e)); good = cs > 0.9999;
            msg = [msg sprintf(' P%d cos=%.6f', k, cs)]; %#ok<AGROW>
        else
            good = norm(d) < 1e-12; msg = [msg sprintf(' P%d still(|d|=%.1e)', k, norm(d))]; %#ok<AGROW>
        end
        ok2 = ok2 && good;
    end
    say('  J%d:%s', i, msg);
end
say('[2] direction check (points J3, W, TCP, TCP+0.05*y_tool; cos > 0.9999 or no motion): %s', pf(ok2));
if ~ok2, fails{end+1} = '2 directions'; end

%% 3 IK round trip, 1000 random reachable poses, all solutions
N = 1000; ep = 0; er = 0; nsol = 0; nrec = 0;
for k = 1:N
    q = P.qmin + rand(1,6).*(P.qmax - P.qmin);
    K = fk_6r(q, P); [Q, ok] = ik_6r(K.TCP, K.Rtool, P); best = inf;
    for s = find(ok).'
        K2 = fk_6r(Q(s,:), P); nsol = nsol + 1;
        ep = max(ep, norm(K2.TCP - K.TCP)); er = max(er, rotErr(K2.Rtool, K.Rtool));
        best = min(best, max(abs(wrapPi(Q(s,:) - q))));
    end
    nrec = nrec + (best < 1e-6);
end
say('[3] IK round trip: %d poses, %d solutions, max pos err %.3e m (limit 1e-9), max rot err %.3e rad (limit 1e-9); original q among solutions in %d/%d', N, nsol, ep, er, nrec, N);
if ~(ep < 1e-9 && er < 1e-9 && nrec == N), fails{end+1} = '3 IK round trip'; end

%% 4a rigidBodyTree vs own FK
ep = 0; er = 0; ej = 0;
for k = 1:200
    q = P.qmin + rand(1,6).*(P.qmax - P.qmin); K = fk_6r(q, P);
    T = getTransform(tree0, q, 'tcp'); ep = max(ep, norm(T(1:3,4) - K.TCP)); er = max(er, rotErr(T(1:3,1:3), K.Rtool));
    T3 = getTransform(tree0, q, 'b3'); T5 = getTransform(tree0, q, 'b5');
    ej = max([ej, norm(T3(1:3,4) - K.J3), norm(T5(1:3,4) - K.W)]);
end
say('[4a] rigidBodyTree vs fk_6r, 200 random q: TCP pos %.3e m, rot %.3e rad, J3/W %.3e m (limit 1e-9)', ep, er, ej);
if ~(ep < 1e-9 && er < 1e-9 && ej < 1e-9), fails{end+1} = '4a tree vs FK'; end

%% 4b numeric inverseKinematics vs analytic set (criterion defined here, not in SPEC)
ikn = inverseKinematics('RigidBodyTree', tree0);
ikn.SolverParameters.MaxIterations = 3000; ikn.SolverParameters.SolutionTolerance = 1e-12;
ikn.SolverParameters.GradientTolerance = 1e-13; ikn.SolverParameters.StepTolerance = 1e-13;   % 1e-14 rejected (must be > 1e-14)
ikn.SolverParameters.AllowRandomRestart = true;
nconv = 0; nmatch = 0; worstD = 0; worstE = 0;
for k = 1:20
    q = P.qmin + rand(1,6).*(P.qmax - P.qmin); K = fk_6r(q, P);
    T = [K.Rtool K.TCP; 0 0 0 1]; q0 = P.qmin + rand(1,6).*(P.qmax - P.qmin);
    [qn, info] = ikn('tcp', T, ones(1,6), q0); Kn = fk_6r(qn, P);
    pe = norm(Kn.TCP - K.TCP); re = rotErr(Kn.Rtool, K.Rtool);
    [Q, ok] = ik_6r(K.TCP, K.Rtool, P); d = inf;
    for s = find(ok).', d = min(d, max(abs(wrapPi(Q(s,:) - qn)))); end
    conv = pe < 1e-6 && re < 1e-6; nconv = nconv + conv;
    if conv, nmatch = nmatch + (d < 1e-4); worstD = max(worstD, d); worstE = max(worstE, max(pe, re)); end
    say('  pose %2d: %s, pos %.2e m, rot %.2e rad, nearest analytic %.2e rad', k, info.Status, pe, re, d);
end
say('[4b] numeric IK: converged %d/20 (pose < 1e-6), of those matching an analytic solution (< 1e-4 rad) %d; worst match %.2e rad, worst pose err %.2e', nconv, nmatch, worstD, worstE);
if nmatch ~= nconv, fails{end+1} = '4b numeric IK found a solution outside the analytic set'; end

%% representative motion (SPEC section 7)
Rg = [0 1 0; -1 0 0; 0 0 1]; Rp = [cos(pi/2) 0 sin(pi/2); 0 1 0; -sin(pi/2) 0 cos(pi/2)]*Rg;
qa = pickPose([0.300 0.080 -0.150], Rg, P); qb = pickPose([0.250 0.080 0.200], Rp, P);
say('grasp q = [%s] deg', sprintf(' %.4f', rad2deg(qa))); say('place q = [%s] deg', sprintf(' %.4f', rad2deg(qb)));
specA = [26.57 59.81 -118.09 0.00 -31.72 26.57]; specB = [-38.66 62.26 -122.55 0.00 -29.71 -128.66];
dA = max(abs(rad2deg(qa) - specA)); dB = max(abs(rad2deg(qb) - specB));
say('  consistency with SPEC section 7 pre-check (2-decimal values): %.4f / %.4f deg', dA, dB);
if ~(dA < 0.006 && dB < 0.006), fails{end+1} = '7 representative poses differ from SPEC'; end
T = 1.5; t = linspace(0, T, 751).'; s = t/T;
b = 10*s.^3 - 15*s.^4 + 6*s.^5; bd = (30*s.^2 - 60*s.^3 + 30*s.^4)/T; bdd = (60*s - 180*s.^2 + 120*s.^3)/T^2;
dq = qb - qa; q = qa + b.*dq; qd = bd.*dq; qdd = bdd.*dq; nT = numel(t);

%% 5 singularities + 6 parallelogram angle
s5 = zeros(nT,1); se = s5; rw = s5; psi = s5; lim = true; Wp = zeros(nT,2);
for k = 1:nT
    K = fk_6r(q(k,:), P);
    s5(k) = abs(sin(q(k,5))); se(k) = abs(sin(q(k,3) + P.phi)); rw(k) = hypot(K.W(1), K.W(3));
    psi(k) = q(k,3) + P.gamma; lim = lim && all(q(k,:) >= P.qmin & q(k,:) <= P.qmax);
    Wp(k,:) = [rw(k) K.W(2)];
end
say('[5] trajectory: inside limits %d; min|sin q5| %.4f; min|sin(q3+phi)| %.4f; min W-to-J1 distance %.4f m', lim, min(s5), min(se), min(rw));
ok5 = lim && min(s5) > 0.1 && min(se) > 0.1 && min(rw) > 0.05;
say('    (no-singularity margin used here: |sin| > 0.1 and W more than 0.05 m from J1 axis) -> %s', pf(ok5));
if ~ok5, fails{end+1} = '5 trajectory near singularity'; end
say('[6] parallelogram angle check: not applicable since SPEC v3.0 (J3 direct drive, no linkage)');

%% 7 dynamics: own RNE vs rigidBodyTree, torque mapping, sizing
M = mass_model_6r();
say('mass model (assumed): arm bodies %s kg (sum %.2f), gripper %.2f kg, payload %.2f kg', mat2str(M.arm.m, 4), sum(M.arm.m), M.grip.m(6), M.load.m(6));
treeD = tree_6r(P, M.arm, M.grip, M.load);
ta = zeros(nT,6); tg = ta; tl = ta; tt = ta; dmax = 0;
for k = 1:nT
    ta(k,:) = rne_6r(q(k,:), qd(k,:), qdd(k,:), P, M.arm);
    tg(k,:) = rne_6r(q(k,:), qd(k,:), qdd(k,:), P, M.grip);
    tl(k,:) = rne_6r(q(k,:), qd(k,:), qdd(k,:), P, M.load);
    tt(k,:) = ta(k,:) + tg(k,:) + tl(k,:);
    dmax = max(dmax, max(abs(tt(k,:) - inverseDynamics(treeD, q(k,:), qd(k,:), qdd(k,:)))));
end
for k = 1:50
    qr = P.qmin + rand(1,6).*(P.qmax - P.qmin); qdr = randn(1,6); qddr = randn(1,6);
    tr = rne_6r(qr, qdr, qddr, P, M.arm) + rne_6r(qr, qdr, qddr, P, M.grip) + rne_6r(qr, qdr, qddr, P, M.load);
    dmax = max(dmax, max(abs(tr - inverseDynamics(treeD, qr, qdr, qddr))));
end
say('[7a] own RNE vs rigidBodyTree inverseDynamics (trajectory + 50 random states): max |diff| %.3e N*m (criterion 1e-9, defined here)', dmax);
if ~(dmax < 1e-9), fails{end+1} = '7a RNE vs rigidBodyTree'; end
tM2 = tt(:,2); tM3 = tt(:,3);                   % SPEC v3.0 8.7: direct drives, tau_Mi = tau_i
pk = @(x) max(abs(x));
say('[7] trajectory peaks |tau| (N*m): arm / gripper / payload / total');
for i = 1:6, say('    J%d  %.4f / %.4f / %.4f / %.4f', i, pk(ta(:,i)), pk(tg(:,i)), pk(tl(:,i)), pk(tt(:,i))); end
say('    direct drives: tau_M2 = tau2 peak %.4f, tau_M3 = tau3 peak %.4f', pk(tM2), pk(tM3));
% static gravity scan over the joint ranges (q1 irrelevant, q6 irrelevant for point-mass tool)
[g2, g3, g5] = ndgrid(deg2rad(-45:5:150), deg2rad(-150:5:0), deg2rad(-120:15:120));
sm = zeros(1,6); smM2 = 0; argM = zeros(6,6);
for q4 = deg2rad([0 90])
    for k = 1:numel(g2)
        qs = [0 g2(k) g3(k) q4 g5(k) 0]; z = zeros(1,6);
        tg0 = rne_6r(qs, z, z, P, M.arm) + rne_6r(qs, z, z, P, M.grip) + rne_6r(qs, z, z, P, M.load);
        for i = 1:6, if abs(tg0(i)) > sm(i), sm(i) = abs(tg0(i)); argM(i,:) = qs; end, end
        smM2 = max(smM2, abs(tg0(2)));
    end
end
say('[7] static gravity scan (q2 -45:5:150, q3 -150:5:0, q5 -120:15:120, q4 0/90 deg), total load:');
for i = 2:6, say('    J%d max |tau_g| %.4f N*m at q = [%s] deg', i, sm(i), sprintf(' %g', round(rad2deg(argM(i,:))))); end
say('    M2 max |tau2| %.4f N*m (direct drive)', smM2);
spd = max(abs(qd)); spdM3 = spd(3);
say('[7] peak joint speed (rad/s): %s; M3 direct drive speed |q3d| %.4f', mat2str(spd, 4), spdM3);
names = {'J1/M1', 'J2/M2', 'J3/M3', 'J4/M4', 'J5/M5', 'J6/M6'};
dyn = [pk(tt(:,1)) pk(tM2) pk(tM3) pk(tt(:,4)) pk(tt(:,5)) pk(tt(:,6))];
sta = [0 smM2 sm(3) sm(4) sm(5) sm(6)];
vel = [spd(1) spd(2) spdM3 spd(4) spd(5) spd(6)];
fs = fopen(fullfile(res, '3a_drive_requirements.csv'), 'w', 'n', 'UTF-8');
fprintf(fs, 'drive,traj_peak_Nm,static_max_Nm,required_SF2_Nm,peak_speed_rad_s,peak_speed_rpm\n');
say('[7] drive requirement (motor-side output torque before motor reducer; SF = 2 on max(traj, static)):');
for i = 1:6
    rq = 2*max(dyn(i), sta(i));
    fprintf(fs, '%s,%.5f,%.5f,%.5f,%.5f,%.3f\n', names{i}, dyn(i), sta(i), rq, vel(i), vel(i)*60/(2*pi));
    say('    %-6s traj %.4f  static %.4f  required %.4f N*m  speed %.4f rad/s (%.2f rpm)', names{i}, dyn(i), sta(i), rq, vel(i), vel(i)*60/(2*pi));
end
fclose(fs);
writematrix([t q qd ta tg tl tt tM2 tM3], fullfile(res, '3a_trajectory_torques.csv'));
say('trajectory CSV columns: t, q1..6, qd1..6, tau_arm1..6, tau_grip1..6, tau_load1..6, tau_total1..6, tau_M2, tau_M3 (rad, rad/s, N*m)');

%% figures
makeFigures(res, P, t, q, s5, se, rw, psi, Wp, tt, tM2, tM3);
say('figures: 3a_workspace_singularity.png, 3a_trajectory_indicators.png, 3a_torques.png');

if isempty(fails), say('ALL SPEC 3a CHECKS PASS');
else, say('FAILED: %s', strjoin(fails, '; ')); error('3a checks failed: %s', strjoin(fails, '; ')); end
end

function q = pickPose(p, R, P)
[Q, ok] = ik_6r(p, R, P); best = inf; q = nan(1,6);
for s = 1:2                                     % front shoulder, elbow up
    if ok(s) && all(Q(s,:) >= P.qmin & Q(s,:) <= P.qmax) && abs(Q(s,4)) + abs(Q(s,6)) < best
        best = abs(Q(s,4)) + abs(Q(s,6)); q = Q(s,:);
    end
end
if any(isnan(q)), error('representative pose not reachable on the preferred branch'); end
end

function X = testPoints(K), X = [K.J3 K.W K.TCP K.TCP + 0.05*K.Rtool(:,2)]; end
function a = wrapPi(a), a = mod(a + pi, 2*pi) - pi; end
function s = pf(b), if b, s = 'PASS'; else, s = 'FAIL'; end, end
function a = rotErr(Ra, Rb)
E = Ra.'*Rb; v = [E(3,2) - E(2,3); E(1,3) - E(3,1); E(2,1) - E(1,2)]/2;
a = atan2(norm(v), (trace(E) - 1)/2);
end
function logline(fid, s), fprintf(fid, '%s\n', s); fprintf('%s\n', s); end

function makeFigures(res, P, t, q, s5, se, rw, psi, Wp, tt, tM2, tM3)
fn = 'Microsoft YaHei';
f = figure('Visible', 'off', 'Color', 'w', 'Position', [0 0 900 650]);
ax = axes(f); hold(ax, 'on'); set(ax, 'FontName', fn);
[g2, g3] = meshgrid(deg2rad(-45:1.5:150), deg2rad(-150:1.5:0)); X = zeros(numel(g2), 2);
for k = 1:numel(g2), K = fk_6r([0 g2(k) g3(k) 0 0 0], P); X(k,:) = [K.W(1) K.W(2)]; end
plot(ax, X(:,1), X(:,2), '.', 'Color', [0.82 0.86 0.95], 'MarkerSize', 4, 'DisplayName', '腕心可达区（q1=0，关节限位内）');
th = linspace(0, 2*pi, 400);
plot(ax, P.a1 + (P.a2 + P.L3)*cos(th), P.d1 + (P.a2 + P.L3)*sin(th), 'r--', 'DisplayName', '肘部奇异：外边界 a2+L3');
plot(ax, P.a1 + abs(P.a2 - P.L3)*cos(th), P.d1 + abs(P.a2 - P.L3)*sin(th), 'r:', 'DisplayName', '肘部奇异：内边界 |a2-L3|');
plot(ax, [0 0], [-0.4 0.8], 'm-.', 'LineWidth', 1.2, 'DisplayName', '肩部奇异：J1 轴（腕心在轴上）');
plot(ax, Wp(:,1), Wp(:,2), 'k-', 'LineWidth', 2, 'DisplayName', '代表运动腕心（转到臂平面，r = 距 J1 轴）');
plot(ax, Wp(1,1), Wp(1,2), 'go', 'MarkerFaceColor', 'g', 'DisplayName', '抓取');
plot(ax, Wp(end,1), Wp(end,2), 'bs', 'MarkerFaceColor', 'b', 'DisplayName', '放置');
plot(ax, [-0.6 0.7], [0 0], 'k-', 'HandleVisibility', 'off');
axis(ax, 'equal'); grid(ax, 'on'); xlim(ax, [-0.6 0.7]); ylim(ax, [-0.4 0.8]);
xlabel(ax, '臂平面水平坐标 / m'); ylabel(ax, 'Y（竖直）/ m');
title(ax, '腕心工作空间与奇异边界（腕部奇异 q5=0 不在此平面图中，见指标图）', 'FontName', fn, 'Interpreter', 'none');
legend(ax, 'Location', 'southwest', 'FontName', fn, 'Interpreter', 'none');
exportgraphics(f, fullfile(res, '3a_workspace_singularity.png'), 'Resolution', 150); close(f);

f = figure('Visible', 'off', 'Color', 'w', 'Position', [0 0 900 700]);
tl = tiledlayout(f, 3, 1, 'TileSpacing', 'compact');       % SPEC v3.0: no parallelogram angle tile
nexttile(tl); plot(t, s5, 'LineWidth', 1.5); ylabel('|sin q5|'); grid on; yline(0.1, 'r--'); title('腕部奇异指标', 'FontName', fn);
nexttile(tl); plot(t, se, 'LineWidth', 1.5); ylabel('|sin(q3+\phi)|'); grid on; yline(0.1, 'r--'); title('肘部奇异指标', 'FontName', fn);
nexttile(tl); plot(t, rw, 'LineWidth', 1.5); ylabel('W 距 J1 轴 / m', 'FontName', fn); grid on; yline(0.05, 'r--'); title('肩部奇异指标', 'FontName', fn);
xlabel('t / s');
exportgraphics(f, fullfile(res, '3a_trajectory_indicators.png'), 'Resolution', 150); close(f);

f = figure('Visible', 'off', 'Color', 'w', 'Position', [0 0 900 600]);
tl = tiledlayout(f, 2, 1, 'TileSpacing', 'compact');
nexttile(tl); plot(t, tt, 'LineWidth', 1.3); grid on; ylabel('关节力矩 / N·m', 'FontName', fn);
legend(arrayfun(@(i) sprintf('\\tau_%d', i), 1:6, 'UniformOutput', false), 'Location', 'eastoutside');
title('代表运动关节力矩（臂 + 夹爪 0.3 kg + 负载 0.5 kg，3a 估算质量）', 'FontName', fn, 'Interpreter', 'none');
nexttile(tl); plot(t, [tM2 tM3], 'LineWidth', 1.5); grid on; ylabel('电机侧 / N·m', 'FontName', fn); xlabel('t / s');
legend({'\tau_{M2} = \tau_2', '\tau_{M3} = \tau_3'}, 'Location', 'eastoutside');
exportgraphics(f, fullfile(res, '3a_torques.png'), 'Resolution', 150); close(f);
end
