function TR = task_traj_6r(P, mode, W, cartSeg, dwell)
% 3e pick-and-place task (SPEC section 7 poses + approach/retreat), joint-space quintic segments.
% Each segment duration = max over joints of 1.875*|dq|/vmax (quintic peak speed) rounded up to 0.05 s
% (minimum 0.5 s), so the SPEC 5a speed limits hold by construction; dwell 0.3 s at grasp and place.
% mode 'cartesian' (3e-5): the vertical approach/retreat segments 2, 4, 6, 8 become straight TCP lines with
% constant tool orientation and quintic time scaling, solved point by point by ik_6r on the waypoint's branch
% (see ref_6r). Their duration is the smallest multiple of 0.05 s (minimum 0.5 s) for which the sampled joint
% speeds stay within vmax. Without mode the result is exactly the joint-space trajectory of 3e.
% Optional (pick-and-place demo): W = {name, TCP position (m), tool rotation} waypoint list, cartSeg = indices of the
% Cartesian segments, dwell = duration of zero-motion segments (s). Defaults: the 3e task, [2 4 6 8], 0.3 s.
if nargin < 2, mode = 'joint'; end
vmax = deg2rad([60 60 60 90 90 90]);
if nargin < 3 || isempty(W)
    Rg = [0 1 0; -1 0 0; 0 0 1]; Rp = [0 0 1; 0 1 0; -1 0 0]*Rg; Rh = Rg;
    W = {'home', [0.35 0.25 0], Rh; 'above grasp', [0.30 0.18 -0.15], Rg; 'grasp', [0.30 0.08 -0.15], Rg; ...
         'grasp', [0.30 0.08 -0.15], Rg; 'above grasp', [0.30 0.18 -0.15], Rg; 'above place', [0.25 0.18 0.20], Rp; ...
         'place', [0.25 0.08 0.20], Rp; 'place', [0.25 0.08 0.20], Rp; 'above place', [0.25 0.18 0.20], Rp; 'home', [0.35 0.25 0], Rh};
end
if nargin < 4 || isempty(cartSeg), cartSeg = [2 4 6 8]; end
if nargin < 5 || isempty(dwell), dwell = 0.3; end
nW = size(W,1); Q = zeros(nW,6); prev = [];
for k = 1:nW
    [S, ok] = ik_6r(W{k,2}, W{k,3}, P); best = inf;
    for s = 1:2                                            % front shoulder, elbow up
        if ~ok(s) || any(S(s,:) < P.qmin | S(s,:) > P.qmax), continue; end
        c = abs(S(s,4)) + abs(S(s,6)); if ~isempty(prev), c = max(abs(wrapPi(S(s,:) - prev))); end
        if c < best, best = c; Q(k,:) = S(s,:); end
    end
    if isinf(best), error('waypoint %d (%s) unreachable on the preferred branch', k, W{k,1}); end
    if ~soft_limit_6r(Q(k,:), P), error('waypoint %d (%s) violates the SPEC 5b soft limit', k, W{k,1}); end
    if ~selfcol_limit_6r(Q(k,:), P), error('waypoint %d (%s) violates the SPEC 5b wrist limit S3', k, W{k,1}); end
    if ~isempty(prev), Q(k,:) = prev + wrapPi(Q(k,:) - prev); end    % no 2*pi jumps
    prev = Q(k,:);
end
TR.names = W(:,1); TR.Q = Q; TR.t0 = zeros(nW-1,1); TR.T = zeros(nW-1,1); t = 0;
for k = 1:nW-1
    d = abs(Q(k+1,:) - Q(k,:));
    if all(d < 1e-12), T = dwell; else, T = max(0.5, ceil(20*max(1.875*d./vmax))/20); end
    TR.t0(k) = t; TR.T(k) = T; t = t + T;
end
TR.tend = t; TR.vmax = vmax;
if ~strcmp(mode, 'cartesian'), return; end
TR.P = P; TR.cart = false(nW-1,1); TR.cart(cartSeg) = true; TR.pa = zeros(nW-1,3); TR.pb = TR.pa;
TR.Rc = cell(nW-1,1); TR.row = zeros(nW-1,1); TR.pkT1 = zeros(nW-1,1); t = 0;
for k = 1:nW-1
    if TR.cart(k)
        TR.pa(k,:) = W{k,2}; TR.pb(k,:) = W{k+1,2}; TR.Rc{k} = W{k,3};
        assert(isequal(W{k,3}, W{k+1,3}), 'segment %d: orientation must be constant', k);
        S = ik_6r(W{k,2}, W{k,3}, P); E = ik_6r(W{k+1,2}, W{k+1,3}, P);
        r = find(max(abs(wrapPi(S - Q(k,:))), [], 2) < 1e-9 & max(abs(wrapPi(E - Q(k+1,:))), [], 2) < 1e-9, 1);
        if isempty(r), error('segment %d: start and end waypoints are not on one ik_6r branch', k); end
        TR.row(k) = r; Tk = TR; Tk.t0(:) = 0; Tk.T(k) = 1; pk = 0;     % sampled peak speed ratio at T = 1 s
        for s = linspace(0, 1, 4001), [~, qd] = ref_6r(Tk, s, k); pk = max(pk, max(abs(qd)./vmax)); end
        TR.T(k) = max(0.5, ceil(20*pk)/20); TR.pkT1(k) = pk;          % joint speed scales with 1/T
    end
    TR.t0(k) = t; t = t + TR.T(k);
end
TR.tend = t;
end
function a = wrapPi(a), a = mod(a + pi, 2*pi) - pi; end
