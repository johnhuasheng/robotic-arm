function tau = demo_ctrl(u)
% Pick-and-place demo controller (Interpreted MATLAB Function in arm6_demo). u = [t; q(6); qd(6)].
% Computed torque on the demo task reference: tau = M(q)(qdd_r + kp e + kd edot) + h(q, qd), with the arm and gripper
% model and a payload term while an object is held (the controller knows when it grips; see demo_task).
% The motor torque limit is applied after this block (Saturation 'Motor torque limit').
global DEMO
t = u(1); q = u(2:7).'; qd = u(8:13).';
[qr, qdr, qddr] = ref_6r(DEMO.TR, t);
a = qddr + DEMO.kp*(qr - q) + DEMO.kd*(qdr - qd);
L = DEMO.load; L.m(6) = DEMO.mObj*any(t >= DEMO.tAttach & t < DEMO.tDetach);
tau = rne_6r(q, qd, a, DEMO.P, DEMO.arm) + rne_6r(q, qd, a, DEMO.P, DEMO.gripBody) + rne_6r(q, qd, a, DEMO.P, L);
tau = tau(:);
end
