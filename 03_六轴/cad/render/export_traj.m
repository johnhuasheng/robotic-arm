function export_traj()
% Joint angles of the 3e pick-and-place reference trajectory (control\task_traj_6r + ref_6r) sampled at 24 fps,
% for the kinematic playback animation in blender_animate.py (render only; no dynamics, not a Simscape result).
here = fileparts(mfilename('fullpath')); six = fullfile(here, '..', '..');
addpath(fullfile(six, 'kinematics'), fullfile(six, 'control'));
P = params_6r(); TR = task_traj_6r(P);
t = (0:1/24:TR.tend).'; Q = zeros(numel(t), 6);
for k = 1:numel(t), Q(k,:) = rad2deg(ref_6r(TR, t(k))); end
okSoft = soft_limit_6r(deg2rad(Q), P);
f = fopen(fullfile(here, 'traj_3e_24fps.csv'), 'w', 'n', 'UTF-8');
fprintf(f, 't_s,q1_deg,q2_deg,q3_deg,q4_deg,q5_deg,q6_deg\n');
fprintf(f, '%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f\n', [t Q].');
fclose(f);
fprintf('frames %d, duration %.3f s, soft limit S1/S2 on all frames: %d\n', numel(t), TR.tend, all(okSoft));
end
