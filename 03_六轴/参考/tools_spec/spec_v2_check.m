function spec_v2_check
% Sanity check of SPEC_3a v2 geometry before publishing the spec (not the 3a acceptance run).
% Units mm / rad. Writes spec_v2_check_output.txt next to this file.
here = fileparts(mfilename('fullpath'));
out = fopen(fullfile(here,'spec_v2_check_output.txt'),'w','n','UTF-8');
cleanup = onCleanup(@() fclose(out));
say = @(varargin) fprintf(out,[varargin{1} '\n'],varargin{2:end});
P = spec_v2_params();
say('SPEC_3a v2 check  %s  MATLAB %s', char(datetime('now','Format','yyyy-MM-dd HH:mm:ss')), version);
say('d1=%g a1=%g a2=%g a3=%g d4=%g d6=%g tool=%g gamma=%g deg', P.d1,P.a1,P.a2,P.a3,P.d4,P.d6,P.tool,rad2deg(P.gamma));

% 1. zero pose
K = fk(zeros(1,6),P);
names = {'J2','J3','W','F','TCP'};
for i = 1:numel(names), say('zero %-3s = (%8.3f, %8.3f, %8.3f)', names{i}, K.(names{i})); end
say('zero J4 axis point offset above J3 = %.3f (a3)', K.W(2)-K.J3(2));
L = hypot(P.d4,P.a3); phi = atan2(P.a3,P.d4);
say('L3 = sqrt(d4^2+a3^2) = %.4f, phi = atan2(a3,d4) = %.4f deg', L, rad2deg(phi));
say('elbow singularity (J2,J3,W collinear) at q3 = -phi = %.4f deg', -rad2deg(phi));
say('max wrist-centre radius (front, stretched) = a1+a2+L3 = %.3f; max TCP radius ~ %.3f', P.a1+P.a2+L, P.a1+P.a2+L+P.d6+P.tool);

% 2. representative poses
Rg = [0 1 0; -1 0 0; 0 0 1];                 % columns x_tool=-Y, y_tool=+X, z_tool=+Z
Rp = roty(pi/2)*Rg;                          % rotated 90 deg about vertical +Y
poses = {'grasp',[300 80 -150],Rg; 'place',[250 80 200],Rp};
qsel = zeros(2,6);
for k = 1:2
    [Q,ok] = ik(poses{k,2},poses{k,3},P);
    say('--- %s TCP=(%g,%g,%g): %d of 8 analytic solutions real', poses{k,1}, poses{k,2}, nnz(ok));
    best = []; bestCost = inf;
    for s = find(ok)'
        K = fk(Q(s,:),P);
        ep = norm(K.TCP - poses{k,2}); er = norm(K.R - poses{k,3},'fro');
        inlim = all(Q(s,:) >= P.qmin & Q(s,:) <= P.qmax);
        psi = rad2deg(Q(s,3)+P.gamma);
        say('  sol %d q(deg)=[%s] pos err=%.2e rot err=%.2e inLimits=%d psi=%.1f', s, sprintf('%8.2f',rad2deg(Q(s,:))), ep, er, inlim, psi);
        if s <= 4 && Q(s,3) < -phi && inlim                % front branch, elbow up
            c = abs(Q(s,4))+abs(Q(s,6));
            if c < bestCost, bestCost = c; best = s; end
        end
    end
    if isempty(best), say('  NO front/elbow-up solution inside limits'); qsel(k,:) = NaN; else
        qsel(k,:) = Q(best,:); say('  selected sol %d (front, elbow-up, min |q4|+|q6|)', best); end
end

% 3. quintic joint trajectory 1.5 s
if all(isfinite(qsel(:)))
    T = 1.5; t = linspace(0,T,1501)'; s = t/T; b = 10*s.^3 - 15*s.^4 + 6*s.^5;
    q = qsel(1,:) + b.*(qsel(2,:)-qsel(1,:));
    m5 = inf; mW = inf; mE = inf; psiR = [inf -inf]; lim = true;
    for i = 1:numel(t)
        K = fk(q(i,:),P);
        m5 = min(m5, abs(sin(q(i,5))));
        mW = min(mW, hypot(K.W(1),K.W(3)));
        mE = min(mE, abs(sin(q(i,3)+phi)));
        p = rad2deg(q(i,3)+P.gamma); psiR = [min(psiR(1),p) max(psiR(2),p)];
        lim = lim && all(q(i,:) >= P.qmin & q(i,:) <= P.qmax);
    end
    say('--- trajectory grasp->place, quintic %.1f s, %d samples', T, numel(t));
    say('  all samples inside joint limits: %d', lim);
    say('  min |sin q5| = %.4f (wrist singularity at 0)', m5);
    say('  min wrist-centre distance to J1 axis = %.2f mm', mW);
    say('  min |sin(q3+phi)| = %.4f (elbow singularity at 0)', mE);
    say('  parallelogram angle psi = q3+gamma range = [%.1f, %.1f] deg (window [%g, %g])', psiR, rad2deg(P.psiWin));
end
say('DONE');
end

function P = spec_v2_params()
P.d1 = 200; P.a1 = 60; P.a2 = 250; P.a3 = 40; P.d4 = 220; P.d6 = 70; P.tool = 100;
P.qmin = deg2rad([-170 -45 -150 -180 -120 -180]);
P.qmax = deg2rad([ 170 150    0  180  120  180]);
P.gamma = deg2rad(165);            % crank direction = forearm direction rotated by gamma
P.psiWin = deg2rad([15 165]);      % allowed angle between crank and upper arm
end

function K = fk(q,P)
Ry = roty(q(1)); e = @(a) [cos(a); sin(a); 0];
J2 = [P.a1; P.d1; 0];
J3 = J2 + P.a2*e(q(2));
R3 = rotz(q(2)+q(3));                              % forearm frame, x along J4
W  = J3 + R3*[P.d4; P.a3; 0];
R  = R3*rotx(q(4))*rotz(q(5))*rotx(q(6));
F  = W + P.d6*R(:,1); TCP = W + (P.d6+P.tool)*R(:,1);
K.J2 = (Ry*J2)'; K.J3 = (Ry*J3)'; K.W = (Ry*W)'; K.F = (Ry*F)'; K.TCP = (Ry*TCP)'; K.R = Ry*R;
end

function [Q,ok] = ik(p,R,P)
% all 8 analytic solutions: 2 shoulder x 2 elbow x 2 wrist
W = p(:) - (P.d6+P.tool)*R(:,1);
L = hypot(P.d4,P.a3); phi = atan2(P.a3,P.d4);
Q = zeros(8,6); ok = false(8,1); n = 0;
for sh = [1 -1]
    q1 = atan2(-W(3),W(1)) + (sh<0)*pi;
    rho = sh*hypot(W(1),W(3));
    r = rho - P.a1; h = W(2) - P.d1;
    c = (r^2 + h^2 - P.a2^2 - L^2)/(2*P.a2*L);
    for el = [-1 1]
        for wr = [1 -1]
            n = n + 1;
            if abs(c) > 1, continue; end
            th = el*acos(c);
            q2 = atan2(h,r) - atan2(L*sin(th), P.a2 + L*cos(th));
            q3 = th - phi;
            M = (roty(q1)*rotz(q2+q3))' * R;
            q5 = atan2(wr*hypot(M(2,1),M(3,1)), M(1,1));
            q4 = atan2(wr*M(3,1), wr*M(2,1));
            q6 = atan2(wr*M(1,3), -wr*M(1,2));
            Q(n,:) = mod([q1 q2 q3 q4 q5 q6] + pi, 2*pi) - pi; ok(n) = true;
        end
    end
end
end

function R = rotx(a), R = [1 0 0; 0 cos(a) -sin(a); 0 sin(a) cos(a)]; end
function R = roty(a), R = [cos(a) 0 sin(a); 0 1 0; -sin(a) 0 cos(a)]; end
function R = rotz(a), R = [cos(a) -sin(a) 0; sin(a) cos(a) 0; 0 0 1]; end
