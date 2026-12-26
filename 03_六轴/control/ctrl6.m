function tau = ctrl6(u)
% Controller for the Interpreted MATLAB Function block. u = [t; q(6); qd(6)]; returns joint torques.
% CTRL.mode 1: PD (fixed gains)      tau = Kp e + Kd edot
%           2: PD + gravity          tau = Kp e + Kd edot + G(q; nominal model)
%           3: computed torque       tau = M(q)(qdd_r + kp e + kd edot) + h(q, qd)   (nominal model)
% The nominal model (CTRL.B = {arm, gripper, nominal payload}) never changes with the actual payload.
global CTRL
t = u(1); q = u(2:7).'; qd = u(8:13).';
[qr, qdr, qddr] = ref_6r(CTRL.TR, t);
e = qr - q; ed = qdr - qd; z = zeros(1,6); P = CTRL.P; B = CTRL.B;
switch CTRL.mode
    case 1
        tau = CTRL.Kp.*e + CTRL.Kd.*ed;
    case 2
        g = z; for s = 1:3, g = g + rne_6r(q, z, z, P, B{s}); end
        tau = CTRL.Kp.*e + CTRL.Kd.*ed + g;
    otherwise
        a = qddr + CTRL.kp*e + CTRL.kd*ed; tau = z;
        for s = 1:3, tau = tau + rne_6r(q, qd, a, P, B{s}); end
end
tau = tau(:);
end
