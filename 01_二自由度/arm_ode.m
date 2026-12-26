function dz=arm_ode(~,z,p)
[M,h,G]=arm_terms(z(1:2),z(3:4),p);dz=[z(3:4);-M\(h+G)];
end
