function m5_table_scan()
% SPEC v3.0 check: how low can the J5 direct-drive motor M5 (on the +Z side of the J5 fork, forearm body b4) get
% while the SPEC 5b soft limit S1/S2 (W, TCP at Y >= 80 mm) holds? Envelope points of M5 in the forearm frame
% (origin J4 foot, J5 at x = 220): square 38 x 38 mm with 4 mm corner chamfers from z = 32 to zTop (cad\Robot6.cs;
% first stack zTop = 80 mm reached 1.4 mm above the table, the flat motor ends at 59 mm).
% Grid over q2, q3, q4, q5 (q1 and q6 do not change the height of M5). Writes results\m5_table_scan.txt.
root = fileparts(mfilename('fullpath')); P = params_6r(); zTop = 52.5;   % v6 integrated drive r22 (bounded here by a 44 mm square), ends at 52.5
h = 22; c = 0; sq = [-h+c -h; h-c -h; h -h+c; h h-c; h-c h; -h+c h; -h h-c; -h -h+c];
pts = []; for z = [32 zTop], pts = [pts; [220 + sq(:,1), sq(:,2), z*ones(8,1)]]; end %#ok<AGROW>
pts = pts.'/1000;                                % 3 x 16, forearm frame, m
[g2, g3, g4, g5] = ndgrid(deg2rad(-45:5:150), deg2rad(-150:5:0), deg2rad(-180:15:165), deg2rad(-120:15:120));
h3 = 30; sq3 = [-h3+c -h3; h3-c -h3; h3 -h3+c; h3 h3-c; h3-c h3; -h3+c h3; -h3 h3-c; -h3 -h3+c];
p3 = []; for z = [-37 -61.5], p3 = [p3; [250 + sq3(:,1), sq3(:,2), z*ones(8,1)]]; end %#ok<AGROW>
p3 = p3.'/1000;                                  % M3 on the upper arm (b2, origin J2), v6 drive r30 bounded by a 60 mm square, z = -37..-61.5
best = inf; arg = []; best3 = inf; arg3 = []; nOk = 0;
for k = 1:numel(g2)
    q = [0 g2(k) g3(k) g4(k) g5(k) 0];
    if ~soft_limit_6r(q, P), continue; end
    nOk = nOk + 1;
    R4 = rotz(q(2) + q(3)) * rotx(q(4));         % forearm frame (q1 = 0)
    J4 = [P.a1; P.d1; 0] + P.a2*[cos(q(2)); sin(q(2)); 0] + rotz(q(2) + q(3))*[0; P.a3; 0];
    y = min(J4(2) + R4(2,:)*pts);
    if y < best, best = y; arg = q; end
    y3 = min(P.d1 + [sin(q(2)) cos(q(2)) 0]*p3);  % row 2 of rotz(q2)
    if y3 < best3, best3 = y3; arg3 = q; end
end
f = fopen(fullfile(root, 'results', 'm5_table_scan.txt'), 'w', 'n', 'UTF-8');
for fid = [1 f]
    fprintf(fid, 'M5 stack to z = %g mm; poses inside S1/S2 on the grid: %d\nlowest M5 envelope point: %.1f mm at q = [%s] deg\n', zTop, nOk, 1000*best, sprintf(' %g', round(rad2deg(arg))));
    fprintf(fid, 'lowest M3 envelope point: %.1f mm at q = [%s] deg\n', 1000*best3, sprintf(' %g', round(rad2deg(arg3))));
end
fclose(f);
end
function R = rotz(t), R = [cos(t) -sin(t) 0; sin(t) cos(t) 0; 0 0 1]; end
function R = rotx(t), R = [1 0 0; 0 cos(t) -sin(t); 0 sin(t) cos(t)]; end
