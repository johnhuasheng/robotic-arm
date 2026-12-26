function run_3b_dynamics
% Repeat the 3a dynamics and drive sizing with SolidWorks part mass properties (03_六轴\cad).
% Writes results/3b_dynamics.txt, 3b_drive_requirements.csv. Errors if the RNE/rigidBodyTree check fails.
here = fileparts(mfilename('fullpath')); res = fullfile(here, 'results');
fid = fopen(fullfile(res, '3b_dynamics.txt'), 'w', 'n', 'UTF-8'); cl = onCleanup(@() fclose(fid));
say = @(varargin) logline(fid, sprintf(varargin{:}));
P = params_6r(); rng(20261030, 'twister');
[M, info] = cad_mass_model_6r(fullfile(fileparts(here), 'cad', 'massprops_parts.csv'));
E = mass_model_6r();
say('3b dynamics %s  MATLAB %s', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), version);
say('SW product-of-inertia sign (tensor off-diagonal = s * SW value), from the sign-probe principal axis: s = %d', info.offDiagSign);
say('max asymmetry of SW inertia matrices before symmetrising: %.3e kg*m^2', info.maxAsymmetry);
say('body masses CAD  [kg]: %s (sum %.3f)', mat2str(M.arm.m, 4), sum(M.arm.m));
say('body masses 3a estimate: %s (sum %.3f)', mat2str(E.arm.m, 4), sum(E.arm.m));
say('gripper CAD %.4f kg (3a estimate %.2f); payload %.2f kg', M.grip.m(6), E.grip.m(6), M.load.m(6));
for k = 1:height(info.excluded), say('not in the dynamic chain: %s %.4f kg', info.excluded.part(k), info.excluded.mass_kg(k)); end
for i = 1:6, say('  b%d COM [mm] = %s', i, mat2str(1000*M.arm.c(:,i).', 4)); end

% representative motion (same as run_3a)
Rg = [0 1 0; -1 0 0; 0 0 1]; Rp = [0 0 1; 0 1 0; -1 0 0]*Rg;
qa = pick([0.300 0.080 -0.150], Rg, P); qb = pick([0.250 0.080 0.200], Rp, P);
T = 1.5; t = linspace(0, T, 751).'; s = t/T;
b = 10*s.^3 - 15*s.^4 + 6*s.^5; bd = (30*s.^2 - 60*s.^3 + 30*s.^4)/T; bdd = (60*s - 180*s.^2 + 120*s.^3)/T^2;
q = qa + b.*(qb - qa); qd = bd.*(qb - qa); qdd = bdd.*(qb - qa); nT = numel(t);

treeD = tree_6r(P, M.arm, M.grip, M.load);
ta = zeros(nT,6); tg = ta; tl = ta; dmax = 0;
for k = 1:nT
    ta(k,:) = rne_6r(q(k,:), qd(k,:), qdd(k,:), P, M.arm);
    tg(k,:) = rne_6r(q(k,:), qd(k,:), qdd(k,:), P, M.grip);
    tl(k,:) = rne_6r(q(k,:), qd(k,:), qdd(k,:), P, M.load);
    dmax = max(dmax, max(abs(ta(k,:) + tg(k,:) + tl(k,:) - inverseDynamics(treeD, q(k,:), qd(k,:), qdd(k,:)))));
end
for k = 1:50
    qr = P.qmin + rand(1,6).*(P.qmax - P.qmin); v = randn(1,6); w = randn(1,6);
    tr = rne_6r(qr, v, w, P, M.arm) + rne_6r(qr, v, w, P, M.grip) + rne_6r(qr, v, w, P, M.load);
    dmax = max(dmax, max(abs(tr - inverseDynamics(treeD, qr, v, w))));
end
say('own RNE vs rigidBodyTree inverseDynamics with CAD inertia: max |diff| %.3e N*m (criterion 1e-9)', dmax);
if ~(dmax < 1e-9), error('RNE vs rigidBodyTree mismatch %.3e', dmax); end
tt = ta + tg + tl; tM2 = tt(:,2); pk = @(x) max(abs(x));   % SPEC v3.0: direct drives, tau_M2 = tau2
say('trajectory peaks |tau| (N*m): arm / gripper / payload / total');
for i = 1:6, say('    J%d  %.4f / %.4f / %.4f / %.4f', i, pk(ta(:,i)), pk(tg(:,i)), pk(tl(:,i)), pk(tt(:,i))); end
[g2, g3, g5] = ndgrid(deg2rad(-45:5:150), deg2rad(-150:5:0), deg2rad(-120:15:120));
sm = zeros(1,6); smM2 = 0; z = zeros(1,6);
for q4 = deg2rad([0 90])
    for k = 1:numel(g2)
        qs = [0 g2(k) g3(k) q4 g5(k) 0];
        tg0 = rne_6r(qs, z, z, P, M.arm) + rne_6r(qs, z, z, P, M.grip) + rne_6r(qs, z, z, P, M.load);
        sm = max(sm, abs(tg0)); smM2 = max(smM2, abs(tg0(2)));
    end
end
dyn = [pk(tt(:,1)) pk(tM2) pk(tt(:,3)) pk(tt(:,4)) pk(tt(:,5)) pk(tt(:,6))];
sta = [0 smM2 sm(3) sm(4) sm(5) sm(6)];
req = 2*max(dyn, sta);
old = readtable(fullfile(res, '3a_drive_requirements.csv'), 'TextType', 'string');
vmax = deg2rad([60 60 60 90 90 90]); N = [60 100 100 50 50 30]; eta = 0.70;
req6 = req; req6(6) = max(req6(6), 0.05);
fs = fopen(fullfile(res, '3b_drive_requirements.csv'), 'w', 'n', 'UTF-8');
fprintf(fs, 'drive,traj_peak_Nm,static_max_Nm,required_SF2_Nm,3a_estimate_required_Nm,ratio,motor_torque_Nm,motor_speed_rpm\n');
say('drive requirement with CAD inertia (SF 2) vs 3a estimate; motor side with the 3a ratios, eta 0.70:');
for i = 1:6
    tm = req6(i)/(N(i)*eta); n = vmax(i)*N(i)*60/(2*pi);
    fprintf(fs, '%s,%.5f,%.5f,%.5f,%.5f,%d,%.5f,%.1f\n', old.drive(i), dyn(i), sta(i), req(i), old.required_SF2_Nm(i), N(i), tm, n);
    say('    %-6s traj %.4f static %.4f required %.4f (3a %.4f)  motor %.4f N*m @ %.0f rpm', old.drive(i), dyn(i), sta(i), req(i), old.required_SF2_Nm(i), tm, n);
end
fclose(fs);
say('DONE');
end

function q = pick(p, R, P)
[Q, ok] = ik_6r(p, R, P); best = inf; q = nan(1,6);
for s = 1:2
    if ok(s) && all(Q(s,:) >= P.qmin & Q(s,:) <= P.qmax) && abs(Q(s,4)) + abs(Q(s,6)) < best
        best = abs(Q(s,4)) + abs(Q(s,6)); q = Q(s,:);
    end
end
if any(isnan(q)), error('pose not reachable'); end
end
function logline(fid, s), fprintf(fid, '%s\n', s); fprintf('%s\n', s); end
