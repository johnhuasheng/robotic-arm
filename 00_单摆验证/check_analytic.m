function a = check_analytic()
% SI units. Rectangular plate minus two through cylinders.
L=0.240; w=0.030; t=0.010; r=0.004; rho=2700; g=9.81;
mb=rho*L*w*t; mh=rho*pi*r^2*t;
m=mb-2*mh; d=0.100;
Ixx=mb*(w^2+t^2)/12-2*mh*(3*r^2+t^2)/12;
Iyy=mb*(L^2+t^2)/12-2*(mh*(3*r^2+t^2)/12+mh*d^2);
Izz=mb*(L^2+w^2)/12-2*(mh*r^2/2+mh*d^2);
Ip=Izz+m*d^2;
a=struct('m',m,'d',d,'com',[d 0 0],'Ic',[Ixx Iyy Izz], ...
 'Ip',Ip,'T0',2*pi*sqrt(Ip/(m*g*d)),'rho',rho,'g',g);
sw=fileread('sw_massprops.txt');
assert(contains(sw,'status=SUCCESS'),'No successful SolidWorks output.');
readval=@(key) read_numeric(sw,key);
a.sw_m=readval('mass_kg'); a.sw_com=arrayfun(@(k)readval(sprintf('com_%d_m',k)),0:2);
a.sw_Ic=arrayfun(@(k)readval(sprintf('Icom_%d_kg_m2',k)),[0 4 8]);
a.sw_Ip=readval('Iorigin_8_kg_m2');
a.mass_error_pct=100*abs(a.sw_m-m)/m;
a.com_error_pct=100*norm(a.sw_com-a.com)/norm(a.com);
a.inertia_error_pct=100*abs(a.sw_Ic-a.Ic)./a.Ic;
a.pivot_error_pct=100*abs(a.sw_Ip-Ip)/Ip;
f=fopen('analytic_comparison.txt','w','n','UTF-8'); c=onCleanup(@()fclose(f));
fprintf(f,'Analytic geometry: rectangle 240x30x10 mm, minus two D8 through holes at x=0,200 mm.\n');
fprintf(f,'Part extends x=[-20,220], y=[-15,15], z=[-5,5] mm.\n');
fprintf(f,'mb=rho*L*w*t; mh=rho*pi*r^2*t; m=mb-2*mh\n');
fprintf(f,'COM x=(mb*0.1-mh*0-mh*0.2)/m=0.1 m\n');
fprintf(f,'Ixx=mb*(w^2+t^2)/12-2*mh*(3*r^2+t^2)/12\n');
fprintf(f,'Iyy=mb*(L^2+t^2)/12-2*(mh*(3*r^2+t^2)/12+mh*0.1^2)\n');
fprintf(f,'Izz=mb*(L^2+w^2)/12-2*(mh*r^2/2+mh*0.1^2)\n');
fprintf(f,'Ipivot=Izz+m*d^2; T0=2*pi*sqrt(Ipivot/(m*g*d))\n\n');
fprintf(f,'quantity | analytic | SolidWorks API | relative error (%%)\n');
fprintf(f,'mass (kg) | %.15g | %.15g | %.9g\n',m,a.sw_m,a.mass_error_pct);
fprintf(f,'COM (m) analytic=[%.15g %.15g %.15g], API=[%.15g %.15g %.15g]\n',a.com,a.sw_com);
fprintf(f,'COM vector relative error=%.9g %% (norm difference / norm analytic)\n',a.com_error_pct);
fprintf(f,'COM y,z expected zero: use absolute error %.9g, %.9g m; relative error undefined.\n',abs(a.sw_com(2:3)));
for k=1:3
 fprintf(f,'Icom_%s (kg*m^2) | %.15g | %.15g | %.9g\n',char('x'+k-1),a.Ic(k),a.sw_Ic(k),a.inertia_error_pct(k));
end
fprintf(f,'Ipivot_Z (kg*m^2) | %.15g | %.15g | %.9g\n',Ip,a.sw_Ip,a.pivot_error_pct);
fprintf(f,'Small-angle theoretical period T0=%.15g s\n',a.T0);
assert(max([a.mass_error_pct a.com_error_pct a.inertia_error_pct a.pivot_error_pct])<0.01,'CAD vs analytic mismatch.');
save('analytic_values.mat','a');
disp(a);
end

function value=read_numeric(txt,key)
token=regexp(txt,['(?m)^' regexptranslate('escape',key) '=([^\r\n]+)'],'tokens','once');
assert(~isempty(token),'Missing SolidWorks key: %s',key);
value=str2double(token{1}); assert(isfinite(value),'Invalid numeric value: %s',key);
end
