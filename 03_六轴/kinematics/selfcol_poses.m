function selfcol_poses(kind)
% Pose lists for the elbow self-collision scans (cad\run_cad.ps1 -Mode bodyscan). The parts checked
% (upper arm outwards) collide only through q3..q6, so q1 = 0 and q2 = 60 deg throughout.
%   'map'    : grid q3 x q4 x q5 x q6 for designing the wrist soft limit (SPEC 5b, S3)
%   'refine' : finer grids around the two collision regions found by 'map'
%   'verify' : independent random poses (fixed seed), not on the map grid, for checking the limit
root = fileparts(mfilename('fullpath')); P = params_6r();
switch kind
    case 'map'
        [q6, q5, q4, q3] = ndgrid([0 90], -120:15:120, -180:30:150, [-150:5:-90 -75:15:0]);
        Q = [zeros(numel(q3),1) 60*ones(numel(q3),1) q3(:) q4(:) q5(:) q6(:)];
    case 'refine'
        % m5 band (upper_arm+m5 depends on q3, q4 only), then gripper near q4 = 0 and its mirror q4 = 180
        [q4, q3] = ndgrid(30:2.5:150, -150:2.5:-105);
        A = [q3(:) q4(:) zeros(numel(q3),2)];
        [q6, q5, q4, q3] = ndgrid(0:45:135, -120:5:-60, [-15 0 15], -150:2.5:-125);
        B = [q3(:) q4(:) q5(:) q6(:)];
        [q6, q5, q4, q3] = ndgrid(0:45:135, 60:5:120, [165 180], [-150 -140 -130]);
        C = [q3(:) q4(:) q5(:) q6(:)];
        X = [A; B; C]; Q = [zeros(size(X,1),1) 60*ones(size(X,1),1) X];
    case 'verify'
        rng(20261030, 'twister'); n = 6000; lo = rad2deg(P.qmin); hi = rad2deg(P.qmax);
        Q = [zeros(n,1) 60*ones(n,1) lo(3:6) + rand(n,4).*(hi(3:6) - lo(3:6))];
        Q(1:5000,3) = -150 + 60*rand(5000,1);                 % 5000 in the folded half [-150, -90] deg,
        Q = round(Q, 4);                                      % the last 1000 over the full q3 range
end
f = fopen(fullfile(root, 'results', ['selfcol_' kind '_poses.csv']), 'w', 'n', 'UTF-8');
fprintf(f, 'pose,q1,q2,q3,q4,q5,q6\n');
for k = 1:size(Q,1), fprintf(f, '%s%05d,%s\n', kind, k, strjoin(compose('%.4f', Q(k,:)), ',')); end
fclose(f); fprintf('%s: %d poses\n', kind, size(Q,1));
end
