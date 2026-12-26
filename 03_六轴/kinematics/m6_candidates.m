function m6_candidates()
% M6 candidate check against results/m6_sizing.csv (design case e = 10 mm) and the CAD envelope.
% Catalogue values are entered by hand from the pages named below (looked up 2026-10-31); motor length is not given
% on the ECX FLAT 22 L page, so the family range 14 ... 21.2 mm from maxon's overview is used and both ends are checked.
%   GPX 22 2-stage 21:1:  maxongroup.com/.../GPX22-2-Stufig-A/GPX22AAKLSL21D0CPLW  (L1 26.4 mm, 0.7 N*m cont., 81 %, 10000 rpm)
%   GPX 22 3-stage 111:1: maxongroup.com/.../GPX22-3-Stufig-A/GPX22AAKLSL0111CPLW  (L1 32.2 mm, 1.2 N*m cont., 74 %, 12000 rpm)
%   ECX FLAT 22 L 18 V HT Hall: maxongroup.com/.../ECXA22LZF50E6ILACO1Y546A (D 22 mm, 28.8 mN*m nominal, 9060 rpm, 6.82 g*cm^2)
root = fileparts(mfilename('fullpath')); cd(root);
f = fopen(fullfile('results', 'm6_candidates.txt'), 'w', 'n', 'UTF-8'); cl = onCleanup(@() fclose(f)); say = @(varargin) lg(f, sprintf(varargin{:}));
say('M6 candidates %s', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')));
S = readtable(fullfile('results', 'm6_sizing.csv')); r = S(S.e_mm == 10, :);
Treq = r.required_SF2_Nm; Iload = r.I_J6_kgm2; w6 = deg2rad(90); a6 = 5.7735*pi/3.75^2;   % peak accel of the J6-only 180 deg quintic
mot = struct('name', 'ECX FLAT 22 L (18 V, HT, Hall)', 'D', 22, 'Lmin', 14, 'Lmax', 21.2, 'Tn', 0.0288, 'nN', 9060, 'J', 6.82e-7);
gh = struct('name', {'GPX 22 2-stage 21:1', 'GPX 22 3-stage 111:1'}, 'N', {5175/247, 357075/3211}, 'L1', {26.4, 32.2}, ...
    'Tc', {0.7, 1.2}, 'eta', {0.81, 0.74}, 'nin', {10000, 12000});
Lnow = 60 - 25;                  % CAD before the change: J5 hub face x = 25 mm to the housing end x = 60 mm (gearhead
                                 % front face; only the output shaft passes the 2 mm gap to the flange at x = 62)
Ldeep = 60 - (8 + 2);            % bore taken into the hub up to the J5 shaft (r 8 mm) plus a 2 mm wall
say('requirement (e = 10 mm, SF2, floor 0.05): %.4f N*m at the joint, 15 rpm; load inertia about J6 %.3e kg*m^2; J6 accel %.2f rad/s^2', Treq, Iload, a6);
say('envelope: body length before the change %.0f mm (hub face x = 25 to housing end x = 60); with the bore taken into the hub %.0f mm (x = 10..60); d6 = 70 mm', Lnow, Ldeep);
for g = gh
    Jr = mot.J*g.N^2; Tm = Treq/(g.N*0.70) + mot.J*g.N*a6; Tm81 = Treq/(g.N*g.eta) + mot.J*g.N*a6; nm = 15*g.N;
    L = [mot.Lmin mot.Lmax] + g.L1;
    say('%s + %s: D %d mm; length %.1f..%.1f mm; gear %.2f N*m cont. vs %.4f (x%.1f)', g.name, mot.name, max(mot.D, 22), L, g.Tc, Treq, g.Tc/Treq);
    say('    motor torque %.2f mN*m (eta 0.70) / %.2f mN*m (catalogue eta %.2f) incl. rotor accel, vs nominal %.1f mN*m (x%.1f); motor speed %.0f rpm (input max %d)', ...
        1000*Tm, 1000*Tm81, g.eta, 1000*mot.Tn, mot.Tn/Tm, nm, g.nin);
    say('    reflected rotor inertia %.3e kg*m^2 = %.2f x load inertia; fits now (%.0f mm): %s; fits with deep bore (%.0f mm): %s', ...
        Jr, Jr/Iload, Lnow, yn(L(2) <= Lnow, L(1) <= Lnow), Ldeep, yn(L(2) <= Ldeep, L(1) <= Ldeep));
end
say('DONE');
end
function s = yn(allOk, someOk)
if allOk, s = 'yes'; elseif someOk, s = 'only short motor variants'; else, s = 'no'; end
end
function lg(f, s), fprintf(f, '%s\n', s); fprintf('%s\n', s); end
