function init_control_model(mdl)
if nargin<1,mdl='arm2_ctrl';end
root=fileparts(get_param(mdl,'FileName'));stage1=fullfile(fileparts(root),'01_二自由度');
addpath(root,stage1);cfg=control_config();ws=get_param(mdl,'ModelWorkspace');
assignin(ws,'sw_upper',read_sw_inertia('upper_arm',fullfile(stage1,'massprops_table.csv')));
assignin(ws,'sw_forearm',read_sw_inertia('forearm',fullfile(stage1,'massprops_table.csv')));
assignin(ws,'Kp',cfg.Kp);assignin(ws,'Kd',cfg.Kd);assignin(ws,'g_coeff',cfg.g_coeff);
% m_p/controller_id remain independently settable; compensation uses mp_nom.
end
