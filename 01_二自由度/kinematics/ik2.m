function [elbowDown,elbowUp]=ik2(xy,L)
% Two analytic branches, column 2 respectively positive and negative.
% For a target on +X: positive q2 places elbow below the target ray;
% negative q2 places elbow above it. General targets: define relative to ray.
if nargin<2,L=[0.25 0.20];end
c=(sum(xy.^2,2)-sum(L.^2))/(2*prod(L));
if any(abs(c)>1+1e-12),error('ik2:unreachable','Target outside reachable annulus.');end
c=min(1,max(-1,c));s=sqrt(max(0,1-c.^2));
qplus=atan2(s,c);qminus=atan2(-s,c);
elbowDown=[atan2(xy(:,2),xy(:,1))-atan2(L(2)*s,L(1)+L(2)*c),qplus];
elbowUp=[atan2(xy(:,2),xy(:,1))-atan2(-L(2)*s,L(1)+L(2)*c),qminus];
elbowDown=atan2(sin(elbowDown),cos(elbowDown));
elbowUp=atan2(sin(elbowUp),cos(elbowUp));
end
