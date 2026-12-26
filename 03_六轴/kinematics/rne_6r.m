function tau = rne_6r(q, qd, qdd, P, B)
% Own recursive Newton-Euler inverse dynamics in world coordinates (independent of rigidBodyTree).
% B: mass_model_6r body set (m, c [body frame], Ic [about COM, body axes]). Gravity enters as base
% acceleration -g. Returns joint torques [N*m] in SPEC q coordinates.
K = fk_6r(q, P);
w = zeros(3,1); al = zeros(3,1); a = -P.g; pprev = zeros(3,1);
W = zeros(3,6); AL = zeros(3,6); AC = zeros(3,6); C = zeros(3,6); I = zeros(3,3,6);
for i = 1:6
    z = K.z(:,i); p = K.p(:,i); d = p - pprev;
    a  = a + cross(al, d) + cross(w, cross(w, d));      % joint-i origin, rigid on body i-1
    al = al + z*qdd(i) + cross(w, z*qd(i));
    w  = w + z*qd(i);
    R  = K.R(:,:,i);
    C(:,i) = p + R*B.c(:,i);
    r = C(:,i) - p;
    AC(:,i) = a + cross(al, r) + cross(w, cross(w, r));
    I(:,:,i) = R*B.Ic(:,:,i)*R.';
    W(:,i) = w; AL(:,i) = al; pprev = p;
end
tau = zeros(1,6); f = zeros(3,1); n = zeros(3,1); pnext = K.p(:,6);
for i = 6:-1:1
    p = K.p(:,i);
    F = B.m(i)*AC(:,i);
    N = I(:,:,i)*AL(:,i) + cross(W(:,i), I(:,:,i)*W(:,i));
    n = N + cross(C(:,i) - p, F) + n + cross(pnext - p, f);
    f = F + f;
    tau(i) = K.z(:,i).'*n;
    pnext = p;
end
end
