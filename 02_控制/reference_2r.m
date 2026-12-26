function [qd,dqd,xd]=reference_2r(t)
%#codegen
% Exact quintic Cartesian reference and continuous elbow-up analytic IK.
u=min(1,max(0,t/2));s=10*u^3-15*u^4+6*u^5;
if t>=0 && t<2,ds=(30*u^2-60*u^3+30*u^4)/2;else,ds=0;end
xd=[.30-.15*s;.05+.20*s];dx=[-.15;.20]*ds;
L1=.25;L2=.20;c2=(xd(1)^2+xd(2)^2-L1^2-L2^2)/(2*L1*L2);
s2=-sqrt(1-c2*c2);q2=atan2(s2,c2);
q1=atan2(xd(2),xd(1))-atan2(L2*s2,L1+L2*c2);qd=[q1;q2];
J=[-L1*sin(q1)-L2*sin(q1+q2),-L2*sin(q1+q2); ...
    L1*cos(q1)+L2*cos(q1+q2), L2*cos(q1+q2)];
dqd=J\dx;
end
