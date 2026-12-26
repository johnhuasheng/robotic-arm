function [Q, ok] = ik_6r(p, R, P)
% Analytic inverse kinematics (Pieper) for SPEC_3a v2. p: TCP position [m], R: tool rotation.
% Rows of Q: shoulder (front/back) x elbow (up/down) x wrist (q5>0 / q5<0); ok marks real solutions.
% Order: rows 1-4 front shoulder; within each, rows (1,2) elbow up (q3 < -phi), (3,4) elbow down.
W = p(:) - (P.d6 + P.tool)*R(:,1);
Q = nan(8,6); ok = false(8,1); n = 0;
for sh = [1 -1]
    q1 = atan2(-W(3), W(1)) + (sh < 0)*pi;
    r = sh*hypot(W(1), W(3)) - P.a1;
    h = W(2) - P.d1;
    c = (r^2 + h^2 - P.a2^2 - P.L3^2)/(2*P.a2*P.L3);
    for el = [-1 1]
        for wr = [1 -1]
            n = n + 1;
            if abs(c) > 1 + 1e-12, continue; end
            th = el*acos(max(-1, min(1, c)));
            q2 = atan2(h, r) - atan2(P.L3*sin(th), P.a2 + P.L3*cos(th));
            q3 = th - P.phi;
            M  = (ry(q1)*rz(q2 + q3)).'*R;            % = rx(q4)*rz(q5)*rx(q6)
            q5 = atan2(wr*hypot(M(2,1), M(3,1)), M(1,1));
            q4 = atan2(wr*M(3,1), wr*M(2,1));
            N  = (rx(q4)*rz(q5)).'*M;                 % = rx(q6), robust near q5 = 0
            q6 = atan2(N(3,2), N(2,2));
            Q(n,:) = mod([q1 q2 q3 q4 q5 q6] + pi, 2*pi) - pi;
            ok(n) = true;
        end
    end
end
end

function R = rx(a), R = [1 0 0; 0 cos(a) -sin(a); 0 sin(a) cos(a)]; end
function R = ry(a), R = [cos(a) 0 sin(a); 0 1 0; -sin(a) 0 cos(a)]; end
function R = rz(a), R = [cos(a) -sin(a) 0; sin(a) cos(a) 0; 0 0 1]; end
