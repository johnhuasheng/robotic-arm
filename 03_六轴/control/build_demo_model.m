function build_demo_model()
% Pick-and-place demo model: copies simscape\arm6.slx (validated in 3d) to control\arm6_demo.slx and adds
%  - motors: the six joints become torque driven; torque = controller output limited to the motor capability (tau_max)
%  - controller demo_ctrl(u): computed torque on the demo_task reference, payload model switched on while an object is held
%  - moving gripper: the one-piece 'gripper' solid is replaced by the parts cad\demo_gripper\grip_* (same geometry):
%    palm fixed to the flange, four parallelogram links on revolute joints and two fingers with pads on rectangular
%    joints, all driven by demo_grip(t) (prescribed motion: open 38 mm / closed 18 mm between the pads)
%  - three objects (40 x 18 x 24 mm, tool x / y / z) whose poses follow demo_object(t): on their pick stands, carried
%    between grip and release, stacked on the place stand (prescribed motion, visual only)
%  - payload physics: while an object is held it acts on the TCP as a point mass, F = m_obj (g - a_TCP) with the reference
%    TCP acceleration, applied by an External Force block (first-order input filter 1 ms); arm6 Payload set to m_p = 0.
%    Object poses, finger motion and payload force are functions of time only, so there is no algebraic loop.
%  - table plate, three pick stands and the place stand, part colours, and the Mechanics Explorer opening on update
root = fileparts(mfilename('fullpath')); cad = fullfile(fileparts(root), 'cad'); src = fullfile(fileparts(root), 'simscape', 'arm6.slx');
gdir = fullfile(cad, 'demo_gripper'); mdl = 'arm6_demo';
if bdIsLoaded('arm6'), close_system('arm6', 0); end
if bdIsLoaded(mdl), close_system(mdl, 0); end
load_system('sm_lib'); load_system('nesl_utility');
load_system(src); save_system('arm6', fullfile(root, [mdl '.slx']));
ws = get_param(mdl, 'ModelWorkspace'); assignin(ws, 'm_p', 0); assignin(ws, 'tau_max', ones(1,6));
w = ph(mdl, 'World'); tcp = ph(mdl, 'TCP offset');
%% part colours (Mechanics Explorer shows STEP solids in one grey otherwise)
silver = [0.66 0.68 0.71]; black = [0.12 0.12 0.13]; gun = [0.24 0.25 0.28]; green = [0.48 0.84 0.12];
col = struct('base', gun, 'turret', gun, 'm1', black, 'm2', black, 'm3', black, 'm4', black, 'm5', black, 'm6', black, ...
    'upper_arm', silver, 'elbow', silver, 'forearm', silver, 'wrist', silver, 'flange', silver);
for f = fieldnames(col).', colour([mdl '/' f{1}], col.(f{1})); end
%% motors and controller
add_block('simulink/Sources/Clock', [mdl '/Clock'], 'Position', [3200 1400 3220 1420]);
add_block('simulink/Signal Routing/Mux', [mdl '/Ctrl in'], 'Inputs', '13', 'Position', [3300 1300 3305 1700]);
add_line(mdl, 'Clock/1', 'Ctrl in/1', 'autorouting', 'on');
for k = 1:12, add_line(mdl, sprintf('Sense %d/1', k), sprintf('Ctrl in/%d', k + 1), 'autorouting', 'on'); end
add_block('simulink/User-Defined Functions/Interpreted MATLAB Function', [mdl '/Controller'], 'MATLABFcn', 'demo_ctrl(u)', ...
    'OutputDimensions', '6', 'Position', [3360 1480 3460 1520]);
add_line(mdl, 'Ctrl in/1', 'Controller/1', 'autorouting', 'on');
add_block('simulink/Discontinuities/Saturation', [mdl '/Motor torque limit'], 'UpperLimit', 'tau_max', 'LowerLimit', '-tau_max', ...
    'Position', [3480 1480 3530 1520]);
add_line(mdl, 'Controller/1', 'Motor torque limit/1', 'autorouting', 'on');
add_block('simulink/Sinks/To Workspace', [mdl '/Torque cmd'], 'VariableName', 'tau_cmd', 'SaveFormat', 'Timeseries', ...
    'MaxDataPoints', 'inf', 'Position', [3560 1560 3660 1590]);
add_line(mdl, 'Motor torque limit/1', 'Torque cmd/1', 'autorouting', 'on');
add_block('simulink/Signal Routing/Demux', [mdl '/Torque demux'], 'Outputs', '6', 'Position', [3560 1300 3565 1500]);
add_line(mdl, 'Motor torque limit/1', 'Torque demux/1', 'autorouting', 'on');
for k = 1:6
    b = sprintf('%s/J%d', mdl, k); p0 = get_param(b, 'PortHandles');
    set_param(b, 'TorqueActuationMode', 'InputTorque', 'MotionActuationMode', 'ComputedMotion');
    tp = newport(p0, get_param(b, 'PortHandles'));
    cv = sprintf('%s/Motor M%d', mdl, k);
    add_block('nesl_utility/Simulink-PS Converter', cv, 'Unit', 'N*m', 'Position', [3620 1200+60*k 3680 1230+60*k]);
    add_line(mdl, sprintf('Torque demux/%d', k), sprintf('Motor M%d/1', k), 'autorouting', 'on');
    pc = get_param(cv, 'PortHandles'); add_line(mdl, pc.RConn, tp, 'autorouting', 'on');
end
%% payload force on the TCP while an object is held (function of time only: reference TCP acceleration)
add_block('simulink/User-Defined Functions/Interpreted MATLAB Function', [mdl '/Payload force'], 'MATLABFcn', 'demo_payload(u)', ...
    'OutputDimensions', '3', 'Position', [3460 1930 3560 1970]);
add_line(mdl, 'Clock/1', 'Payload force/1', 'autorouting', 'on');
add_block('simulink/Sinks/To Workspace', [mdl '/Payload log'], 'VariableName', 'payload_force', 'SaveFormat', 'Timeseries', ...
    'MaxDataPoints', 'inf', 'Position', [3600 2020 3700 2050]);
add_line(mdl, 'Payload force/1', 'Payload log/1', 'autorouting', 'on');
add_block('nesl_utility/Simulink-PS Converter', [mdl '/Payload PS'], 'Unit', 'N', 'FilteringAndDerivatives', 'filter', ...
    'SimscapeFilterOrder', '1', 'InputFilterTimeConstant', '0.001', 'Position', [3600 1930 3660 1960]);
add_line(mdl, 'Payload force/1', 'Payload PS/1', 'autorouting', 'on');
f = [mdl '/Payload weight']; add_block('sm_lib/Forces and Torques/External Force and Torque', f, 'Position', [3700 1920 3770 1980]);
p0 = ph(mdl, 'Payload weight'); set_param(f, 'EnableForce', 'on', 'ForceResolutionFrame', 'World');
fp = newport(p0, ph(mdl, 'Payload weight')); fr = [p0.LConn p0.RConn]; link(mdl, tcp.RConn, fr(1));   % only port before enabling the force
link(mdl, ph(mdl, 'Payload PS').RConn, fp);
%% moving gripper replaces the one-piece gripper solid (same body-6 frame as the flange)
g = get_param([mdl '/gripper'], 'LineHandles'); delete_line(g.RConn(g.RConn > 0)); delete_block([mdl '/gripper']);
b6 = ph(mdl, 'T6 back').RConn(1);
T = readtable(fullfile(gdir, 'massprops_parts.csv'), 'TextType', 'string');
solid(mdl, T, 'grip_palm', gdir, b6, 2400, 3000, gun);
add_block('simulink/User-Defined Functions/Interpreted MATLAB Function', [mdl '/Gripper motion'], 'MATLABFcn', 'demo_grip(u)', ...
    'OutputDimensions', '5', 'Position', [3360 2900 3460 2940]);
add_line(mdl, 'Clock/1', 'Gripper motion/1', 'autorouting', 'on');
add_block('simulink/Signal Routing/Demux', [mdl '/Gripper demux'], 'Outputs', '5', 'Position', [3500 2860 3505 2980]);
add_line(mdl, 'Gripper motion/1', 'Gripper demux/1', 'autorouting', 'on');
gu = {'rad', 'rad', 'm', 'm', 'm'}; gs = zeros(1,5);
for k = 1:5
    b = sprintf('%s/Gripper PS %d', mdl, k);
    add_block('nesl_utility/Simulink-PS Converter', b, 'Unit', gu{k}, 'FilteringAndDerivatives', 'filter', ...
        'SimscapeFilterOrder', '2', 'InputFilterTimeConstant', '0.002', 'Position', [3560 2840+40*k 3620 2865+40*k]);
    add_line(mdl, sprintf('Gripper demux/%d', k), sprintf('Gripper PS %d/1', k), 'autorouting', 'on');
    gs(k) = ph(mdl, sprintf('Gripper PS %d', k)).RConn(1);
end
lk = {'ap', 0.090, 1; 'bp', 0.100, 1; 'an', 0.090, -1; 'bn', 0.100, -1}; x = 2600;
for k = 1:4
    n = ['grip_link_' lk{k,1}]; pin = [lk{k,2} 0.006*lk{k,3} 0];
    r1 = rt(mdl, [n ' pin'], pin, eye(3), x, 3100); link(mdl, b6, r1.LConn);
    jb = [mdl '/' n ' joint']; add_block('sm_lib/Joints/Revolute Joint', jb, 'Position', [x+100 3090 x+165 3180]);
    j0 = get_param(jb, 'PortHandles'); link(mdl, r1.RConn, j0.LConn(1));
    trySet(jb, 'TorqueActuationMode', {'ComputedTorque'}); trySet(jb, 'MotionActuationMode', {'InputMotion'});
    link(mdl, gs(1 + (lk{k,3} < 0)), newport(j0, get_param(jb, 'PortHandles')));
    r2 = rt(mdl, [n ' back'], -pin, eye(3), x+200, 3100); link(mdl, j0.RConn(1), r2.LConn);
    solid(mdl, T, n, gdir, r2.RConn, x+300, 3100, silver); x = x + 420;
end
for s = [1 -1]
    sd = 'pn'; sd = sd(1 + (s < 0)); jb = [mdl '/grip_finger_' sd ' joint'];
    add_block('sm_lib/Joints/Rectangular Joint', jb, 'Position', [x 3090 x+70 3180]); link(mdl, b6, ph(mdl, ['grip_finger_' sd ' joint']).LConn(1));
    a = {'Px', 'Py'}; inp = [gs(3) gs(4 + (s < 0))];
    for k = 1:2
        p0 = ph(mdl, ['grip_finger_' sd ' joint']);
        trySet(jb, [a{k} 'TorqueActuationMode'], {'ComputedForce', 'ComputedTorque'}); trySet(jb, [a{k} 'MotionActuationMode'], {'InputMotion'});
        link(mdl, inp(k), newport(p0, ph(mdl, ['grip_finger_' sd ' joint'])));
    end
    fj = ph(mdl, ['grip_finger_' sd ' joint']).RConn(1);
    solid(mdl, T, ['grip_finger_' sd], gdir, fj, x+120, 3100, gun); solid(mdl, T, ['grip_pad_' sd], gdir, fj, x+240, 3100, green); x = x + 400;
end
%% objects: prescribed poses (Cartesian joint, then Ry, Rx, Rz revolutes, then the fixed grasp orientation Rg)
add_block('simulink/User-Defined Functions/Interpreted MATLAB Function', [mdl '/Object pose'], 'MATLABFcn', 'demo_object(u)', ...
    'OutputDimensions', '18', 'Position', [3360 2330 3460 2370]);
add_line(mdl, 'Clock/1', 'Object pose/1', 'autorouting', 'on');
add_block('simulink/Signal Routing/Demux', [mdl '/Object demux'], 'Outputs', '18', 'Position', [3500 2200 3505 2700]);
add_line(mdl, 'Object pose/1', 'Object demux/1', 'autorouting', 'on');
ocol = [0.95 0.45 0.10; 0.95 0.80 0.15; 0.85 0.20 0.25]; units = {'m', 'm', 'm', 'rad', 'rad', 'rad'}; Rg = [0 1 0; -1 0 0; 0 0 1];
for i = 1:3
    y0 = 2200 + 250*(i-1); mp = zeros(1,6);
    for k = 1:6
        b = sprintf('%s/Object %d PS %d', mdl, i, k);
        add_block('nesl_utility/Simulink-PS Converter', b, 'Unit', units{k}, 'FilteringAndDerivatives', 'filter', ...
            'SimscapeFilterOrder', '2', 'InputFilterTimeConstant', '0.002', 'Position', [3560 y0+35*k 3620 y0+25+35*k]);
        add_line(mdl, sprintf('Object demux/%d', 6*(i-1) + k), sprintf('Object %d PS %d/1', i, k), 'autorouting', 'on');
        mp(k) = ph(mdl, sprintf('Object %d PS %d', i, k)).RConn(1);
    end
    cj = sprintf('%s/Object %d xyz', mdl, i); add_block('sm_lib/Joints/Cartesian Joint', cj, 'Position', [3700 y0 3770 y0+100]);
    link(mdl, w.RConn, ph(mdl, sprintf('Object %d xyz', i)).LConn(1)); a = {'Px', 'Py', 'Pz'};
    for k = 1:3
        p0 = ph(mdl, sprintf('Object %d xyz', i));
        trySet(cj, [a{k} 'TorqueActuationMode'], {'ComputedForce', 'ComputedTorque'}); trySet(cj, [a{k} 'MotionActuationMode'], {'InputMotion'});
        link(mdl, mp(k), newport(p0, ph(mdl, sprintf('Object %d xyz', i))));
    end
    parent = ph(mdl, sprintf('Object %d xyz', i)).RConn(1); x = 3820; axs = 'YXZ';
    for k = 1:3
        Ra = axisRot(axs(k)); n = sprintf('Object %d r%s', i, lower(axs(k)));
        r1 = rt(mdl, [n ' to Z'], [0 0 0], Ra, x, y0); link(mdl, parent, r1.LConn);
        jb = [mdl '/' n]; add_block('sm_lib/Joints/Revolute Joint', jb, 'Position', [x+100 y0-10 x+165 y0+80]);
        j0 = get_param(jb, 'PortHandles'); link(mdl, r1.RConn, j0.LConn(1));
        trySet(jb, 'TorqueActuationMode', {'ComputedTorque'}); trySet(jb, 'MotionActuationMode', {'InputMotion'});
        link(mdl, mp(3+k), newport(j0, get_param(jb, 'PortHandles')));
        r2 = rt(mdl, [n ' back'], [0 0 0], Ra.', x+200, y0); link(mdl, j0.RConn(1), r2.LConn); parent = r2.RConn; x = x + 320;
    end
    rg = rt(mdl, sprintf('Object %d grasp orientation', i), [0 0 0], Rg, x, y0); link(mdl, parent, rg.LConn);
    brick(mdl, sprintf('Object %d', i), [0.040 0.018 0.024], ocol(i,:), rg.RConn, x+120, y0);
end
%% table and stands (welded to the world); stand tops at Y = 60 mm, where the objects rest
fixed(mdl, 'Table', [0.95 0.010 0.95], [0.20 -0.005 0.00], [0.78 0.72 0.62], w.RConn, 3400);
pk = [0.30 -0.15; 0.30 -0.06; 0.22 -0.21];
for i = 1:3, fixed(mdl, sprintf('Pick stand %d', i), [0.040 0.060 0.040], [pk(i,1) 0.030 pk(i,2)], [0.35 0.55 0.85], w.RConn, 3400 + 150*i); end
fixed(mdl, 'Place stand', [0.050 0.060 0.050], [0.25 0.030 0.20], [0.30 0.75 0.40], w.RConn, 4000);
set_param(mdl, 'Solver', 'ode15s', 'RelTol', '1e-8', 'AbsTol', '1e-10', 'MaxStep', '1e-3', 'SimMechanicsOpenEditorOnUpdate', 'on');
save_system(mdl); close_system(mdl, 0);
fprintf('BUILD_DEMO=PASS\n');
end

function colour(b, rgb)
try
    set_param(b, 'GraphicType', 'FromGeometry', 'GraphicVisPropType', 'SimpleVisualProperties', 'GraphicDiffuseColor', mat2str(rgb));
catch e
    fprintf('colour not set on %s: %s\n', b, e.message);
end
end
function solid(mdl, T, part, dir, frame, x, y, rgb)
% same inertia convention as simscape\build_arm6.m (Simscape products = -SolidWorks values)
r = find(T.part == part); assert(numel(r) == 1, 'missing mass props for %s', part);
L = [T.Lxx(r) T.Lxy(r) T.Lxz(r); T.Lyx(r) T.Lyy(r) T.Lyz(r); T.Lzx(r) T.Lzy(r) T.Lzz(r)];
b = [mdl '/' part]; add_block('sm_lib/Body Elements/File Solid', b, 'Position', [x y x+90 y+50], ...
    'ExtGeomFileName', fullfile(dir, [part '.STEP']), 'UnitType', 'FromFile', 'InertiaType', 'Custom', ...
    'Mass', num2str(T.mass_kg(r), 17), 'MassUnits', 'kg', ...
    'CenterOfMass', mat2str([T.cx(r) T.cy(r) T.cz(r)], 17), 'CenterOfMassUnits', 'm', ...
    'MomentsOfInertia', mat2str([L(1,1) L(2,2) L(3,3)], 17), 'MomentsOfInertiaUnits', 'kg*m^2', ...
    'ProductsOfInertia', mat2str(-[L(2,3) L(3,1) L(1,2)], 17), 'ProductsOfInertiaUnits', 'kg*m^2');
colour(b, rgb); p = get_param(b, 'PortHandles'); link(mdl, frame, p.RConn);
end
function trySet(b, name, vals)
for k = 1:numel(vals)
    try, set_param(b, name, vals{k}); return; catch, end
end
error('could not set %s on %s to any of {%s}', name, b, strjoin(vals, ', '));
end
function R = axisRot(a)
switch a                                   % columns = follower axes in base; follower Z = rotation axis
    case 'X', R = [0 0 1; 0 1 0; -1 0 0];
    case 'Y', R = [1 0 0; 0 0 1; 0 -1 0];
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
function brick(mdl, name, dims, rgb, frame, x, y)
b = [mdl '/' name]; add_block('sm_lib/Body Elements/Brick Solid', b, 'Position', [x y x+80 y+50]);
set_param(b, 'BrickDimensions', mat2str(dims), 'BrickDimensionsUnits', 'm', 'Density', '500', 'GraphicDiffuseColor', mat2str(rgb));
p = get_param(b, 'PortHandles'); link(mdl, frame, p.RConn);
end
function fixed(mdl, name, dims, centre, rgb, world, y)
t = rt(mdl, [name ' place'], centre, eye(3), 3200, y); link(mdl, world, t.LConn); brick(mdl, name, dims, rgb, t.RConn, 3320, y);
end
function p = ph(mdl, name), p = get_param([mdl '/' name], 'PortHandles'); end
function link(mdl, a, b), add_line(mdl, a(1), b(1), 'autorouting', 'on'); end
function h = newport(a, b), h = setdiff([b.LConn b.RConn], [a.LConn a.RConn]); assert(numel(h) == 1); end
