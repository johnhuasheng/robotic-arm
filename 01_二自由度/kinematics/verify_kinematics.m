function stats=verify_kinematics()
root=fileparts(fileparts(mfilename('fullpath')));addpath(fileparts(mfilename('fullpath')));
rng(20261029,'twister');L=[.25 .20];
% Uniform area sampling in reachable annulus, avoiding a biased q distribution.
r=sqrt((L(1)-L(2))^2+rand(1000,1)*((sum(L))^2-(diff(L))^2));
phi=2*pi*rand(1000,1)-pi;xy=[r.*cos(phi),r.*sin(phi)];
[qd,qu]=ik2(xy,L);ed=vecnorm(fk2(qd,L)-xy,2,2);eu=vecnorm(fk2(qu,L)-xy,2,2);
robot=make_rbt();erbt=zeros(1000,1);ez=zeros(1000,1);
for k=1:1000
 T=getTransform(robot,qd(k,:),'tool');
 erbt(k)=norm(T(1:2,4)'-xy(k,:));ez(k)=abs(T(3,4)-.01);
end
stats=struct('points',1000,'ik_plus_max_m',max(ed),'ik_minus_max_m',max(eu), ...
 'rbt_max_xy_error_m',max(erbt),'rbt_max_z_error_m',max(ez));
assert(max([ed;eu;erbt;ez])<1e-10,'Kinematics numerical consistency failure.');
fig=figure('Visible','off','Color','w','Position',[100 100 900 780]);
scatter(xy(:,1),xy(:,2),8,[.15 .45 .75],'filled');hold on;th=linspace(0,2*pi,800);
plot(sum(L)*cos(th),sum(L)*sin(th),'r-','LineWidth',1.7);
plot(abs(diff(L))*cos(th),abs(diff(L))*sin(th),'m-','LineWidth',1.7);
plot([0 L(1) sum(L)],[0 0 0],'r-o','LineWidth',2);
plot([0 -L(1) -L(1)+L(2)],[0 0 0],'m--o','LineWidth',1.5);
axis equal;grid on;xlim([-.5 .5]);ylim([-.5 .5]);xlabel('X (m)');ylabel('Y (m)');
title('2R workspace: 0.05 <= radius <= 0.45 m');
legend('1000 uniform-area reachable targets','Singular q_2=0','Singular q_2=+/-180 deg', ...
 'Extended example','Folded example','Location','southoutside');
exportgraphics(fig,fullfile(root,'workspace.png'),'Resolution',160);close(fig);
save(fullfile(root,'kinematics_results.mat'),'stats','xy','qd','qu','ed','eu','erbt','ez');
f=fopen(fullfile(root,'kinematics_results.txt'),'w','n','UTF-8');
fprintf(f,'Random seed=20261029, uniform-area targets=%d\n',stats.points);
fprintf(f,'IK q2-positive branch maximum round-trip error=%.15g m\n',stats.ik_plus_max_m);
fprintf(f,'IK q2-negative branch maximum round-trip error=%.15g m\n',stats.ik_minus_max_m);
fprintf(f,'rigidBodyTree vs analytic FK maximum XY error=%.15g m\n',stats.rbt_max_xy_error_m);
fprintf(f,'rigidBodyTree end Z=0.01m maximum error=%.15g m\n',stats.rbt_max_z_error_m);
fprintf(f,'det(J)=L1*L2*sin(q2), singular at q2=0,+/-pi.\n');
fprintf(f,'Branch naming is relative to shoulder-target ray: +q2 elbow below ray, -q2 above ray.\nKINEMATICS_STATUS=PASS\n');
fclose(f);disp(stats);
end
