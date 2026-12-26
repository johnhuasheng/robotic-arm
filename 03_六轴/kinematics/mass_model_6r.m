function M = mass_model_6r()
% 3a preliminary mass model (ASSUMED values for drive sizing, not CAD data; replaced by SW data in 3b/3d).
% Each body is a list of solid cylinders (a -> b, radius r) or point masses (b empty), in its body frame:
% body frames are world-aligned at q = 0 with origins on the joint axes (see fk_6r):
% b1 (0,0,0), b2 J2, b3 J3, b4 J4 foot, b5 W, b6 W. SPEC v3.0: J3/J5 direct drives, M3 at J3 on b2, M5 at J5 on b4.
% Gripper and payload are kept separate (SPEC section 6) and both ride on body 6.
parts = {
% body name                    mass  a                    b                     r
  1, 'turret housing',          1.00, [0 0.090 0],         [0 0.235 0],          0.070
  1, 'M1 vertical motor',       0.40, [-0.045 0.080 0],    [-0.045 0.190 0],     0.021
  1, 'M2 + reducer',            0.50, [0.060 0.200 0.050], [0.060 0.200 0.110],  0.030
  2, 'M3 + reducer (at J3)',    0.50, [0.250 0 -0.033],    [0.250 0 -0.091],     0.024
  2, 'upper arm',               0.60, [0 0 0],             [0.250 0 0],          0.020
  3, 'elbow housing',           0.30, [0 0.020 -0.040],    [0 0.020 0.040],      0.040
  3, 'M4 + reducer',            0.45, [-0.100 0.040 0],    [-0.030 0.040 0],     0.025
  4, 'forearm tube',            0.35, [0 0 0],             [0.190 0 0],          0.018
  4, 'M5 (at J5)',              0.30, [0.220 0 0.032],     [0.220 0 0.080],      0.020
  5, 'wrist head',              0.20, [0 0 -0.030],        [0 0 0.030],          0.030
  5, 'M6 + reducer',            0.12, [0.010 0 0],         [0.055 0 0],          0.014
  6, 'flange',                  0.05, [0.065 0 0],         [0.070 0 0],          0.030
};
M.parts = parts;
M.arm  = combine(parts, 1:6);
M.grip = combine({6, 'gripper (estimate)', 0.30, [0.110 0 0], [], 0}, 1:6);
M.load = combine({6, 'payload (max)',      0.50, [0.170 0 0], [], 0}, 1:6);
end

function B = combine(parts, bodies)
% mass, COM (body frame) and inertia about COM (body axes) per body
B.m = zeros(1,6); B.c = zeros(3,6); B.Ic = zeros(3,3,6);
for i = bodies
    rows = parts([parts{:,1}] == i, :);
    m = 0; mc = zeros(3,1);
    for k = 1:size(rows,1)
        [mk, ck] = partCom(rows(k,:)); m = m + mk; mc = mc + mk*ck;
    end
    if m == 0, continue; end
    c = mc/m; I = zeros(3);
    for k = 1:size(rows,1)
        [mk, ck, Ik] = partCom(rows(k,:)); d = ck - c;
        I = I + Ik + mk*(d.'*d*eye(3) - d*d.');
    end
    B.m(i) = m; B.c(:,i) = c; B.Ic(:,:,i) = I;
end
end

function [m, c, I] = partCom(row)
m = row{3}; a = row{4}(:);
if isempty(row{5}), c = a; I = zeros(3); return; end
b = row{5}(:); r = row{6}; c = (a + b)/2; L = norm(b - a); u = (b - a)/L;
I = m*(3*r^2 + L^2)/12*(eye(3) - u*u.') + 0.5*m*r^2*(u*u.');
end
