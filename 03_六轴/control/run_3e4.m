function run_3e4()
% 3e-4: controllers that remove the payload-mismatch error of 3e, in Simscape (arm6_ctrl4.slx, plant = arm6):
%   PID+G     PD+G of 3e plus an integral term
%   Adaptive  Slotine-Li with the payload mass identified online (arm and gripper known)
% Same reference (task_traj_6r), same fixed PD gains from diag M(q_start) (wn = 12 rad/s, zeta = 1), nominal payload
% 0.25 kg, actual payload 0 / 0.25 / 0.5 kg, no saturation. New gains are fixed a priori by the rules below and
% are not tuned on the results:
%   Ki = diag M * 4 wn^3 / 27       -> per-joint linear poles -wn/3 (double) and -4 wn/3 (critically damped)
%   Lam = Kp ./ Kd = wn / 2          -> Kd (edot + Lam e) is exactly the PD law of 3e
%   gamma: adaptation rate wa = wn / 4 at q_start, gamma = wa / (y' Kd^-1 y), y = gravity torque per kg payload
% PD+G and CT are re-run in the new model as a plumbing check against summary_3e.csv.
global CTRL
root = fileparts(mfilename('fullpath')); cd(root); kin = fullfile(fileparts(root), 'kinematics'); addpath(kin);
P = params_6r(); M = cad_mass_model_6r(fullfile(fileparts(root), 'cad', 'massprops_parts.csv'));
f = fopen('results_3e4.txt', 'w', 'n', 'UTF-8'); cl = onCleanup(@() fclose(f)); say = @(varargin) lg(f, sprintf(varargin{:}));
say('3e-4 run %s  MATLAB %s', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), version);
TR = task_traj_6r(P);
say('reference: task_traj_6r, segments T = [%s] s, total %.2f s (checked in run_3e)', sprintf(' %.2f', TR.T), TR.tend);
%% gains and nominal model (identical construction to run_3e)
mNom = 0.25; Ln = M.load; Ln.m(6) = mNom; B = {M.arm, M.grip, Ln}; Lu = M.load; Lu.m(6) = 1;
P0 = P; P0.g = [0; 0; 0]; Mq = zeros(6); z = zeros(1,6);
for i = 1:6, e = z; e(i) = 1; for s = 1:3, Mq(:,i) = Mq(:,i) + rne_6r(TR.Q(1,:), z, e, P0, B{s}).'; end, end
wn = 12; Kp = diag(Mq).'*wn^2; Kd = diag(Mq).'*2*wn; Ki = diag(Mq).'*4*wn^3/27; Lam = Kp./Kd;
yg = rne_6r(TR.Q(1,:), z, z, P, Lu); wa = wn/4; gamma = wa/sum(yg.^2./Kd);
say('Kp = [%s] N*m/rad, Kd = [%s] N*m*s/rad (as run_3e)', sprintf(' %.4g', Kp), sprintf(' %.4g', Kd));
say('PID+G: Ki = [%s] N*m/(rad*s) (poles -wn/3 double, -4wn/3)', sprintf(' %.4g', Ki));
say('Adaptive: Lam = [%s] 1/s, gravity regressor at q_start y = [%s] N*m/kg, wa = %.1f rad/s, gamma = %.4g', ...
    sprintf(' %.3g', Lam), sprintf(' %.4f', yg), wa, gamma);
CTRL = struct('mode', 2, 'Kp', Kp, 'Kd', Kd, 'Ki', Ki, 'Lam', Lam, 'gamma', gamma, 'kp', wn^2, 'kd', 2*wn, ...
    'P', P, 'P0', P0, 'B', {B}, 'Bunit', Lu, 'TR', TR);
%% self-checks of the adaptive model terms (no simulation)
rng(7); okC = true;
for k = 1:5
    q = P.qmin + rand(1,6).*(P.qmax - P.qmin); qd = randn(1,6); a = randn(1,6); x = randn(1,6);
    bt = @(qq, vv, aa) sum3(@(Bs) body_terms_6r(qq, qd, vv, aa, P, P0, Bs), B);
    r1 = bt(q, qd, a); r2 = sum3(@(Bs) rne_6r(q, qd, a, P, Bs), B);                 % v = qd must give plain RNE
    lin = norm(rne_6r(q, qd, a, P, Ln) - mNom*rne_6r(q, qd, a, P, Lu));              % payload linear in mass
    Cm = zeros(6); for j = 1:6, ej = z; ej(j) = 1; Cm(:,j) = (bt(q, ej, z) - bt(q, z, z)).'; end   % C(q, qd) e_j
    Mf = @(qq) mass6(qq, P0, B); dl = 1e-6; Md = (Mf(q + dl*qd) - Mf(q - dl*qd))/(2*dl);
    sk = abs(x*(Md - 2*Cm)*x.')/max(norm(Md), eps);
    say('[check %d] |terms(v=qd) - RNE| = %.2e N*m; payload linearity %.2e N*m; |x''(Mdot-2C)x|/|Mdot| = %.2e', k, norm(r1 - r2), lin, sk);
    okC = okC && norm(r1 - r2) < 1e-10 && lin < 1e-12 && sk < 1e-6;
end
say('[check] Christoffel C, RNE consistency, payload linearity: %s', pf(okC));
if ~okC, error('adaptive model term check failed'); end
%% simulations
mdl = 'arm6_ctrl4'; names = {'', 'PD+G', 'CT', 'PID+G', 'Adaptive'}; loads = [0 0.25 0.5]; Tend = TR.tend + 0.5;
S0 = readtable('summary_3e.csv', 'TextType', 'string');
R = struct([]); fig = figure('Visible', 'off', 'Color', 'w', 'Position', [0 0 1000 1000]); tl = tiledlayout(fig, 4, 1);
for c = [2 3 4 5]
    ax = nexttile(tl); hold(ax, 'on');
    for L = loads
        CTRL.mode = c; load_system(fullfile(root, [mdl '.slx'])); ws = get_param(mdl, 'ModelWorkspace');
        assignin(ws, 'q0', TR.Q(1,:)); assignin(ws, 'm_p', L); assignin(ws, 'z0', [zeros(6,1); mNom]); set_param(mdl, 'StopTime', num2str(Tend));
        t0 = tic; o = sim(mdl); el = toc(t0); s = o.get('arm_state'); u = o.get('tau_cmd'); zz = o.get('ctrl_state'); close_system(mdl, 0);
        t = s.Time; X = s.Data; U = squeeze(u.Data); if size(U,1) ~= numel(u.Time), U = U.'; end
        Z = squeeze(zz.Data); if size(Z,1) ~= numel(zz.Time), Z = Z.'; end
        assert(abs(t(end) - Tend) < 1e-9, 'incomplete simulation'); assert(size(U,2) == 6 && size(Z,2) == 7, 'logged signal shape');
        er = zeros(numel(t),1); for k = 1:numel(t), Kr = fk_6r(ref_6r(TR, t(k)), P); er(k) = norm(X(k,13:15).' - Kr.TCP); end
        mo = t <= TR.tend; rms = sqrt(trapz(t(mo), er(mo).^2)/TR.tend); pkU = max(abs(U));
        R(end+1).c = names{c}; R(end).L = L; R(end).rms = rms; R(end).max = max(er(mo)); R(end).fin = er(end); %#ok<AGROW>
        R(end).pk = pkU; R(end).mhat = Z(end,7); R(end).sec = el;
        extra = '';
        if c == 5, extra = sprintf('; m_hat final %.6f kg (true %.2f), m_hat range %.4f..%.4f kg', Z(end,7), L, min(Z(:,7)), max(Z(:,7))); end
        if c == 4, extra = sprintf('; final integral term Ki*z = [%s] N*m', sprintf(' %.4f', Ki.*Z(end,1:6))); end
        if c <= 3
            r0 = S0(S0.controller == names{c} & abs(S0.m_p - L) < 1e-9, :);
            extra = sprintf('; vs summary_3e: d(rms) %.2e mm, d(final) %.2e mm', 1000*rms - r0.rms_mm, 1000*er(end) - r0.final_mm);
        end
        say('%-8s m_p=%.2f: TCP error RMS %.4f mm, max %.4f mm (motion), final %.6f mm at t=%.2f s; peak |tau| = [%s] N*m%s; %.0f s wall', ...
            names{c}, L, 1000*rms, 1000*max(er(mo)), 1000*er(end), t(end), sprintf(' %.3f', pkU), extra, el);
        plot(ax, t, 1000*er, 'DisplayName', sprintf('m_p = %.2f kg', L));
        if c == 5, R(end).tz = zz.Time; R(end).mh = Z(:,7); end
    end
    title(ax, sprintf('%s: TCP position error', names{c})); ylabel(ax, 'mm'); grid(ax, 'on'); legend(ax, 'Location', 'eastoutside'); set(ax, 'YScale', 'log');
end
xlabel(ax, 't / s'); exportgraphics(fig, 'tcp_error_3e4.png', 'Resolution', 150); close(fig);
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [0 0 1000 350]); ax = axes(fig); hold(ax, 'on');
for r = R(strcmp({R.c}, 'Adaptive')), plot(ax, r.tz, r.mh, 'DisplayName', sprintf('true m_p = %.2f kg', r.L)); yline(ax, r.L, ':', 'HandleVisibility', 'off'); end
title(ax, 'Adaptive: payload mass estimate'); xlabel(ax, 't / s'); ylabel(ax, 'kg'); grid(ax, 'on'); legend(ax, 'Location', 'eastoutside');
exportgraphics(fig, 'mhat_3e4.png', 'Resolution', 150); close(fig);
%% motor check of the new controllers against the 3b requirement
Q3 = readtable(fullfile(kin, 'results', '3b_drive_requirements.csv'), 'TextType', 'string');
pkAll = max(vertcat(R(ismember({R.c}, {'PID+G', 'Adaptive'})).pk), [], 1); okM = true;
say('[motor] max peak of PID+G and Adaptive (6 runs) vs 3b required (SF2) torque (direct drives, motor side = joint torque):');
for i = 1:6
    say('    %-6s peak %.4f N*m, required %.4f N*m, ratio %.3f', Q3.drive(i), pkAll(i), Q3.required_SF2_Nm(i), pkAll(i)/max(Q3.required_SF2_Nm(i), eps));
    if i <= 5 && pkAll(i) > Q3.required_SF2_Nm(i), okM = false; end
end
say('[motor] M1..M5 within the SF2 requirement: %s', pf(okM));
fs = fopen('summary_3e4.csv', 'w', 'n', 'UTF-8'); fprintf(fs, 'controller,m_p,rms_mm,max_mm,final_mm,mhat_final,pk1,pk2,pk3,pk4,pk5,pk6\n');
for r = R, fprintf(fs, '%s,%.2f,%.6f,%.6f,%.6f,%.6f,%s\n', r.c, r.L, 1000*r.rms, 1000*r.max, 1000*r.fin, r.mhat, strjoin(compose('%.5f', r.pk), ',')); end
fclose(fs);
say('DONE');
end
function y = sum3(fn, B), y = fn(B{1}) + fn(B{2}) + fn(B{3}); end
function Mm = mass6(q, P0, B)
Mm = zeros(6); z = zeros(1,6);
for i = 1:6, e = z; e(i) = 1; for s = 1:3, Mm(:,i) = Mm(:,i) + rne_6r(q, z, e, P0, B{s}).'; end, end
end
function s = pf(b), if b, s = 'PASS'; else, s = 'FAIL'; end, end
function lg(f, s), fprintf(f, '%s\n', s); fprintf('%s\n', s); end
