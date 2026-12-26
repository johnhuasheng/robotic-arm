function drive_select_3a
% Reducer preselection from results/3a_drive_requirements.csv and the SPEC v2.1 speed limits.
% Ratios and efficiency are design choices (stated here), not catalogue data.
here = fileparts(mfilename('fullpath')); res = fullfile(here, 'results');
T = readtable(fullfile(res, '3a_drive_requirements.csv'), 'TextType', 'string');
vmax = deg2rad([60 60 60 90 90 90]);          % SPEC 5a joint speed limits
N    = [60 100 100 50 50 30];                  % total reduction (joint : motor)
eta  = 0.70;                                   % assumed reducer efficiency
tauJ6friction = 0.05;                          % J6 not covered by the point-mass model: assumed floor
req = T.required_SF2_Nm.'; req(6) = max(req(6), tauJ6friction);
tm = req./(N*eta); nm = vmax.*N*60/(2*pi); pw = req.*vmax;
fid = fopen(fullfile(res, '3a_reducer_preselection.csv'), 'w', 'n', 'UTF-8');
fprintf(fid, 'drive,joint_req_Nm,joint_vmax_deg_s,ratio,eta,motor_torque_Nm,motor_speed_rpm,joint_power_W\n');
for i = 1:6
    fprintf(fid, '%s,%.4f,%g,%d,%.2f,%.4f,%.1f,%.3f\n', T.drive(i), req(i), rad2deg(vmax(i)), N(i), eta, tm(i), nm(i), pw(i));
    fprintf('%s req %.3f N*m, vmax %g deg/s, N %d -> motor %.4f N*m at %.0f rpm, %.2f W\n', T.drive(i), req(i), rad2deg(vmax(i)), N(i), tm(i), nm(i), pw(i));
end
fclose(fid);
end
