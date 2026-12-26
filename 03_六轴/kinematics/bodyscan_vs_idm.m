function bodyscan_vs_idm()
% Compare the fast self-collision scan (cad\bodyscan_validation.csv, Asm6.BodyScan) with SolidWorks
% InterferenceDetectionManager on the same poses (cad\interference_all.csv + interference_softlimit.csv).
% Only pairs the scan covers are compared: arm parts on different rigid bodies (SPEC v3.0 part list).
root = fileparts(mfilename('fullpath')); cad = fullfile(root, '..', 'cad');
body = containers.Map({'upper_arm','m3','elbow','m4','forearm','m5','wrist','m6','flange','gripper'}, {2,2,3,3,4,4,5,5,6,6});
cols = {'pose', 'pairs_volume_mm3'};            % the soft-limit file has two extra columns
I1 = readtable(fullfile(cad, 'interference_all.csv'), 'TextType', 'string', 'Delimiter', ',');
I2 = readtable(fullfile(cad, 'interference_softlimit.csv'), 'TextType', 'string', 'Delimiter', ',');
I = [I1(:, cols); I2(:, cols)];
idm = containers.Map();
for k = 1:height(I)
    v = 0;
    for tok = split(strtrim(I.pairs_volume_mm3(k)), ' ').'
        if strlength(tok) == 0, continue; end
        nv = split(tok, ':'); names = regexprep(split(nv(1), '+'), '-\d+$', '');
        if all(isKey(body, cellstr(names))) && body(char(names(1))) ~= body(char(names(2))), v = v + str2double(nv(2)); end
    end
    idm(char(I.pose(k))) = v;
end
B = readtable(fullfile(cad, 'bodyscan_validation.csv'), 'TextType', 'string');
d = nan(height(B),1); agree = true(height(B),1);
for k = 1:height(B)
    if ~isKey(idm, char(B.pose(k))), error('pose %s missing in the IDM results', B.pose(k)); end
    vi = idm(char(B.pose(k))); d(k) = abs(B.total_mm3(k) - vi); agree(k) = (vi > 0) == (B.total_mm3(k) > 0);
    if d(k) > 0.5 || ~agree(k), fprintf('  %s: scan %.3f mm3, IDM %.3f mm3\n', B.pose(k), B.total_mm3(k), vi); end
end
fprintf('poses %d; colliding (IDM) %d; max |scan - IDM| %.3f mm3; yes/no agreement %d/%d; boolean errors %d\n', height(B), ...
    sum(cell2mat(values(idm, cellstr(B.pose))) > 0), max(d), nnz(agree), height(B), nnz(strlength(string(B.boolean_errors)) > 0));
end
