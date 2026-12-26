function selfcol_map_view(csvPath)
% Text view of the elbow self-collision map (cad\bodyscan_map.csv): for each q3, a q5 x q4 table,
% '#' = collision for some q6 in the scan, '.' = free. Reads whatever rows exist (scan may be running).
T = readtable(csvPath, 'TextType', 'string', 'Delimiter', ',');
q3s = unique(T.q3_deg).'; q4s = unique(T.q4_deg).'; q5s = unique(T.q5_deg).';
fprintf('%d rows read; q3 values %s\n', height(T), mat2str(q3s));
for q3 = q3s
    S = T(T.q3_deg == q3, :); hit = S.n_pairs > 0;
    fprintf('\nq3 = %g: %d / %d poses collide; pairs: %s\n', q3, nnz(hit), height(S), strjoin(unique(regexprep(split(strjoin(S.pairs_volume_mm3(hit), ' '), ' '), ':.*', '')).', ' '));
    fprintf('   q5\\q4 %s\n', sprintf('%5d', q4s));
    for q5 = fliplr(q5s)
        row = blanks(0);
        for q4 = q4s
            k = S.q4_deg == q4 & S.q5_deg == q5;
            if ~any(k), c = ' '; elseif any(S.n_pairs(k) > 0), c = '#'; else, c = '.'; end
            row = [row sprintf('%5s', c)]; %#ok<AGROW>
        end
        fprintf('   %5d %s\n', q5, row);
    end
end
end
