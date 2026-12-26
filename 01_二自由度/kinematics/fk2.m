function xy=fk2(q,L)
% q: N x 2 radians. q1 from +X; q2 relative angle, CCW positive.
if nargin<2,L=[0.25 0.20];end
xy=[L(1)*cos(q(:,1))+L(2)*cos(sum(q,2)), ...
    L(1)*sin(q(:,1))+L(2)*sin(sum(q,2))];
end
