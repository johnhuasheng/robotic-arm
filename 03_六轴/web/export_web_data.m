function export_web_data()
% Data for the interactive page (web\index.html): joint model, limits, part list with SolidWorks mass properties,
% and the pick-and-place demo as simulated in Simscape (control\demo_pickplace, objects 0.25 kg): measured joint
% angles and TCP, applied motor torques, gripper opening, object poses and task phases, resampled to 30 Hz.
% Writes web\assets\robot_data.js (window.ROBOT_DATA = {...}) so the page also works when opened from disk.
root = fileparts(mfilename('fullpath')); six = fileparts(root);
addpath(fullfile(six, 'control'), fullfile(six, 'kinematics'));
global DEMO
R = demo_pickplace(0.25, false); D = DEMO; P = D.P; TR = D.TR;
tt = (0:1/30:TR.tend + 0.5).'; n = numel(tt);
[tq, iq] = unique(R.t); [tu, iu] = unique(R.tauTime);
q = interp1(tq, R.q(iq,:), tt); tau = interp1(tu, R.tau(iu,:), tt); tcp = interp1(tq, R.tcp(iq,:), tt);
grip = zeros(n,1); obj = zeros(n, 21); tref = zeros(n,3); Rg = D.Rg;
for k = 1:n
    g = demo_grip(tt(k)); grip(k) = g(1);
    y = demo_object(tt(k));
    for i = 1:3
        a = y(6*i-2); b = y(6*i-1); c = y(6*i);
        Rt = roty(a)*rotx(b)*rotz(c)*Rg;                     % object frame = tool frame (demo_object convention)
        obj(k, 7*i-6:7*i) = [y(6*i-5:6*i-3).' quat(Rt)];
    end
    K = fk_6r(ref_6r(TR, tt(k)), P); tref(k,:) = K.TCP.';
end
err = vecnorm(tcp - tref, 2, 2);
% task phases (segment k goes from waypoint k to k+1)
labels = cell(numel(TR.T), 1); objOf = zeros(numel(TR.T), 1);
for k = 1:numel(TR.T)
    a = D.W{k,1}; b = D.W{k+1,1}; i = sscanf(regexprep(b, '\D', ' '), '%d'); if isempty(i), i = 0; end; objOf(k) = i(1);
    if strcmp(b, 'home'), labels{k} = '返回初始位';
    elseif startsWith(b, 'above pick') && ~startsWith(a, 'pick'), labels{k} = '移至取料点上方';
    elseif startsWith(b, 'pick') && startsWith(a, 'above'), labels{k} = '直线下降';
    elseif startsWith(b, 'pick'), labels{k} = '夹爪合拢夹取';
    elseif startsWith(b, 'above pick'), labels{k} = '直线提起';
    elseif startsWith(b, 'above place') && startsWith(a, 'above pick'), labels{k} = '搬运至放置点上方';
    elseif startsWith(b, 'place') && startsWith(a, 'above'), labels{k} = '直线下放';
    elseif startsWith(b, 'place'), labels{k} = '张开释放';
    else, labels{k} = '直线退回'; end
end
% parts (SolidWorks mass properties)
T1 = readtable(fullfile(six, 'cad', 'massprops_parts.csv'), 'TextType', 'string');
T2 = readtable(fullfile(six, 'cad', 'demo_gripper', 'massprops_parts.csv'), 'TextType', 'string');
T = [T1; T2];
info = {
 'base',          0, '底座',             '分层底座控制舱，内置控制板、散热片和接口，四角地脚固定在桌面上。'
 'turret',        1, '转台',             '随 J1 绕竖直轴转动，承载 J2 关节模组；J1 用交叉滚子回转支承和内齿圈传动。'
 'm1',            1, 'J1 电机',          '立式电机，经小齿轮驱动固定在底座上的内齿圈，带动转台转动。'
 'm2',            1, 'J2 一体化关节模组', '与 J2 同轴的电机 + 减速器，驱动大臂俯仰；整机负载最大的关节。'
 'upper_arm',     2, '大臂',             '银色双侧板桁架臂，J2 到 J3 孔距 a2 = 250 mm。'
 'm3',            2, 'J3 一体化关节模组', 'SPEC v3.0 关节直驱：装在大臂末端，与 J3 同轴，驱动小臂。'
 'elbow',         3, '肘座',             '连接 J3 与 J4，内含 J4 轴承座。'
 'm4',            3, 'J4 电机',          '肘部后方与 J4 同轴，驱动小臂绕自身轴线旋转，兼作配重。'
 'forearm',       4, '小臂',             '双侧板小臂，J4 法兰到 J5 轴 190 mm，末端为腕叉。'
 'm5',            4, 'J5 一体化关节模组', '腕叉 +Z 侧外置，与 J5 同轴直驱，驱动手腕俯仰。'
 'wrist',         5, '腕部壳体',         'J5 轮毂与 J6 电机壳；v7 将内孔加深进 J5 轮毂以容纳选定的 M6。'
 'm6',            5, 'J6 电机',          '腕壳内与 J6 同轴：maxon GPX 22 二级 21:1 + ECX FLAT 22 L，Ø22 × 47.6 mm。'
 'flange',        6, '工具法兰',         'Ø50 法兰，6 × Ø5 孔位于 Ø36 节圆，连接夹爪。'
 'grip_palm',     6, '夹爪掌座',         '连杆平行夹爪的掌座与销轴，固定在法兰上。'
 'grip_link_ap',  7, '夹爪连杆 A+',      '平行四边形连杆，绕掌座销轴 (90, 6) mm 转动。'
 'grip_link_bp',  7, '夹爪连杆 B+',      '平行四边形连杆，绕掌座销轴 (100, 6) mm 转动。'
 'grip_link_an',  8, '夹爪连杆 A−',      '平行四边形连杆，绕掌座销轴 (90, −6) mm 转动。'
 'grip_link_bn',  8, '夹爪连杆 B−',      '平行四边形连杆，绕掌座销轴 (100, −6) mm 转动。'
 'grip_finger_p', 9, '手指 +',           '随连杆平移、不转动；张开时齿垫间距 38 mm，合拢 18 mm。'
 'grip_finger_n', 10, '手指 −',          '随连杆平移、不转动；张开时齿垫间距 38 mm，合拢 18 mm。'
 'grip_pad_p',    9, '齿垫 +',           '绿色锯齿夹持垫，6 齿。'
 'grip_pad_n',    10, '齿垫 −',          '绿色锯齿夹持垫，6 齿。'};
parts = struct('key', {}, 'body', {}, 'name', {}, 'desc', {}, 'mass', {}, 'material', {}, 'com', {});
for k = 1:size(info, 1)
    r = find(T.part == info{k,1}); assert(numel(r) == 1, 'mass props missing for %s', info{k,1});
    parts(end+1) = struct('key', info{k,1}, 'body', info{k,2}, 'name', info{k,3}, 'desc', info{k,4}, ...
        'mass', round(T.mass_kg(r), 5), 'material', char(T.material(r)), 'com', round([T.cx(r) T.cy(r) T.cz(r)], 5)); %#ok<AGROW>
end
Dq = readtable(fullfile(six, 'kinematics', 'results', '3b_drive_requirements.csv'), 'TextType', 'string', 'VariableNamingRule', 'preserve');
S6 = readtable(fullfile(six, 'kinematics', 'results', 'm6_sizing.csv')); tauMax = Dq.required_SF2_Nm.';
tauMax(6) = max(tauMax(6), S6.required_SF2_Nm(S6.e_mm == 10));
J = struct('name', {'J1', 'J2', 'J3', 'J4', 'J5', 'J6'}, 'origin', {[0 0 0], [0.06 0.2 0], [0.31 0.2 0], [0.31 0.24 0], [0.53 0.24 0], [0.53 0.24 0]}, ...
    'axis', {[0 1 0], [0 0 1], [0 0 1], [1 0 0], [0 0 1], [1 0 0]}, 'min', num2cell(rad2deg(P.qmin)), 'max', num2cell(rad2deg(P.qmax)), ...
    'vmax', num2cell(rad2deg(TR.vmax)), 'tauMax', num2cell(round(tauMax, 4)));
seg = struct('t0', num2cell(round(TR.t0, 4)), 'T', num2cell(round(TR.T, 4)), 'label', labels, 'obj', num2cell(objOf));
S = struct();
S.meta = struct('generated', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm')), 'source', ...
    'Simscape arm6_demo (control/demo_pickplace, 3 objects x 0.25 kg), SolidWorks parts v7', 'rate', 30);
S.joints = J; S.parts = parts; S.tcpOffset = [P.d6 + P.tool 0 0];
S.limits = struct('ySoft', P.ySoft, 's3aQ3', rad2deg(P.s3a.q3), 's3aQ4', rad2deg(P.s3a.q4), 's3bQ3', rad2deg(P.s3b.q3), 's3bQ5', rad2deg(P.s3b.q5max));
S.gripper = struct('L', hypot(0.030, 0.010), 'phi0', atan2(0.010, 0.030), 'deltaOpen', D.deltaOpen, ...
    'pins', [0.090 0.006; 0.100 0.006; 0.090 -0.006; 0.100 -0.006], 'padClosed', 0.018);
S.scene = struct('table', [0.95 0.010 0.95 0.20 -0.005 0.00], 'pickStands', [D.pick(:,1) 0.03*ones(3,1) D.pick(:,3)], ...
    'standSize', [0.040 0.060 0.040], 'placeStand', [0.25 0.03 0.20], 'placeSize', [0.050 0.060 0.050], 'objSize', D.objSize, ...
    'objColors', {{'#F2731A', '#F2CC26', '#D93340'}});
S.task = struct('tAttach', round(D.tAttach, 4), 'tDetach', round(D.tDetach, 4), 'segments', seg, 'tend', TR.tend + 0.5);
S.series = struct('t', round(tt.', 4), 'q', round(rad2deg(q), 4), 'tau', round(tau, 5), 'grip', round(grip.', 5), ...
    'obj', round(obj, 5), 'tcp', round(1000*tcp, 3), 'err', round(1000*err.', 5));
S.summary = struct('maxErr_mm', 1000*R.maxErr, 'peakTau', round(R.peakTau, 4), 'padOpen_mm', R.padOpen, 'padClosed_mm', R.padClosed, ...
    'objEnd_mm', round(1000*R.objEnd(:,1:3), 2));
txt = jsonencode(S);
u = double(txt); k = find(u > 127);                  % ASCII-only file: \uXXXX for every non-ASCII character, so the
for i = numel(k):-1:1                                % script decodes the same whatever charset the server or disk gives it
    txt = [txt(1:k(i)-1) sprintf('\\u%04x', u(k(i))) txt(k(i)+1:end)];
end
f = fopen(fullfile(root, 'assets', 'robot_data.js'), 'w', 'n', 'UTF-8'); fprintf(f, 'window.ROBOT_DATA = %s;\n', txt); fclose(f);
fprintf('robot_data.js: %d samples, %d segments, %.0f kB; max TCP error %.3f mm\n', n, numel(TR.T), numel(txt)/1024, 1000*R.maxErr);
end
function R = rotx(a), R = [1 0 0; 0 cos(a) -sin(a); 0 sin(a) cos(a)]; end
function R = roty(a), R = [cos(a) 0 sin(a); 0 1 0; -sin(a) 0 cos(a)]; end
function R = rotz(a), R = [cos(a) -sin(a) 0; sin(a) cos(a) 0; 0 0 1]; end
function q = quat(R)
% rotation matrix -> quaternion [x y z w] (Shepperd: largest diagonal term first, no sign ambiguity at 180 deg)
t = trace(R);
if t > 0
    s = 2*sqrt(1 + t); q = [(R(3,2) - R(2,3))/s, (R(1,3) - R(3,1))/s, (R(2,1) - R(1,2))/s, s/4];
elseif R(1,1) > R(2,2) && R(1,1) > R(3,3)
    s = 2*sqrt(1 + R(1,1) - R(2,2) - R(3,3)); q = [s/4, (R(1,2) + R(2,1))/s, (R(1,3) + R(3,1))/s, (R(3,2) - R(2,3))/s];
elseif R(2,2) > R(3,3)
    s = 2*sqrt(1 + R(2,2) - R(1,1) - R(3,3)); q = [(R(1,2) + R(2,1))/s, s/4, (R(2,3) + R(3,2))/s, (R(1,3) - R(3,1))/s];
else
    s = 2*sqrt(1 + R(3,3) - R(1,1) - R(2,2)); q = [(R(1,3) + R(3,1))/s, (R(2,3) + R(3,2))/s, s/4, (R(2,1) - R(1,2))/s];
end
q = q/norm(q);
end
