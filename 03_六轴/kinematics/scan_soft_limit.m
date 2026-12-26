function scan_soft_limit()
% SPEC 5b (v2.2) soft limit: W and TCP at Y >= P.ySoft. Maps the allowed (q2, q3) region inside the
% single-joint limits, classifies the 13 poses of the 3c CAD check, and writes boundary poses for the
% SolidWorks interference re-check (cad\run_cad.ps1 -Mode checklist). q1 = 0 throughout: the arm and
% turret rotate together with q1, so their relative geometry does not depend on q1.
root = fileparts(mfilename('fullpath')); cd(root); P = params_6r();
f = fopen(fullfile('results', 'soft_limit_scan.txt'), 'w', 'n', 'UTF-8'); cl = onCleanup(@() fclose(f));
say = @(varargin) lg(f, sprintf(varargin{:}));
say('soft limit scan %s  MATLAB %s; ySoft = %.3f m', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), version, P.ySoft);
%% 13 poses of the 3c CAD check (cad\Asm6.cs poseQ, deg)
names = {'zero','grasp','place','demo','q2min_q3max','q2min_q3min','q2max_q3max','q2max_q3min','q2up_q3min','q5max','q5min','q4_90_q5_90','q2_120_q3_m30'};
Q13 = [0 0 0 0 0 0; 26.5651 59.8132 -118.0895 0 -31.7237 26.5651; -38.6598 62.2554 -122.5463 0 -29.7091 -128.6598;
       30 60 -100 0 -40 0; 0 -45 0 0 0 0; 0 -45 -150 0 0 0; 0 150 0 0 0 0; 0 150 -150 0 0 0; 0 90 -150 0 0 0;
       0 45 -90 0 120 0; 0 45 -90 0 -120 0; 0 45 -90 90 90 0; 0 120 -30 0 0 0];
[ok13, m13, yW13, yT13] = soft_limit_6r(deg2rad(Q13), P);
say('[3c poses] name, yW, yTCP, margin (mm), soft limit (q as stored in Asm6.cs, rounded to 1e-4 deg):');
for k = 1:13, say('    %-14s yW %8.2f  yTCP %8.2f  margin %12.6f  %s', names{k}, 1000*yW13(k), 1000*yT13(k), 1000*m13(k), okStr(ok13(k))); end
Rg = [0 1 0; -1 0 0; 0 0 1]; Rp = [0 0 1; 0 1 0; -1 0 0]*Rg;     % SPEC section 7, exact IK (front, elbow up)
for c = {'grasp', [0.30; 0.08; -0.15], Rg; 'place', [0.25; 0.08; 0.20], Rp}.'
    S = ik_6r(c{2}, c{3}, P); [okE, mE] = soft_limit_6r(S(1:2,:), P);
    say('    %s from exact IK (rows 1-2): margin [%s] mm, %s', c{1}, sprintf(' %.2e', 1000*mE), okStr(all(okE)));
end
%% (q2, q3) map, 0.25 deg grid
g2 = -45:0.25:150; g3 = -150:0.25:0; [A2, A3] = meshgrid(deg2rad(g2), deg2rad(g3));
YW = P.d1 + P.a2*sin(A2) + P.d4*sin(A2 + A3) + P.a3*cos(A2 + A3);   % SPEC section 4, independent of q1
Q = zeros(numel(A2), 6); Q(:,2) = A2(:); Q(:,3) = A3(:); [~, ~, yWchk] = soft_limit_6r(Q(1:97:end,:), P);
say('[map] closed-form yW vs fk_6r on %d grid points: max diff %.2e m', size(yWchk,1), max(abs(yWchk - YW(1:97:end).')));
d = P.d6 + P.tool;
inW = YW >= P.ySoft;              % some tool direction keeps TCP >= ySoft (tool up)
inAll = YW - d >= P.ySoft;        % every tool direction keeps TCP >= ySoft (tool straight down)
say('[map] share of the q2-q3 joint box with yW >= %.0f mm: %.1f %%; with yW >= %.0f mm (any tool direction): %.1f %%', ...
    1000*P.ySoft, 100*mean(inW(:)), 1000*(P.ySoft + d), 100*mean(inAll(:)));
for q3 = [-150 -120 -90 -60 -30 0]
    c = abs(g3 - q3) < 1e-9; i1 = find(inW(c,:), 1); i2 = find(inAll(c,:), 1);
    say('    q3 = %4d deg: smallest allowed q2 = %7.2f deg (tool up) / %7.2f deg (tool down)', q3, g2(i1), g2(i2));
end
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [0 0 900 650]); ax = axes(fig); hold(ax, 'on');
imagesc(ax, g2, g3, double(inW) + double(inAll)); colormap(ax, [0.93 0.75 0.75; 0.98 0.92 0.75; 0.80 0.92 0.80]); clim(ax, [0 2]);
contour(ax, g2, g3, 1000*YW, [80 80], 'k', 'LineWidth', 1.5); contour(ax, g2, g3, 1000*YW, 1000*(P.ySoft + d)*[1 1], 'k--', 'LineWidth', 1.2);
plot(ax, Q13(:,2), Q13(:,3), 'ko', 'MarkerFaceColor', 'w'); text(ax, Q13(:,2) + 2, Q13(:,3) + 3, names, 'Interpreter', 'none', 'FontSize', 7);
axis(ax, 'xy'); axis(ax, [-45 150 -150 0]); xlabel(ax, 'q2 / deg'); ylabel(ax, 'q3 / deg'); box(ax, 'on');
title(ax, {sprintf('Soft limit SPEC 5b (q1 = 0): red y_W < %.0f mm, excluded', 1000*P.ySoft), ...
    'yellow: allowed only for some tool directions (TCP limit); green: allowed for any tool direction'}, 'FontSize', 9, 'Interpreter', 'none');
exportgraphics(fig, fullfile('results', 'soft_limit_map.png'), 'Resolution', 150); close(fig);
%% boundary poses for the CAD interference re-check
wr = {'w0', [0 0 0]; 'q5p120', [0 120 0]; 'q5m120', [0 -120 0]; 'q4q5_90', [90 90 0]};
rows = {}; q2s = -45:0.01:150;
for q3 = -150:15:0
    for w = 1:size(wr,1)
        Qs = [zeros(numel(q2s),1) q2s(:) q3*ones(numel(q2s),1) repmat(wr{w,2}, numel(q2s), 1)];
        okS = soft_limit_6r(deg2rad(Qs), P); i = find(okS, 1);
        if isempty(i), say('    no allowed q2 for q3 = %d, wrist %s', q3, wr{w,1}); continue; end
        rows(end+1,:) = {sprintf('edge_q3m%03d_%s', -q3, wr{w,1}), Qs(i,:)}; %#ok<AGROW>
    end
end
for q2 = [90 120 150]                                % folded back over the turret (upper side of the map)
    for w = 1:size(wr,1), rows(end+1,:) = {sprintf('fold_q2_%03d_%s', q2, wr{w,1}), [0 q2 -150 wr{w,2}]}; end %#ok<AGROW>
end
QB = vertcat(rows{:,2}); [okB, mB, yWB, yTB] = soft_limit_6r(deg2rad(QB), P);
assert(all(okB), 'a selected boundary pose violates the soft limit');
fc = fopen(fullfile('results', 'soft_limit_cad_poses.csv'), 'w', 'n', 'UTF-8');
fprintf(fc, 'pose,q1_deg,q2_deg,q3_deg,q4_deg,q5_deg,q6_deg,yW_mm,yTCP_mm,margin_mm\n');
for k = 1:size(QB,1), fprintf(fc, '%s,%s,%.4f,%.4f,%.4f\n', rows{k,1}, strjoin(compose('%.4f', QB(k,:)), ','), 1000*yWB(k), 1000*yTB(k), 1000*mB(k)); end
fclose(fc);
say('[cad poses] %d poses written to results\\soft_limit_cad_poses.csv (all satisfy the soft limit; edge poses have margin <= %.3f mm)', ...
    size(QB,1), 1000*max(mB(startsWith(rows(:,1), 'edge'))));
say('DONE');
end
function s = okStr(b), if b, s = 'allowed'; else, s = 'VIOLATES'; end, end
function lg(f, s), fprintf(f, '%s\n', s); fprintf('%s\n', s); end
