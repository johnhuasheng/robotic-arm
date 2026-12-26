function stats=check_reference()
root=fileparts(mfilename('fullpath'));cd(root);cfg=control_config();
t=linspace(0,3,30001)';qd=zeros(numel(t),2);dqd=qd;xd=qd;fkerr=zeros(size(t));crossElbow=fkerr;
for k=1:numel(t)
 [q,v,x]=reference_2r(t(k));qd(k,:)=q';dqd(k,:)=v';xd(k,:)=x';
 fk=[.25*cos(q(1))+.20*cos(sum(q));.25*sin(q(1))+.20*sin(sum(q))];
 fkerr(k)=norm(fk-x);elbow=.25*[cos(q(1));sin(q(1))];crossElbow(k)=x(1)*elbow(2)-x(2)*elbow(1);
end
stats=struct('max_fk_error_m',max(fkerr),'min_abs_detJ_m2',min(abs(.25*.20*sin(qd(:,2)))), ...
 'min_abs_sin_q2',min(abs(sin(qd(:,2)))),'min_elbow_above_ray_cross_m2',min(crossElbow), ...
 'q2_min_deg',min(rad2deg(qd(:,2))),'q2_max_deg',max(rad2deg(qd(:,2))));
save('reference_data.mat','t','qd','dqd','xd','stats','cfg');
f=fopen('reference_check.txt','w','n','UTF-8');clean=onCleanup(@()fclose(f));
fprintf(f,'Exact online quintic reference, 2s motion + 1s hold. %d audit points.\n',numel(t));
fprintf(f,'Max FK(IK(xd))-xd=%.15g m; threshold <1e-9 m\n',stats.max_fk_error_m);
fprintf(f,'Negative-q2 elbow-up branch throughout; q2 range=[%.12g %.12g] deg\n',stats.q2_min_deg,stats.q2_max_deg);
fprintf(f,'Minimum |sin(q2)|=%.15g; minimum |detJ|=%.15g m^2\n',stats.min_abs_sin_q2,stats.min_abs_detJ_m2);
fprintf(f,'Minimum target-ray x elbow cross=%.15g m^2 >0 (elbow above ray).\n',min(crossElbow));
% Exact geometric bound over the straight segment, independent of sampling.
A=[.30;.05];D=[-.15;.20];smin=max(0,min(1,-dot(A,D)/dot(D,D)));
rmin=norm(A+smin*D);rmax=max(norm(A),norm(A+D));
fprintf(f,'Whole-path exact radius bound [%.15g %.15g] m is inside (0.05,0.45); thus no q2=0 or +/-pi.\n',rmin,rmax);
fprintf(f,'q0=[%.15g %.15g] rad; M0=%s kg*m^2\n',cfg.q0,mat2str(cfg.M0,17));
fprintf(f,'Kp diag=%s N*m/rad; Kd diag=%s N*m*s/rad\n',mat2str(cfg.Kp',17),mat2str(cfg.Kd',17));
if stats.max_fk_error_m>=1e-9||min(crossElbow)<=0||rmin<=.05||rmax>=.45
 fprintf(f,'REFERENCE_STATUS=FAIL\n');error('Stage2:AcceptanceStop','Reference validation failed; stop.');
end
fprintf(f,'REFERENCE_STATUS=PASS\n');disp(stats);
end
