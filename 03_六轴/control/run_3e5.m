function run_3e5()
% 3e-5: pick-and-place task with Cartesian straight-line approach/retreat (task_traj_6r(P, 'cartesian')).
% Reference checks as in run_3e (SPEC 5a speed, joint limits, singularity margins, SPEC 5b S1/S2 and S3) plus
% line straightness, constant orientation, waypoint continuity and derivative consistency of the IK reference.
% Then PD, PD+G, CT, PID+G, Adaptive x payload 0 / 0.25 / 0.5 kg in arm6_ctrl4.slx with the gains of run_3e/run_3e4
% (start pose unchanged, so the gains are identical), and the motor check.
global CTRL
root = fileparts(mfilename('fullpath')); cd(root); kin = fullfile(fileparts(root), 'kinematics'); addpath(kin);
P = params_6r(); M = cad_mass_model_6r(fullfile(fileparts(root), 'cad', 'massprops_parts.csv'));
f = fopen('results_3e5.txt', 'w', 'n', 'UTF-8'); cl = onCleanup(@() fclose(f)); say = @(varargin) lg(f, sprintf(varargin{:}));
say('3e-5 run %s  MATLAB %s', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), version);
TJ = task_traj_6r(P); TR = task_traj_6r(P, 'cartesian');
assert(isequal(TJ.Q, TR.Q), 'waypoints differ from the joint-space task');
say('waypoints identical to run_3e; Cartesian segments [%s]; sampled peak speed ratio at T = 1 s: [%s]', ...
    sprintf(' %d', find(TR.cart)), sprintf(' %.3f', TR.pkT1(TR.cart)));
say('segments T = [%s] s, total %.2f s (joint-space task: [%s] s, %.2f s)', sprintf(' %.2f', TR.T), TR.tend, sprintf(' %.2f', TJ.T), TJ.tend);
%% reference checks
tt = (0:0.001:TR.tend).'; n = numel(tt); qr = zeros(n,6); vr = qr; ar = qr; s5 = zeros(n,1); se = s5; rw = s5; tcp = zeros(n,3); Rt = zeros(3,3,n);
for k = 1:n
    [qr(k,:), vr(k,:), ar(k,:)] = ref_6r(TR, tt(k)); K = fk_6r(qr(k,:), P);
    s5(k) = abs(sin(qr(k,5))); se(k) = abs(sin(qr(k,3) + P.phi)); rw(k) = hypot(K.W(1), K.W(3)); tcp(k,:) = K.TCP.'; Rt(:,:,k) = K.Rtool;
end
vratio = max(abs(vr))./TR.vmax; lim = all(qr >= P.qmin & qr <= P.qmax, 'all');
say('[ref] peak speed / limit per joint = [%s]; joint limits %d; min|sin q5| %.3f; min|sin(q3+phi)| %.3f; min W-J1 %.3f m; min TCP height %.3f m', ...
    sprintf(' %.3f', vratio), lim, min(s5), min(se), min(rw), min(tcp(:,2)));
[okSoft, mSoft, yW] = soft_limit_6r(qr, P); [~, iS] = min(mSoft);
say('[ref] SPEC 5b soft limit (W and TCP at Y >= %.0f mm, tolerance 1e-9 m) on all %d samples: min yW %.6f m, min yTCP %.6f m, min margin %.3e m at t = %.3f s: %s', ...
    1000*P.ySoft, n, min(yW), min(tcp(:,2)), mSoft(iS), tt(iS), pf(all(okSoft)));
okS3 = selfcol_limit_6r(qr, P);
say('[ref] SPEC 5b wrist limit S3 on all %d samples: q3 %.2f..%.2f deg, q4 %.2f..%.2f deg, |q5| max %.2f deg: %s', ...
    n, rad2deg(min(qr(:,3))), rad2deg(max(qr(:,3))), rad2deg(min(qr(:,4))), rad2deg(max(qr(:,4))), rad2deg(max(abs(qr(:,5)))), pf(all(okS3)));
dev = 0; ang = 0; for k = find(TR.cart).'
    idx = tt >= TR.t0(k) & tt <= TR.t0(k) + TR.T(k); a = TR.pa(k,:); u = (TR.pb(k,:) - a)/norm(TR.pb(k,:) - a);
    d = tcp(idx,:) - a; dev = max(dev, max(vecnorm(d - (d*u.')*u, 2, 2)));
    for j = find(idx).', ang = max(ang, norm(rotvec(TR.Rc{k}.'*Rt(:,:,j)))); end
end
say('[ref] Cartesian approach/retreat: max deviation from the straight line %.3e mm (joint-space task: 5.019 mm); max tool orientation deviation %.3e rad', 1000*dev, ang);
cont = 0; for k = 1:numel(TR.T)
    cont = max([cont, max(abs(ref_6r(TR, TR.t0(k), k) - TR.Q(k,:))), max(abs(ref_6r(TR, TR.t0(k) + TR.T(k), k) - TR.Q(k+1,:)))]);
end
h = 1e-5; dv = 0; da = 0; for k = find(TR.cart).'
    for tq = TR.t0(k) + TR.T(k)*linspace(0.02, 0.98, 49)
        [~, va, aa] = ref_6r(TR, tq); [qp, vp] = ref_6r(TR, tq + h); [qm, vm] = ref_6r(TR, tq - h);
        dv = max(dv, max(abs((qp - qm)/(2*h) - va))); da = max(da, max(abs((vp - vm)/(2*h) - aa)));
    end
end
say('[ref] waypoint continuity max |dq| %.2e rad; derivative consistency (central difference h = 1e-5 s): |dq/dt - qd| %.2e rad/s, |dqd/dt - qdd| %.2e rad/s^2', cont, dv, da);
okRef = all(vratio <= 1 + 1e-12) && lim && min(s5) > 0.1 && min(se) > 0.1 && min(rw) > 0.05 && all(okSoft) && all(okS3) ...
    && dev < 1e-9 && ang < 1e-9 && cont < 1e-9 && dv < 1e-6 && da < 1e-4;
say('[ref] checks (speed <= SPEC 5a, limits, singularity margins, SPEC 5b S1/S2 and S3, straight line and orientation < 1e-9, continuity < 1e-9 rad, derivatives): %s', pf(okRef));
if ~okRef, error('reference trajectory check failed'); end
%% gains and nominal model (as run_3e / run_3e4)
mNom = 0.25; Ln = M.load; Ln.m(6) = mNom; B = {M.arm, M.grip, Ln}; Lu = M.load; Lu.m(6) = 1;
P0 = P; P0.g = [0; 0; 0]; Mq = zeros(6); z = zeros(1,6);
for i = 1:6, e = z; e(i) = 1; for s = 1:3, Mq(:,i) = Mq(:,i) + rne_6r(TR.Q(1,:), z, e, P0, B{s}).'; end, end
wn = 12; Kp = diag(Mq).'*wn^2; Kd = diag(Mq).'*2*wn; Ki = diag(Mq).'*4*wn^3/27; Lam = Kp./Kd;
yg = rne_6r(TR.Q(1,:), z, z, P, Lu); gamma = (wn/4)/sum(yg.^2./Kd);
say('Kp = [%s], Kd = [%s], Ki = [%s], Lam = %g, gamma = %.4g (identical to run_3e / run_3e4)', sprintf(' %.4g', Kp), sprintf(' %.4g', Kd), sprintf(' %.4g', Ki), Lam(1), gamma);
CTRL = struct('mode', 1, 'Kp', Kp, 'Kd', Kd, 'Ki', Ki, 'Lam', Lam, 'gamma', gamma, 'kp', wn^2, 'kd', 2*wn, ...
    'P', P, 'P0', P0, 'B', {B}, 'Bunit', Lu, 'TR', TR);
%% simulations
mdl = 'arm6_ctrl4'; names = {'PD', 'PD+G', 'CT', 'PID+G', 'Adaptive'}; loads = [0 0.25 0.5]; Tend = TR.tend + 0.5;
R = struct([]); fig = figure('Visible', 'off', 'Color', 'w', 'Position', [0 0 1000 1200]); tl = tiledlayout(fig, 5, 1);
for c = 1:5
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
        ap = false(size(t)); for k = find(TR.cart).', ap = ap | (t >= TR.t0(k) & t <= TR.t0(k) + TR.T(k)); end
        R(end+1).c = names{c}; R(end).L = L; R(end).rms = rms; R(end).max = max(er(mo)); R(end).fin = er(end); %#ok<AGROW>
        R(end).apmax = max(er(ap)); R(end).pk = pkU; R(end).mhat = Z(end,7);
        say('%-8s m_p=%.2f: TCP error RMS %.4f mm, max %.4f mm (motion), max %.4f mm on approach/retreat, final %.6f mm at t=%.2f s; peak |tau| = [%s] N*m; m_hat final %.6f kg; %.0f s wall', ...
            names{c}, L, 1000*rms, 1000*max(er(mo)), 1000*R(end).apmax, 1000*er(end), t(end), sprintf(' %.3f', pkU), Z(end,7), el);
        plot(ax, t, 1000*er, 'DisplayName', sprintf('m_p = %.2f kg', L));
    end
    title(ax, sprintf('%s: TCP position error (Cartesian approach)', names{c})); ylabel(ax, 'mm'); grid(ax, 'on'); legend(ax, 'Location', 'eastoutside'); set(ax, 'YScale', 'log');
end
xlabel(ax, 't / s'); exportgraphics(fig, 'tcp_error_3e5.png', 'Resolution', 150); close(fig);
%% motor check
Q3 = readtable(fullfile(kin, 'results', '3b_drive_requirements.csv'), 'TextType', 'string', 'VariableNamingRule', 'modify');
pkAll = max(vertcat(R.pk), [], 1); okM = true;
say('[motor] max peak over all 15 runs vs 3b required (SF2) torque (direct drives, motor side = joint torque):');
for i = 1:6
    say('    %-6s peak %.4f N*m, required %.4f N*m, ratio %.3f', Q3.drive(i), pkAll(i), Q3.required_SF2_Nm(i), pkAll(i)/max(Q3.required_SF2_Nm(i), eps));
    if i <= 5 && pkAll(i) > Q3.required_SF2_Nm(i), okM = false; end
end
say('[motor] M1..M5 within the SF2 requirement: %s', pf(okM));
fs = fopen('summary_3e5.csv', 'w', 'n', 'UTF-8'); fprintf(fs, 'controller,m_p,rms_mm,max_mm,approach_max_mm,final_mm,mhat_final,pk1,pk2,pk3,pk4,pk5,pk6\n');
for r = R, fprintf(fs, '%s,%.2f,%.6f,%.6f,%.6f,%.6f,%.6f,%s\n', r.c, r.L, 1000*r.rms, 1000*r.max, 1000*r.apmax, 1000*r.fin, r.mhat, strjoin(compose('%.5f', r.pk), ',')); end
fclose(fs);
say('DONE');
end
function v = rotvec(R), v = asin(min(1, norm([R(3,2) - R(2,3); R(1,3) - R(3,1); R(2,1) - R(1,2)])/2)); end   % small-angle accurate
function s = pf(b), if b, s = 'PASS'; else, s = 'FAIL'; end, end
function lg(f, s), fprintf(f, '%s\n', s); fprintf('%s\n', s); end
