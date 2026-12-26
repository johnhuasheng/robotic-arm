function [q,dq,ddq,x,dx,ddx]=supp_reference(t)
% Analytic task acceleration and differentiated J*dq = dx.
[q,dq,x]=reference_2r(t);u=min(1,max(0,t/2));
if t>=0&&t<2
 ds=(30*u^2-60*u^3+30*u^4)/2;
 dds=(60*u-180*u^2+120*u^3)/4;
else,ds=0;dds=0;end
dx=[-.15;.20]*ds;ddx=[-.15;.20]*dds;
a=q(1);b=sum(q);da=dq(1);db=sum(dq);
J=[-.25*sin(a)-.20*sin(b),-.20*sin(b);.25*cos(a)+.20*cos(b),.20*cos(b)];
Jdot=[-.25*cos(a)*da-.20*cos(b)*db,-.20*cos(b)*db; ...
      -.25*sin(a)*da-.20*sin(b)*db,-.20*sin(b)*db];
ddq=J\(ddx-Jdot*dq);
end
