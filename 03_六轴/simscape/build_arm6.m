function build_arm6()
% 3d: Simscape Multibody model of the six-axis arm (open chain, SPEC_3a v2.1 section 9).
% Geometry: STEP files from 03_六轴\cad (each part modelled in its body frame).
% Inertia: Custom, read from cad\massprops_parts.csv per part; Simscape products = -SW values
% (sign checked from the sign-probe principal axis in kinematics\cad_mass_model_6r.m).
% Joint axes are rotated onto the revolute Z axis with separate rotation-only Rigid Transforms.
root = fileparts(mfilename('fullpath')); cad = fullfile(fileparts(root), 'cad'); mdl = 'arm6';
if bdIsLoaded(mdl), close_system(mdl, 0); end
load_system('sm_lib'); load_system('nesl_utility'); new_system(mdl);
T = readtable(fullfile(cad, 'massprops_parts.csv'), 'TextType', 'string');
ws = get_param(mdl, 'ModelWorkspace');
assignin(ws, 'q0', zeros(1,6)); assignin(ws, 'm_p', 0.5);
add_block('sm_lib/Frames and Transforms/World Frame', [mdl '/World'], 'Position', [20 400 55 430]);
add_block('sm_lib/Utilities/Mechanism Configuration', [mdl '/Gravity'], 'Position', [20 40 100 80], ...
    'GravityVector', '[0 -9.81 0]', 'GravityVectorUnits', 'm/s^2');
add_block('nesl_utility/Solver Configuration', [mdl '/Solver'], 'Position', [130 40 190 80]);
w = ph(mdl, 'World'); link(mdl, w.RConn, ph(mdl, 'Gravity').RConn); link(mdl, w.RConn, ph(mdl, 'Solver').RConn);
solid(mdl, T, 'base', cad, w.RConn, 80, 520);
% joint table: parent offset (m, parent body frame), axis
off = [0 0 0; .06 .2 0; .25 0 0; 0 .04 0; .22 0 0; 0 0 0];
ax  = 'YZZXZX';
bodies = {{'turret','m1','m2'}, {'upper_arm','m3'}, {'elbow','m4'}, {'forearm','m5'}, {'wrist','m6'}, {'flange','gripper'}};   % SPEC v3.0 direct drives
parent = w.RConn; x = 100; J = struct('B', {}, 'F', {}, 'q', {}, 'v', {});
for i = 1:6
    t = rt(mdl, sprintf('T%d offset', i), off(i,:), eye(3), x, 300);           link(mdl, parent, t.LConn);
    Ra = axisRot(ax(i));
    r1 = rt(mdl, sprintf('T%d to joint Z', i), [0 0 0], Ra, x + 110, 300);    link(mdl, t.RConn, r1.LConn);
    J(i) = joint(mdl, sprintf('J%d', i), x + 220, 290, i);                     link(mdl, r1.RConn, J(i).B);
    r2 = rt(mdl, sprintf('T%d back', i), [0 0 0], Ra.', x + 310, 300);         link(mdl, J(i).F, r2.LConn);
    for k = 1:numel(bodies{i}), solid(mdl, T, bodies{i}{k}, cad, r2.RConn, x + 300 + 110*(k-1), 420); end
    parent = r2.RConn; x = x + 470;
end
tc = rt(mdl, 'TCP offset', [0.17 0 0], eye(3), x, 300); link(mdl, parent, tc.LConn);
% PointMass ignores CenterOfMass (first run put the payload at W): attach it to the TCP frame instead
add_block('sm_lib/Body Elements/Inertia', [mdl '/Payload'], 'Position', [x 420 x+70 480], 'InertiaType', 'PointMass', ...
    'Mass', 'm_p', 'MassUnits', 'kg');
link(mdl, tc.RConn, ph(mdl, 'Payload').RConn);
add_block('sm_lib/Frames and Transforms/Transform Sensor', [mdl '/TCP sensor'], 'Position', [x+120 280 x+190 360]);
s0 = ph(mdl, 'TCP sensor'); link(mdl, w.RConn, s0.LConn(1)); link(mdl, tc.RConn, s0.RConn(1));
tcpPorts = zeros(1,3); nm = {'SenseX', 'SenseY', 'SenseZ'};
for k = 1:3
    p0 = ph(mdl, 'TCP sensor'); set_param([mdl '/TCP sensor'], nm{k}, 'on'); tcpPorts(k) = newport(p0, ph(mdl, 'TCP sensor'));
end
ports = [[J.q] [J.v] tcpPorts]; units = [repmat({'rad'}, 1, 6) repmat({'rad/s'}, 1, 6) repmat({'m'}, 1, 3)];
add_block('simulink/Signal Routing/Mux', [mdl '/State mux'], 'Inputs', '15', 'Position', [x+500 600 x+505 1100]);
add_block('simulink/Sinks/To Workspace', [mdl '/State data'], 'VariableName', 'arm_state', 'SaveFormat', 'Timeseries', ...
    'MaxDataPoints', 'inf', 'Position', [x+560 830 x+660 870]);
for k = 1:15
    b = [mdl sprintf('/Sense %d', k)];
    add_block('nesl_utility/PS-Simulink Converter', b, 'Unit', units{k}, 'Position', [x+380 580+35*k x+440 600+35*k]);
    link(mdl, ports(k), ph(mdl, sprintf('Sense %d', k)).LConn);
    add_line(mdl, sprintf('Sense %d/1', k), sprintf('State mux/%d', k), 'autorouting', 'on');
end
add_line(mdl, 'State mux/1', 'State data/1', 'autorouting', 'on');
set_param(mdl, 'SolverType', 'Variable-step', 'Solver', 'ode15s', 'StopTime', '5', 'RelTol', '1e-10', 'AbsTol', '1e-12', ...
    'MaxStep', '0.0005', 'ReturnWorkspaceOutputs', 'on', 'SimMechanicsOpenEditorOnUpdate', 'off');
save_system(mdl, fullfile(root, 'arm6.slx')); close_system(mdl, 0);
fprintf('BUILD_ARM6=PASS\n');
end

function R = axisRot(a)
switch a                                   % columns = follower axes in base; follower Z = joint axis
    case 'X', R = [0 0 1; 0 1 0; -1 0 0];  % Ry(+90)
    case 'Y', R = [1 0 0; 0 0 1; 0 -1 0];  % Rx(-90)
    otherwise, R = eye(3);
end
end
function p = rt(mdl, name, tr, R, x, y)
b = [mdl '/' name]; add_block('sm_lib/Frames and Transforms/Rigid Transform', b, 'Position', [x y x+80 y+50]);
if any(tr), set_param(b, 'TranslationMethod', 'Cartesian', 'TranslationCartesianOffset', mat2str(tr), 'TranslationCartesianOffsetUnits', 'm');
else, set_param(b, 'TranslationMethod', 'None'); end
if isequal(R, eye(3)), set_param(b, 'RotationMethod', 'None');
else, set_param(b, 'RotationMethod', 'RotationMatrix', 'RotationMatrix', mat2str(R)); end
p = get_param(b, 'PortHandles');
end
function p = joint(mdl, name, x, y, i)
b = [mdl '/' name]; add_block('sm_lib/Joints/Revolute Joint', b, 'Position', [x y x+65 y+90]);
p0 = get_param(b, 'PortHandles'); p.B = p0.LConn(1); p.F = p0.RConn(1);
set_param(b, 'PositionTargetSpecify', 'on', 'PositionTargetValue', sprintf('q0(%d)', i), 'PositionTargetValueUnits', 'rad', ...
    'PositionTargetPriority', 'High', 'VelocityTargetSpecify', 'on', 'VelocityTargetValue', '0', 'VelocityTargetValueUnits', 'rad/s', ...
    'VelocityTargetPriority', 'High', 'TorqueActuationMode', 'NoTorque', 'MotionActuationMode', 'ComputedMotion', ...
    'DampingCoefficient', '0', 'SpringStiffness', '0', 'SensePosition', 'on');
p1 = get_param(b, 'PortHandles'); p.q = newport(p0, p1); p0 = p1;
set_param(b, 'SenseVelocity', 'on'); p.v = newport(p0, get_param(b, 'PortHandles'));
end
function solid(mdl, T, part, cad, frame, x, y)
r = find(T.part == part); assert(numel(r) == 1, 'missing mass props for %s', part);
L = [T.Lxx(r) T.Lxy(r) T.Lxz(r); T.Lyx(r) T.Lyy(r) T.Lyz(r); T.Lzx(r) T.Lzy(r) T.Lzz(r)];
b = [mdl '/' part]; add_block('sm_lib/Body Elements/File Solid', b, 'Position', [x y x+90 y+50], ...
    'ExtGeomFileName', fullfile(cad, [part '.STEP']), 'UnitType', 'FromFile', 'InertiaType', 'Custom', ...
    'Mass', num2str(T.mass_kg(r), 17), 'MassUnits', 'kg', ...
    'CenterOfMass', mat2str([T.cx(r) T.cy(r) T.cz(r)], 17), 'CenterOfMassUnits', 'm', ...
    'MomentsOfInertia', mat2str([L(1,1) L(2,2) L(3,3)], 17), 'MomentsOfInertiaUnits', 'kg*m^2', ...
    'ProductsOfInertia', mat2str(-[L(2,3) L(3,1) L(1,2)], 17), 'ProductsOfInertiaUnits', 'kg*m^2');
p = get_param(b, 'PortHandles'); link(mdl, frame, p.RConn);
end
function p = ph(mdl, name), p = get_param([mdl '/' name], 'PortHandles'); end
function link(mdl, a, b), add_line(mdl, a(1), b(1), 'autorouting', 'on'); end
function h = newport(a, b), h = setdiff([b.LConn b.RConn], [a.LConn a.RConn]); assert(numel(h) == 1); end
