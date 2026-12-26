function run_3e()
% 3e: task trajectory checks, PD / PD+G / computed-torque comparison in Simscape (arm6_ctrl.slx)
% under actual payloads 0 / 0.25 / 0.5 kg with a fixed nominal model (payload 0.25 kg), motor check.
% No saturation; gains designed once at the start pose (wn = 12 rad/s, zeta = 1) and never retuned.
global CTRL
root = fileparts(mfilename('fullpath')); cd(root); kin = fullfile(fileparts(root), 'kinematics'); addpath(kin);
P = params_6r(); M = cad_mass_model_6r(fullfile(fileparts(root), 'cad', 'massprops_parts.csv'));
f = fopen('results_3e.txt', 'w', 'n', 'UTF-8'); cl = onCleanup(@() fclose(f)); say = @(varargin) lg(f, sprintf(varargin{:}));
say('3e run %s  MATLAB %s', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), version);
TR = task_traj_6r(P);
for k = 1:size(TR.Q,1), say('waypoint %2d %-12s q = [%s] deg', k, TR.names{k}, sprintf(' %8.3f', rad2deg(TR.Q(k,:)))); end
say('segments T = [%s] s, total %.2f s', sprintf(' %.2f', TR.T), TR.tend);
%% reference checks
tt = (0:0.001:TR.tend).'; n = numel(tt); qr = zeros(n,6); vr = qr; ar = qr; s5 = zeros(n,1); se = s5; rw = s5; tcp = zeros(n,3);
for k = 1:n
    [qr(k,:), vr(k,:), ar(k,:)] = ref_6r(TR, tt(k)); K = fk_6r(qr(k,:), P);
    s5(k) = abs(sin(qr(k,5))); se(k) = abs(sin(qr(k,3) + P.phi)); rw(k) = hypot(K.W(1), K.W(3)); tcp(k,:) = K.TCP.';
end
vratio = max(abs(vr))./TR.vmax; lim = all(qr >= P.qmin & qr <= P.qmax, 'all');
say('[ref] peak speed / limit per joint = [%s]; joint limits %d; min|sin q5| %.3f; min|sin(q3+phi)| %.3f; min W-J1 %.3f m; min TCP height %.3f m', ...
    sprintf(' %.3f', vratio), lim, min(s5), min(se), min(rw), min(tcp(:,2)));
[okSoft, mSoft, yW] = soft_limit_6r(qr, P); [~, iS] = min(mSoft);
say('[ref] SPEC 5b soft limit (W and TCP at Y >= %.0f mm, tolerance 1e-9 m) on all %d samples: min yW %.6f m, min yTCP %.6f m, min margin %.3e m at t = %.3f s: %s', ...
    1000*P.ySoft, n, min(yW), min(tcp(:,2)), mSoft(iS), tt(iS), pf(all(okSoft)));
okS3 = selfcol_limit_6r(qr, P);
say('[ref] SPEC 5b wrist limit S3 (S3a: q3 < %.0f -> q4 not in (%.0f, %.0f); S3b: q3 < %.0f -> |q5| <= %.0f deg) on all %d samples: q3 %.2f..%.2f deg, q4 %.2f..%.2f deg, |q5| max %.2f deg: %s', ...
    rad2deg(P.s3a.q3), rad2deg(P.s3a.q4), rad2deg(P.s3b.q3), rad2deg(P.s3b.q5max), n, rad2deg(min(qr(:,3))), rad2deg(max(qr(:,3))), ...
    rad2deg(min(qr(:,4))), rad2deg(max(qr(:,4))), rad2deg(max(abs(qr(:,5)))), pf(all(okS3)));
okRef = all(vratio <= 1 + 1e-12) && lim && min(s5) > 0.1 && min(se) > 0.1 && min(rw) > 0.05 && all(okSoft) && all(okS3);   % SPEC v3.0: no psi window
dev = 0; for k = [2 4 6 8]                     % vertical approach/retreat segments: deviation from the straight line
    idx = tt >= TR.t0(k) & tt <= TR.t0(k) + TR.T(k); a = tcp(find(idx,1),:); b = tcp(find(idx,1,'last'),:); u = (b - a)/norm(b - a);
    d = tcp(idx,:) - a; dev = max(dev, max(vecnorm(d - (d*u.')*u, 2, 2)));
end
say('[ref] approach/retreat segments are joint-space quintics: max deviation from the straight vertical line %.3f mm', 1000*dev);
say('[ref] checks (speed <= SPEC 5a, limits, singularity margins as in 3a, SPEC 5b soft limit S1/S2 and wrist limit S3): %s', pf(okRef));
if ~okRef, error('reference trajectory check failed'); end
%% gains and nominal model
mNom = 0.25; Ln = M.load; Ln.m(6) = mNom; B = {M.arm, M.grip, Ln};
P0 = P; P0.g = [0; 0; 0]; Mq = zeros(6); z = zeros(1,6);
for i = 1:6, e = z; e(i) = 1; for s = 1:3, Mq(:,i) = Mq(:,i) + rne_6r(TR.Q(1,:), z, e, P0, B{s}).'; end, end
wn = 12; Kp = diag(Mq).'*wn^2; Kd = diag(Mq).'*2*wn;
say('gains from diag M(q_start), nominal payload %.2f kg: Kp = [%s] N*m/rad, Kd = [%s] N*m*s/rad; computed torque kp = %g, kd = %g', mNom, sprintf(' %.4g', Kp), sprintf(' %.4g', Kd), wn^2, 2*wn);
CTRL = struct('mode', 1, 'Kp', Kp, 'Kd', Kd, 'kp', wn^2, 'kd', 2*wn, 'P', P, 'B', {B}, 'TR', TR);
%% simulations
mdl = 'arm6_ctrl'; names = {'PD', 'PD+G', 'CT'}; loads = [0 0.25 0.5]; Tend = TR.tend + 0.5;
R = struct([]); fig = figure('Visible', 'off', 'Color', 'w', 'Position', [0 0 1000 750]); tl = tiledlayout(fig, 3, 1);
for c = 1:3
    ax = nexttile(tl); hold(ax, 'on');
    for L = loads
        CTRL.mode = c; load_system(fullfile(root, [mdl '.slx'])); ws = get_param(mdl, 'ModelWorkspace');
        assignin(ws, 'q0', TR.Q(1,:)); assignin(ws, 'm_p', L); set_param(mdl, 'StopTime', num2str(Tend));
        t0 = tic; o = sim(mdl); el = toc(t0); s = o.get('arm_state'); u = o.get('tau_cmd'); close_system(mdl, 0);
        t = s.Time; X = s.Data; U = squeeze(u.Data); if size(U,1) ~= numel(u.Time), U = U.'; end
        assert(abs(t(end) - Tend) < 1e-9, 'incomplete simulation');
        er = zeros(numel(t),1); for k = 1:numel(t), Kr = fk_6r(ref_6r(TR, t(k)), P); er(k) = norm(X(k,13:15).' - Kr.TCP); end
        mo = t <= TR.tend; rms = sqrt(trapz(t(mo), er(mo).^2)/TR.tend);
        tauM = U; pkU = max(abs(U)); pkM = max(abs(tauM));          % SPEC v3.0: direct drives, motor side = joint torque
        R(end+1).c = names{c}; R(end).L = L; R(end).rms = rms; R(end).max = max(er(mo)); R(end).fin = er(end); %#ok<AGROW>
        R(end).pk = pkU; R(end).pkM = pkM; R(end).sec = el;
        say('%-5s m_p=%.2f: TCP error RMS %.4f mm, max %.4f mm (motion), final %.4f mm at t=%.2f s; peak |tau| = [%s] N*m; motor side M1..M6 = [%s]; %.0f s wall', ...
            names{c}, L, 1000*rms, 1000*max(er(mo)), 1000*er(end), t(end), sprintf(' %.3f', pkU), sprintf(' %.3f', pkM), el);
        plot(ax, t, 1000*er, 'DisplayName', sprintf('m_p = %.2f kg', L));
    end
    title(ax, sprintf('%s: TCP position error', names{c})); ylabel(ax, 'mm'); grid(ax, 'on'); legend(ax, 'Location', 'eastoutside'); set(ax, 'YScale', 'log');
end
xlabel(ax, 't / s'); exportgraphics(fig, 'tcp_error_3e.png', 'Resolution', 150); close(fig);
%% motor check against the 3b requirement (SF 2 on max(trajectory, static))
Q3 = readtable(fullfile(kin, 'results', '3b_drive_requirements.csv'), 'TextType', 'string');
pkAll = max(vertcat(R.pkM), [], 1);
say('[motor] max motor-side peak over all 9 runs vs 3b required (SF2) torque:');
okM = true;
for i = 1:6
    say('    %-6s peak %.4f N*m, required %.4f N*m, ratio %.3f', Q3.drive(i), pkAll(i), Q3.required_SF2_Nm(i), pkAll(i)/max(Q3.required_SF2_Nm(i), eps));
    if i <= 5 && pkAll(i) > Q3.required_SF2_Nm(i), okM = false; end
end
say('[motor] M1..M5 peaks within the SF2 requirement: %s (M6 required value is a placeholder, see 3a report)', pf(okM));
fs = fopen('summary_3e.csv', 'w', 'n', 'UTF-8'); fprintf(fs, 'controller,m_p,rms_mm,max_mm,final_mm,pk1,pk2,pk3,pk4,pk5,pk6,pkM2,pkM3\n');
for r = R, fprintf(fs, '%s,%.2f,%.6f,%.6f,%.6f,%s,%.5f,%.5f\n', r.c, r.L, 1000*r.rms, 1000*r.max, 1000*r.fin, strjoin(compose('%.5f', r.pk), ','), r.pkM(2), r.pkM(3)); end
fclose(fs);
say('DONE');
end
function s = pf(b), if b, s = 'PASS'; else, s = 'FAIL'; end, end
function lg(f, s), fprintf(f, '%s\n', s); fprintf('%s\n', s); end
