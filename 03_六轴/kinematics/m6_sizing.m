function m6_sizing()
% M6 / J6 drive requirement. The SPEC payload is a point mass on the J6 axis (section 6), which gives ~0 J6 torque,
% so this adds a stated sizing payload (assumption, not SPEC): the 0.5 kg payload as a solid cylinder of diameter
% D = 60 mm about the J6 axis, with its COM off the axis by e = 0 / 10 / 20 mm (grasp misalignment); e = 10 mm is
% the design case. Bodies on the J6 output: flange (b6), gripper and payload, inertia from the SolidWorks parts.
% Cases: (a) 3e pick-and-place trajectories (joint-space and Cartesian approach), full-arm RNE torque at J6;
% (b) J6-only 180 deg quintic at the SPEC 5a speed limit (worst arm attitude for gravity);
% (c) static worst case over all orientations, g * |sum m_i r_perp,i|.
% Requirement as in 3a/3b: SF 2 on max(trajectory, static), with the 3a friction floor of 0.05 N*m at the joint.
root = fileparts(mfilename('fullpath')); cd(root); ctrl = fullfile(fileparts(root), 'control'); addpath(ctrl);
P = params_6r(); M = cad_mass_model_6r(fullfile(fileparts(root), 'cad', 'massprops_parts.csv'));
f = fopen(fullfile('results', 'm6_sizing.txt'), 'w', 'n', 'UTF-8'); cl = onCleanup(@() fclose(f)); say = @(varargin) lg(f, sprintf(varargin{:}));
say('M6 sizing %s  MATLAB %s', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), version);
g0 = norm(P.g); vmax6 = deg2rad(90); mp = 0.5; D = 0.060; E = [0 0.010 0.020]; eDesign = 0.010;
Iax = @(m, c, Ic) Ic(1,1) + m*(c(2)^2 + c(3)^2);             % about the body-6 x axis through W (= J6 axis)
parts = {'flange (b6)', M.arm.m(6), M.arm.c(:,6), M.arm.Ic(:,:,6); 'gripper', M.grip.m(6), M.grip.c(:,6), M.grip.Ic(:,:,6)};
I0 = 0; mr = zeros(3,1);
for k = 1:2
    say('%-12s m = %.4f kg, COM = [%s] mm, I about J6 = %.4e kg*m^2', parts{k,1}, parts{k,2}, sprintf(' %.3f', 1000*parts{k,3}), Iax(parts{k,2}, parts{k,3}, parts{k,4}));
    I0 = I0 + Iax(parts{k,2}, parts{k,3}, parts{k,4}); mr = mr + parts{k,2}*parts{k,3};
end
say('flange + gripper: I = %.4e kg*m^2, off-axis first moment |m r_perp| = %.3e kg*m', I0, norm(mr(2:3)));
TJ = task_traj_6r(P); TC = task_traj_6r(P, 'cartesian'); TRs = {TJ, TC}; tn = {'joint-space', 'Cartesian'};
fs = fopen(fullfile('results', 'm6_sizing.csv'), 'w', 'n', 'UTF-8');
fprintf(fs, 'e_mm,I_J6_kgm2,traj_joint_peak_Nm,traj_cart_peak_Nm,j6_only_peak_Nm,static_max_Nm,required_SF2_Nm\n');
REQ = zeros(size(E));
for ie = 1:numel(E)
    e = E(ie);
    L = M.load; L.m(6) = mp; L.c(:,6) = M.load.c(:,6) + [0; e; 0];
    L.Ic(:,:,6) = diag([mp*D^2/8, mp*(3*(D/2)^2 + 0.05^2)/12, mp*(3*(D/2)^2 + 0.05^2)/12]);   % cylinder D x 50 mm, axis = J6
    B = {M.arm, M.grip, L}; Itot = I0 + Iax(mp, L.c(:,6), L.Ic(:,:,6));
    pk = zeros(1,2);
    for s = 1:2
        TR = TRs{s}; z = zeros(1,6);
        for t = 0:0.002:TR.tend
            [q, qd, qdd] = ref_6r(TR, t); tau = z; for b = 1:3, tau = tau + rne_6r(q, qd, qdd, P, B{b}); end
            pk(s) = max(pk(s), abs(tau(6)));
        end
    end
    % J6-only 180 deg quintic at the speed limit, J6 axis horizontal (q1 = 0, q2 + q3 = 0: forearm horizontal, q5 = 0)
    T6 = 1.875*pi/vmax6; T6 = ceil(20*T6)/20; pk6 = 0; qa = [0 deg2rad(74.369) -deg2rad(74.369) 0 0 0];
    for t = 0:0.002:T6
        s = t/T6; b = 10*s^3 - 15*s^4 + 6*s^5; bd = (30*s^2 - 60*s^3 + 30*s^4)/T6; bdd = (60*s - 180*s^2 + 120*s^3)/T6^2;
        q = qa; q(6) = -pi/2 + pi*b; qd = [0 0 0 0 0 pi*bd]; qdd = [0 0 0 0 0 pi*bdd]; tau = zeros(1,6);
        for k = 1:3, tau = tau + rne_6r(q, qd, qdd, P, B{k}); end
        pk6 = max(pk6, abs(tau(6)));
    end
    st = g0*norm(mr(2:3) + mp*L.c(2:3,6));
    req = max(2*max([pk pk6 st]), 0.05); REQ(ie) = req;
    say('e = %2.0f mm: I_J6 = %.4e kg*m^2; |tau6| peak: 3e %s %.4f, 3e %s %.4f, J6-only 180 deg in %.2f s %.4f; static max %.4f; required (SF2, floor 0.05) %.4f N*m', ...
        1000*e, Itot, tn{1}, pk(1), tn{2}, pk(2), T6, pk6, st, req);
    fprintf(fs, '%.0f,%.6e,%.6f,%.6f,%.6f,%.6f,%.6f\n', 1000*e, Itot, pk(1), pk(2), pk6, st, req);
end
fclose(fs);
iD = find(abs(E - eDesign) < 1e-12);
say('design case e = %.0f mm: joint requirement %.4f N*m at %.1f rpm (90 deg/s); joint power at the limit %.3f W', 1000*eDesign, REQ(iD), 15, REQ(iD)*vmax6);
say('envelope from the CAD (Robot6.cs, v7): housing bore D 30 mm at x 22..60 mm from W, taken into the J5 hub as D 23 mm from x = 10 mm; M6 (selected drive) D 22 x 47.6 mm at x 12.4..60 + shaft D 8 to the flange at x = 62 mm');
say('DONE');
end
function lg(f, s), fprintf(f, '%s\n', s); fprintf('%s\n', s); end
