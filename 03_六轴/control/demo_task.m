function D = demo_task(P)
% Pick-and-place demo task: three objects are picked from three stands and stacked on the place stand.
% Same rules as 3e (task_traj_6r): front shoulder / elbow-up waypoints checked against joint limits, SPEC 5b soft
% limit and wrist limit S3; joint-space quintics between waypoints, Cartesian straight lines for every vertical
% approach and retreat, durations from the SPEC 5a speed limits. Dwell at each grasp and release: 0.6 s.
% Gripper: closed at home, opened on the way to the first object, closes in 0.4 s at each grasp (the object is held
% from the end of the closing), opens in 0.4 s at each release (the object is free from the start of the opening),
% closes again on the way home. Opening delta_open = 20.8 deg of the parallelogram links: 18 -> 38 mm between the pads.
Rg = [0 1 0; -1 0 0; 0 0 1]; Rp = [0 0 1; 0 1 0; -1 0 0]*Rg;
pick = [0.30 0.08 -0.15; 0.30 0.08 -0.06; 0.22 0.08 -0.21];      % object centres = TCP at the grasp
place = [0.25 0.08 0.20] + [0 0.04 0].*(0:2).';                  % stack: object height 40 mm
up = [0 0.10 0];
W = {'home', [0.35 0.25 0], Rg}; cart = []; idx = struct('pick', zeros(1,3), 'place', zeros(1,3));
for i = 1:3
    b = size(W,1);
    W = [W; {sprintf('above pick %d', i), pick(i,:) + up, Rg; sprintf('pick %d', i), pick(i,:), Rg; sprintf('pick %d', i), pick(i,:), Rg; ...
             sprintf('above pick %d', i), pick(i,:) + up, Rg; sprintf('above place %d', i), place(i,:) + up, Rp; ...
             sprintf('place %d', i), place(i,:), Rp; sprintf('place %d', i), place(i,:), Rp; sprintf('above place %d', i), place(i,:) + up, Rp}]; %#ok<AGROW>
    cart = [cart, b+1, b+3, b+5, b+7]; idx.pick(i) = b + 2; idx.place(i) = b + 6;   %#ok<AGROW> % segment indices of the dwells
end
W = [W; {'home', [0.35 0.25 0], Rg}];
TR = task_traj_6r(P, 'cartesian', W, cart, 0.6);
tc = 0.4; dOpen = deg2rad(20.8);
tA = TR.t0(idx.pick) + tc; tD = TR.t0(idx.place);
G = [TR.t0(1), 0, dOpen];                                        % gripper transitions: start time, from, to
for i = 1:3, G = [G; TR.t0(idx.pick(i)), dOpen, 0; TR.t0(idx.place(i)), 0, dOpen]; end %#ok<AGROW>
G = [G; TR.t0(end), dOpen, 0];
D = struct('TR', TR, 'W', {W}, 'Rg', Rg, 'Rp', Rp, 'pick', pick, 'place', place, 'tAttach', tA(:).', 'tDetach', tD(:).', ...
    'grip', G, 'tClose', tc, 'deltaOpen', dOpen, 'qPick', TR.Q(idx.pick,:), 'qPlace', TR.Q(idx.place,:), ...
    'objSize', [0.040 0.018 0.024], 'standTop', 0.060);
end
