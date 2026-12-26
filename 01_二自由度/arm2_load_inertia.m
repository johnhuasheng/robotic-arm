function arm2_load_inertia(mdl)
if nargin<1,mdl='arm2';end
root=fileparts(get_param(mdl,'FileName'));
if isempty(root),root=fileparts(mfilename('fullpath'));end
csv=fullfile(root,'massprops_table.csv');
ws=get_param(mdl,'ModelWorkspace');
assignin(ws,'sw_upper',read_sw_inertia('upper_arm',csv));
assignin(ws,'sw_forearm',read_sw_inertia('forearm',csv));
end
