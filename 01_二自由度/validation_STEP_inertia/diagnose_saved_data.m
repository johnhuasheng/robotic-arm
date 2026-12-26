function diagnose_saved_data()
% Diagnostic only: read existing A/B data. No Simscape run and no pass reassignment.
root=fileparts(mfilename('fullpath'));cd(root);
a=load('validation_A_data.mat');b=load('validation_B_data.mat');
f=fopen('failure_diagnosis.txt','w','n','UTF-8');cleanup=onCleanup(@()fclose(f));
fprintf(f,'READ-ONLY DIAGNOSIS OF EXISTING DATA. No new simulation. B remains FAILED.\n');
for im=1:2
 p=arm_parameters((im-1)*.3);
 A=p.m1*p.c1+(p.m2+p.mp)*p.L1;B=p.m2*p.c2+p.mp*p.L2;
 ca=cos(a.poses(:,1));cb=cos(sum(a.poses,2));
 Af=ca\((a.actual(:,1,im)-a.actual(:,2,im))/p.g);
 Bf=cb\(a.actual(:,2,im)/p.g);
 fprintf(f,'mp=%.1f: analytic A=%.15g kg*m, static torque inferred A=%.15g, difference=%.12g %%\n',p.mp,A,Af,100*(Af-A)/A);
 fprintf(f,'mp=%.1f: analytic B=%.15g kg*m, static torque inferred B=%.15g, difference=%.12g %%\n',p.mp,B,Bf,100*(Bf-B)/B);
end
[~,ix]=max(b.drift);
fprintf(f,'B peak drift=%.15g at t=%.12g s; E0=%.15g J; E_at_peak=%.15g J\n',b.mx,b.time(ix),b.E(1),b.E(ix));
fprintf(f,'Integrator settings: ode15s, RelTol1e-10, AbsTol1e-12, MaxStep0.0005s.\n');
fprintf(f,'Inference: reproducible static torque coefficient differences exist even without motion; CAD-derived physical properties differ from SW reference at about 1e-4 relative. This supports a model-property mismatch as a contributor, but does not prove the energy error is entirely caused by it.\n');
fprintf(f,'Next steps require user confirmation: read File Solid derived mass/COM/inertia; compare with SW, and isolate integration error without relaxing 1e-5. Alternative: explicitly use SW mass/COM/inertia in File Solid Custom mode while retaining STEP geometry, only if approved.\n');
end
