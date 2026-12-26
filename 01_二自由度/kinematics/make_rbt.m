function robot=make_rbt()
robot=rigidBodyTree('DataFormat','row');robot.Gravity=[0 -9.81 0];
b1=rigidBody('upper_arm');j1=rigidBodyJoint('q1','revolute');j1.JointAxis=[0 0 1];
setFixedTransform(j1,eye(4));b1.Joint=j1;addBody(robot,b1,robot.BaseName);
b2=rigidBody('forearm');j2=rigidBodyJoint('q2','revolute');j2.JointAxis=[0 0 1];
setFixedTransform(j2,trvec2tform([0.25 0 0.01]));b2.Joint=j2;addBody(robot,b2,'upper_arm');
tip=rigidBody('tool');jt=rigidBodyJoint('tool_fixed','fixed');
setFixedTransform(jt,trvec2tform([0.20 0 0]));tip.Joint=jt;addBody(robot,tip,'forearm');
end
