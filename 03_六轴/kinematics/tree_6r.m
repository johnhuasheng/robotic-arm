function tree = tree_6r(P, B, G, L)
% Independent rigidBodyTree built only from the SPEC section 3 zero-pose table
% (joint positions and axes), not from fk_6r. Optional B, G, L = mass_model_6r arm, grip, load
% (fields m, c, Ic per body). Row data format, SI, gravity -Y.
tree = rigidBodyTree('DataFormat', 'row', 'MaxNumBodies', 10);
tree.Gravity = P.g.';
O = [0 0 0                                     % J1 axis through origin
     P.a1 P.d1 0                               % J2
     P.a1+P.a2 P.d1 0                          % J3
     P.a1+P.a2 P.d1+P.a3 0                     % J4 axis point above J3
     P.a1+P.a2+P.d4 P.d1+P.a3 0                % J5 / W
     P.a1+P.a2+P.d4 P.d1+P.a3 0];              % J6 through W
ax = [0 1 0; 0 0 1; 0 0 1; 1 0 0; 0 0 1; 1 0 0];
parent = 'base';
for i = 1:6
    b = rigidBody(sprintf('b%d', i));
    j = rigidBodyJoint(sprintf('j%d', i), 'revolute');
    j.JointAxis = ax(i,:);
    j.PositionLimits = [P.qmin(i) P.qmax(i)];
    prev = [0 0 0]; if i > 1, prev = O(i-1,:); end
    setFixedTransform(j, trvec2tform(O(i,:) - prev));
    b.Joint = j;
    if nargin > 1
        setInertial(b, B.m(i), B.c(:,i), B.Ic(:,:,i));
    else
        b.Mass = 0; b.Inertia = zeros(1,6);
    end
    addBody(tree, b, parent); parent = b.Name;
end
addFixed(tree, 'flange', 'b6', [P.d6 0 0], 0, [0 0 0], zeros(3));
addFixed(tree, 'tcp', 'flange', [P.tool 0 0], 0, [0 0 0], zeros(3));
if nargin > 2                                  % gripper and payload on body 6, with their own inertia
    addFixed(tree, 'gripper', 'b6', [0 0 0], G.m(6), G.c(:,6), G.Ic(:,:,6));
    addFixed(tree, 'payload', 'b6', [0 0 0], L.m(6), L.c(:,6), L.Ic(:,:,6));
end
end

function addFixed(tree, name, parent, xyz, m, c, Ic)
b = rigidBody(name); j = rigidBodyJoint([name '_fix'], 'fixed');
setFixedTransform(j, trvec2tform(xyz)); b.Joint = j;
setInertial(b, m, c, Ic);
addBody(tree, b, parent);
end

function setInertial(b, m, c, Ic)
% rigidBody.Inertia is about the body-frame origin: parallel-axis shift from the COM
c = c(:); Io = Ic + m*(c.'*c*eye(3) - c*c.');
b.Mass = m; b.CenterOfMass = c.';
b.Inertia = [Io(1,1) Io(2,2) Io(3,3) Io(2,3) Io(1,3) Io(1,2)];
end
