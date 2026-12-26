% Wrist soft limit S3 (SPEC 5b v2.3) against the CAD body scans in ..\cad:
% bodyscan_map / bodyscan_refine were used to design S3; bodyscan_verify (random poses, fixed seed,
% generated before S3 was set) is the acceptance check: every pose inside S3 must be collision-free.
root = fileparts(mfilename('fullpath')); P = params_6r(); cad = fullfile(root, '..', 'cad');
out = fopen(fullfile(root, 'results', 'selfcol_check.txt'), 'w', 'n', 'UTF-8');
say = @(varargin) cellfun(@(f) fprintf(f, varargin{:}), {1, out}, 'UniformOutput', false);
say('S3a: q3 < %.1f deg -> q4 outside (%.1f, %.1f) deg\n', rad2deg(P.s3a.q3), rad2deg(P.s3a.q4));
say('S3b: q3 < %.1f deg -> |q5| <= %.1f deg\n', rad2deg(P.s3b.q3), rad2deg(P.s3b.q5max));

% refine: collision boundaries
R = readScan(fullfile(cad, 'bodyscan_refine.csv'));
A = R(R.q5_deg == 0 & R.q6_deg == 0 & R.q4_deg >= 30 & R.q4_deg <= 150, :);
say('\nrefine, M5 band (q5 = q6 = 0):\n');
for q3 = unique(A.q3_deg).'
    h = A.q4_deg(A.q3_deg == q3 & A.n_pairs > 0);
    if isempty(h), say('  q3 = %7.1f  free\n', q3); else, say('  q3 = %7.1f  q4 %6.1f .. %6.1f\n', q3, min(h), max(h)); end
end
B = R(~(R.q5_deg == 0 & R.q6_deg == 0 & R.q4_deg >= 30 & R.q4_deg <= 150), :);
say('refine, gripper (q4 near 0 or 180), smallest |q5| that collides:\n');
for q3 = unique(B.q3_deg).'
    S = B(B.q3_deg == q3 & B.n_pairs > 0, :);
    if isempty(S), say('  q3 = %7.1f  free\n', q3); else, say('  q3 = %7.1f  |q5| >= %5.1f  pairs %s\n', q3, min(abs(S.q5_deg)), strjoin(unique(regexprep(split(strjoin(S.pairs_volume_mm3, ' '), ' '), ':.*', '')).', ' ')); end
end

% every scan: collisions inside S3 must be zero
for tag = ["map" "refine" "verify"]
    T = readScan(fullfile(cad, "bodyscan_" + tag + ".csv"));
    Q = deg2rad([T.q1_deg T.q2_deg T.q3_deg T.q4_deg T.q5_deg T.q6_deg]);
    ok = selfcol_limit_6r(Q, P); hit = T.n_pairs > 0;
    say('\n%s: %d poses, %d collide; inside S3 %d, of which collide %d; outside S3 %d, of which collide %d; boolean errors %d\n', ...
        tag, height(T), nnz(hit), nnz(ok), nnz(ok & hit), nnz(~ok), nnz(~ok & hit), nnz(strlength(string(T.boolean_errors)) > 0));
    k = find(ok & hit);
    for i = k(:).', say('  INSIDE-S3 COLLISION %s q = %s  %s\n', T.pose(i), mat2str([T.q3_deg(i) T.q4_deg(i) T.q5_deg(i) T.q6_deg(i)]), T.pairs_volume_mm3(i)); end
    if tag == "verify", pass = isempty(k); end
end
say('\nverify acceptance (no collision inside S3): %s\n', string(pass));
fclose(out);

function T = readScan(f)
% the pair and error columns are text; force it (a long run of empty cells made readtable guess numbers and lose the pairs)
opts = detectImportOptions(f, 'TextType', 'string'); opts = setvartype(opts, {'pose', 'pairs_volume_mm3', 'boolean_errors'}, 'string');
T = readtable(f, opts); T.pairs_volume_mm3 = fillmissing(T.pairs_volume_mm3, 'constant', ""); T.boolean_errors = fillmissing(T.boolean_errors, 'constant', "");
end
