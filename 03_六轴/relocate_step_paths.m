function relocate_step_paths()
% After the project folder is moved, point every File Solid's ExtGeomFileName (an absolute STEP path saved in
% the .slx) at the same file under the current project root. Only models that contain a stale path are touched;
% each is backed up first as <name>.slx.bak (a different extension, so it cannot shadow the model on the path).
% Nothing else in the model is changed. A path whose relative part (from the 0X_ stage folder on) is not found
% under the new root is reported and the model is left unsaved.
six = fileparts(mfilename('fullpath')); root = fileparts(six);
files = [dir(fullfile(root, '0*', '**', '*.slx'))];
nFix = 0; bad = 0;
for k = 1:numel(files)
    f = fullfile(files(k).folder, files(k).name);
    [~, mdl] = fileparts(f);
    if bdIsLoaded(mdl), error('relocate:loaded', '%s is already loaded; close it first', mdl); end
    load_system(f);
    blk = find_system(mdl, 'LookUnderMasks', 'all', 'FollowLinks', 'on', 'RegExp', 'on', 'ExtGeomFileName', '.');
    todo = {}; bad0 = bad;
    for b = 1:numel(blk)
        p = get_param(blk{b}, 'ExtGeomFileName');
        if isempty(regexp(p, '^([A-Za-z]:|[\\/])', 'once')), continue; end   % relative name: moves with the model
        if isfile(p) && startsWith(p, root), continue; end
        t = regexp(p, '^.*?[\\/](0[0-9]_[^\\/]+[\\/].*)$', 'tokens', 'once');
        if isempty(t), fprintf('  ?? %s: cannot parse %s\n', blk{b}, p); bad = bad + 1; continue; end
        q = fullfile(root, strrep(t{1}, '/', filesep));
        if ~isfile(q), fprintf('  ?? %s: %s not found\n', blk{b}, q); bad = bad + 1; continue; end
        todo(end+1, :) = {blk{b}, p, q}; %#ok<AGROW>
    end
    if isempty(todo) || bad > bad0
        fprintf('%-60s %d File Solid, %d to fix%s\n', f(numel(root)+2:end), numel(blk), size(todo,1), repmat(' (NOT SAVED)', 1, bad > bad0));
        close_system(mdl, 0); continue
    end
    copyfile(f, [f '.bak']);
    for r = 1:size(todo, 1), set_param(todo{r,1}, 'ExtGeomFileName', todo{r,3}); end
    for r = 1:size(todo, 1), assert(strcmp(get_param(todo{r,1}, 'ExtGeomFileName'), todo{r,3})); end
    save_system(mdl); close_system(mdl, 0); nFix = nFix + 1;
    fprintf('%-60s %d File Solid, %d fixed, backup .slx.bak\n', f(numel(root)+2:end), numel(blk), size(todo,1));
    fprintf('    e.g. %s\n      -> %s\n', todo{1,2}, todo{1,3});
end
fprintf('models saved: %d, unresolved paths: %d\n', nFix, bad);
if bad > 0, error('relocate:unresolved', '%d STEP paths could not be resolved', bad); end
end
