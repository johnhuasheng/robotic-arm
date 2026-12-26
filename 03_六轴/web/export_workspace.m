function export_workspace()
% Workspace for the interactive page: TCP positions the arm reaches with the gripper pointing straight down
% (tool x = -Y, any yaw is not needed here: yaw 0 = the grasp orientation Rg of the demo), on a 20 mm grid at heights
% 80 ... 400 mm above the table. A point counts when some analytic IK solution (ik_6r) lies inside the joint limits,
% the SPEC 5b soft limit (W and TCP >= 80 mm) and the wrist limit S3. For the kept solution (front shoulder preferred,
% then largest manipulability) the Yoshikawa manipulability w = sqrt(det(J J')) of the geometric TCP Jacobian is stored,
% normalised by the largest value found. Also a cross-check sample for the page's JavaScript IK (same targets, q in deg).
% Writes web\assets\workspace.js (window.ROBOT_WS = {...}), ASCII only.
root = fileparts(mfilename('fullpath')); six = fileparts(root); addpath(fullfile(six, 'kinematics'));
P = params_6r(); Rg = [0 1 0; -1 0 0; 0 0 1];
xs = -0.70:0.02:0.70; zs = xs; ys = 0.08:0.04:0.40;
pts = zeros(0, 4); t0 = tic; nTry = 0;
for y = ys
    for x = xs
        for z = zs
            if hypot(x, z) > 0.72, continue; end
            nTry = nTry + 1;
            [S, ok] = ik_6r([x y z], Rg, P); best = -1;
            for s = find(ok).'
                q = S(s,:);
                if any(q < P.qmin | q > P.qmax), continue; end
                if ~soft_limit_6r(q, P) || ~selfcol_limit_6r(q, P), continue; end
                w = manip(q, P) * (1 + 0.001*(s <= 4));            % tie-break: front shoulder
                if w > best, best = w; end
            end
            if best >= 0, pts(end+1, :) = [x y z best]; end %#ok<AGROW>
        end
    end
end
w = pts(:,4); w = w/max(w);
% cross-check targets for the JavaScript IK: 12 reachable points, first valid solution (front shoulder first)
rng(3); chk = struct('p', {}, 'q', {});
idx = randperm(size(pts,1), 12);
for i = idx
    [S, ok] = ik_6r(pts(i,1:3), Rg, P);
    for s = find(ok).'
        q = S(s,:);
        if all(q >= P.qmin & q <= P.qmax) && soft_limit_6r(q, P) && selfcol_limit_6r(q, P)
            K = fk_6r(q, P); chk(end+1) = struct('p', round(1000*pts(i,1:3), 3), 'q', round(rad2deg(q), 6)); %#ok<AGROW>
            assert(norm(K.TCP.' - pts(i,1:3)) < 1e-9, 'IK/FK mismatch'); break
        end
    end
end
WS = struct('step_mm', 20, 'heights_mm', round(1000*ys), 'tried', nTry, 'reach', size(pts,1), ...
    'pts', round([1000*pts(:,1:3) 1000*w]), 'check', chk, 'P', struct('d1', P.d1, 'a1', P.a1, 'a2', P.a2, 'a3', P.a3, ...
    'd4', P.d4, 'd6', P.d6, 'tool', P.tool, 'L3', P.L3, 'phi', P.phi));
txt = jsonencode(WS);
f = fopen(fullfile(root, 'assets', 'workspace.js'), 'w', 'n', 'UTF-8'); fprintf(f, 'window.ROBOT_WS = %s;\n', txt); fclose(f);
fprintf('workspace: %d of %d grid points reachable with the gripper pointing down (%.1f s), %d IK check targets, %.0f kB\n', ...
    size(pts,1), nTry, toc(t0), numel(chk), numel(txt)/1024);
end
function w = manip(q, P)
K = fk_6r(q, P); J = zeros(6);
for i = 1:6, J(:,i) = [cross(K.z(:,i), K.TCP - K.p(:,i)); K.z(:,i)]; end
w = sqrt(max(0, det(J*J.')));
end
