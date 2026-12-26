function y = ctrl6x(u)
% Controller with states for arm6_ctrl4. u = [t; q(6); qd(6); z(7)]; returns [tau(6); zdot(7)].
% CTRL.mode 1: PD                     tau = Kp e + Kd edot                                (same as ctrl6)
%           2: PD + gravity           tau = Kp e + Kd edot + G(q; nominal)                (same as ctrl6)
%           3: computed torque        tau = M(q)(qdd_r + kp e + kd edot) + h(q, qd)       (same as ctrl6)
%           4: PID + gravity          tau = Kp e + Kd edot + Ki z + G(q; nominal),  zdot(1:6) = e
%           5: adaptive (Slotine-Li, payload mass identified)
%              s = edot + Lam e, v = qd_r + Lam e, a = qdd_r + Lam edot
%              tau = M(q) a + C(q, qd) v + G(q) + Kd s   with the arm and gripper known and payload m_hat,
%              zdot(7) = gamma * Y_p' s,   Y_p = payload terms per kg (point mass at the TCP).
% C(q, qd) v uses Christoffel symbols (body_terms_6r), so M_dot - 2C is skew and the Lyapunov argument holds.
% Kd and Lam = Kp ./ Kd reproduce the PD gains.
% The nominal model (arm, gripper, payload 0.25 kg) and all gains never change with the actual payload.
global CTRL
t = u(1); q = u(2:7).'; qd = u(8:13).'; z = u(14:20).';
[qr, qdr, qddr] = ref_6r(CTRL.TR, t);
e = qr - q; ed = qdr - qd; z6 = zeros(1,6); P = CTRL.P; B = CTRL.B; zd = zeros(1,7);
switch CTRL.mode
    case 1
        tau = CTRL.Kp.*e + CTRL.Kd.*ed;
    case 2
        g = z6; for s = 1:3, g = g + rne_6r(q, z6, z6, P, B{s}); end
        tau = CTRL.Kp.*e + CTRL.Kd.*ed + g;
    case 3
        a = qddr + CTRL.kp*e + CTRL.kd*ed; tau = z6;
        for s = 1:3, tau = tau + rne_6r(q, qd, a, P, B{s}); end
    case 4
        g = z6; for s = 1:3, g = g + rne_6r(q, z6, z6, P, B{s}); end
        tau = CTRL.Kp.*e + CTRL.Kd.*ed + CTRL.Ki.*z(1:6) + g;
        zd(1:6) = e;
    case 5
        Lam = CTRL.Lam; sv = ed + Lam.*e; v = qdr + Lam.*e; a = qddr + Lam.*ed;
        tau = CTRL.Kd.*sv;
        for s = 1:2, tau = tau + body_terms_6r(q, qd, v, a, P, CTRL.P0, B{s}); end
        Yp = body_terms_6r(q, qd, v, a, P, CTRL.P0, CTRL.Bunit);
        tau = tau + z(7)*Yp;
        zd(7) = CTRL.gamma*(Yp*sv.');
    otherwise
        error('ctrl6x: unknown mode %d', CTRL.mode);
end
y = [tau(:); zd(:)];
end
