function [q, qd, qdd] = ref_6r(TR, t, kseg)
% Reference of task_traj_6r at time t (held at the final waypoint after TR.tend).
% Segments with TR.cart(k) (3e-5): straight TCP line pa -> pb, constant orientation, quintic time scaling;
% q from ik_6r on branch TR.row(k), qd = J \ [pdot; 0], qdd = J \ ([pddot; 0] - Jdot*qd) with the geometric TCP
% Jacobian (Jdot*qd by a central difference of J along qd). kseg (optional) forces the segment index.
if nargin < 3
    k = find(t >= TR.t0, 1, 'last'); if isempty(k), k = 1; end
else
    k = kseg;
end
T = TR.T(k); s = min(max((t - TR.t0(k))/T, 0), 1);
b = 10*s^3 - 15*s^4 + 6*s^5; bd = (30*s^2 - 60*s^3 + 30*s^4)/T; bdd = (60*s - 180*s^2 + 120*s^3)/T^2;
if nargin < 3 && t > TR.tend, bd = 0; bdd = 0; end
if ~isfield(TR, 'cart') || ~TR.cart(k)
    dq = TR.Q(k+1,:) - TR.Q(k,:); q = TR.Q(k,:) + b*dq; qd = bd*dq; qdd = bdd*dq;
    return
end
P = TR.P; dp = TR.pb(k,:) - TR.pa(k,:);
S = ik_6r(TR.pa(k,:) + b*dp, TR.Rc{k}, P); q = S(TR.row(k),:);
q = TR.Q(k,:) + mod(q - TR.Q(k,:) + pi, 2*pi) - pi;                % continuous with the waypoint angles
J = jac(q, P); qd = (J \ [bd*dp.'; 0; 0; 0]).';
h = 1e-6; Jd = (jac(q + h*qd, P) - jac(q - h*qd, P))/(2*h);
qdd = (J \ ([bdd*dp.'; 0; 0; 0] - Jd*qd.')).';
end

function J = jac(q, P)
% Geometric Jacobian of the TCP: rows [v; w], columns z_i x (TCP - p_i) and z_i.
K = fk_6r(q, P); J = zeros(6);
for i = 1:6, J(:,i) = [cross(K.z(:,i), K.TCP - K.p(:,i)); K.z(:,i)]; end
end
