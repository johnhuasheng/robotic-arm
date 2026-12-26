function [ok, margin, yW, yT] = soft_limit_6r(q, P)
% SPEC 5b (v2.2) soft limit: wrist centre W and TCP both at world Y >= P.ySoft (table at Y = 0).
% q: n x 6 joint angles [rad]. margin = min(yW, yT) - P.ySoft [m]; ok uses a 1e-9 m numerical tolerance
% (the same tolerance as the SPEC 8 kinematic checks), so poses exactly on the limit (grasp/place) pass.
n = size(q,1); yW = zeros(n,1); yT = yW;
for k = 1:n, K = fk_6r(q(k,:), P); yW(k) = K.W(2); yT(k) = K.TCP(2); end
margin = min(yW, yT) - P.ySoft;
ok = margin >= -1e-9;
end
