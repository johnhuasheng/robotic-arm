function [M,h,G,V]=arm_terms(q,dq,p)
% Independently derived Euler-Lagrange model, SW mass and COM inertia.
q=q(:);dq=dq(:);b=p.L1*(p.m2*p.c2+p.mp*p.L2);
a=p.I1+p.m1*p.c1^2+p.I2+p.m2*(p.L1^2+p.c2^2)+p.mp*(p.L1^2+p.L2^2);
d=p.I2+p.m2*p.c2^2+p.mp*p.L2^2;
M=[a+2*b*cos(q(2)),d+b*cos(q(2));d+b*cos(q(2)),d];
h=[-b*sin(q(2))*(2*dq(1)*dq(2)+dq(2)^2);b*sin(q(2))*dq(1)^2];
A=p.m1*p.c1+(p.m2+p.mp)*p.L1;B=p.m2*p.c2+p.mp*p.L2;
G=p.g*[A*cos(q(1))+B*cos(q(1)+q(2));B*cos(q(1)+q(2))];
V=p.g*(A*sin(q(1))+B*sin(q(1)+q(2)));
end
