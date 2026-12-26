function build_ctrl_model()
% 3e: copy simscape\arm6.slx to control\arm6_ctrl.slx and close the loop with ctrl6 (Interpreted MATLAB Function).
% Joints become torque-actuated (motion computed); initial state q0 from the model workspace.
root = fileparts(mfilename('fullpath')); src = fullfile(fileparts(root), 'simscape', 'arm6.slx'); mdl = 'arm6_ctrl';
if bdIsLoaded('arm6'), close_system('arm6', 0); end
if bdIsLoaded(mdl), close_system(mdl, 0); end
load_system(src); save_system('arm6', fullfile(root, [mdl '.slx'])); % renames the loaded model
add_block('simulink/Sources/Clock', [mdl '/Clock'], 'Position', [3200 1400 3220 1420]);
add_block('simulink/Signal Routing/Mux', [mdl '/Ctrl in'], 'Inputs', '13', 'Position', [3300 1300 3305 1700]);
add_line(mdl, 'Clock/1', 'Ctrl in/1', 'autorouting', 'on');
for k = 1:12, add_line(mdl, sprintf('Sense %d/1', k), sprintf('Ctrl in/%d', k + 1), 'autorouting', 'on'); end
add_block('simulink/User-Defined Functions/Interpreted MATLAB Function', [mdl '/Controller'], 'MATLABFcn', 'ctrl6(u)', ...
    'OutputDimensions', '6', 'Position', [3360 1480 3460 1520]);
add_line(mdl, 'Ctrl in/1', 'Controller/1', 'autorouting', 'on');
add_block('simulink/Sinks/To Workspace', [mdl '/Torque cmd'], 'VariableName', 'tau_cmd', 'SaveFormat', 'Timeseries', ...
    'MaxDataPoints', 'inf', 'Position', [3520 1560 3620 1590]);
add_line(mdl, 'Controller/1', 'Torque cmd/1', 'autorouting', 'on');
add_block('simulink/Signal Routing/Demux', [mdl '/Torque demux'], 'Outputs', '6', 'Position', [3520 1300 3525 1500]);
add_line(mdl, 'Controller/1', 'Torque demux/1', 'autorouting', 'on');
for k = 1:6
    b = sprintf('%s/J%d', mdl, k); p0 = get_param(b, 'PortHandles');
    set_param(b, 'TorqueActuationMode', 'InputTorque', 'MotionActuationMode', 'ComputedMotion');
    p1 = get_param(b, 'PortHandles'); tp = setdiff([p1.LConn p1.RConn], [p0.LConn p0.RConn]); assert(numel(tp) == 1);
    cv = sprintf('%s/Torque %d', mdl, k);
    add_block('nesl_utility/Simulink-PS Converter', cv, 'Unit', 'N*m', 'Position', [3600 1200+60*k 3660 1230+60*k]);
    add_line(mdl, sprintf('Torque demux/%d', k), sprintf('Torque %d/1', k), 'autorouting', 'on');
    pc = get_param(cv, 'PortHandles'); add_line(mdl, pc.RConn, tp, 'autorouting', 'on');
end
set_param(mdl, 'Solver', 'ode15s', 'RelTol', '1e-8', 'AbsTol', '1e-10', 'MaxStep', '1e-3');
save_system(mdl); close_system(mdl, 0);
fprintf('BUILD_CTRL=PASS\n');
end
