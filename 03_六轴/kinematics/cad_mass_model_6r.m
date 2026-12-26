function [M, info] = cad_mass_model_6r(csvPath)
% Body inertial sets from SolidWorks part mass properties (03_六轴\cad\massprops_parts.csv).
% Every part was modelled in its body frame, so COM and inertia are already in body coordinates.
% SW products of inertia sign is determined from the sign probe (a bar whose long axis at 165 deg must be the
% minimum-inertia principal axis; SPEC v3.0 removed the crank that served this purpose) instead of being assumed.
% SPEC v3.0 direct drives: M3 rides on the upper arm (b2), M5 on the forearm (b4); no crank, coupler or belt.
T = readtable(csvPath, 'TextType', 'string');
map = {1, ["turret" "m1" "m2"]; 2, ["upper_arm" "m3"]; 3, ["elbow" "m4"]; 4, ["forearm" "m5"]; 5, ["wrist" "m6"]; 6, "flange"};
L = @(r) reshape([T.Lxx(r) T.Lxy(r) T.Lxz(r) T.Lyx(r) T.Lyy(r) T.Lyz(r) T.Lzx(r) T.Lzy(r) T.Lzz(r)], 3, 3).';
% sign test on the probe bar
r = find(T.part == "sign_probe"); A = L(r); u = [cosd(165); sind(165); 0];
best = 0;
for s = [1 -1]
    I = A.*(eye(3) + s*(1 - eye(3)));            % s = -1 negates the off-diagonal terms
    [V, D] = eig(I(1:2,1:2)); [~, k] = min(diag(D));
    if abs(abs(V(:,k).'*u(1:2)) - 1) < 1e-6, best = s; end
end
if best == 0, error('could not determine SW product-of-inertia sign from the sign probe'); end
info.offDiagSign = best;                       % tensor off-diagonal = best * SW value
asym = 0; for k = 1:height(T), A = L(k); asym = max(asym, max(abs(A - A.'), [], 'all')); end
info.maxAsymmetry = asym;                      % reported; tensors are symmetrised below
toTensor = @(A) (A + A.')/2 .*(eye(3) + best*(1 - eye(3)));
M.arm.m = zeros(1,6); M.arm.c = zeros(3,6); M.arm.Ic = zeros(3,3,6);
for i = 1:size(map,1)
    b = map{i,1}; rows = find(ismember(T.part, map{i,2})); m = sum(T.mass_kg(rows));
    c = ([T.cx(rows) T.cy(rows) T.cz(rows)].' * T.mass_kg(rows))/m; I = zeros(3);
    for k = rows.'
        d = [T.cx(k); T.cy(k); T.cz(k)] - c;
        I = I + toTensor(L(k)) + T.mass_kg(k)*(d.'*d*eye(3) - d*d.');
    end
    M.arm.m(b) = m; M.arm.c(:,b) = c; M.arm.Ic(:,:,b) = I;
end
g = find(T.part == "gripper");
M.grip.m = zeros(1,6); M.grip.c = zeros(3,6); M.grip.Ic = zeros(3,3,6);
M.grip.m(6) = T.mass_kg(g); M.grip.c(:,6) = [T.cx(g); T.cy(g); T.cz(g)]; M.grip.Ic(:,:,6) = toTensor(L(g));
M.load.m = zeros(1,6); M.load.c = zeros(3,6); M.load.Ic = zeros(3,3,6);
M.load.m(6) = 0.5; M.load.c(:,6) = [0.170; 0; 0];   % SPEC section 6 payload at the TCP
ex = ismember(T.part, ["base" "sign_probe"]);
info.excluded = T(ex, {'part', 'mass_kg'});
info.parts = T(:, {'part', 'material', 'mass_kg'});
end
