function audit_delivery()
root=fileparts(mfilename('fullpath')); cd(root);
fprintf('Saved-model and delivery audit, %s\n',char(datetime('now')));
disp('which -all pendulum:'); disp(which('pendulum','-all'));
load_system(fullfile(root,'pendulum.slx'));
assert(strcmp(get_param('pendulum/Link STEP','ExtGeomFileName'),'link.STEP'));
assert(strcmp(get_param('pendulum/Link STEP','InertiaType'),'CalculateFromGeometry'));
assert(strcmp(get_param('pendulum/Link STEP','BasedOnType'),'Density'));
assert(str2double(get_param('pendulum/Link STEP','Density'))==2700);
assert(strcmp(get_param('pendulum/Gravity','GravityVector'),'[0 -9.81 0]'));
assert(str2double(get_param('pendulum/Pivot Z','PositionTargetValue'))==5);
assert(str2double(get_param('pendulum','StopTime'))==10);
assert(strcmp(get_param('pendulum','Solver'),'ode15s'));
assert(str2double(get_param('pendulum','RelTol'))==1e-9);
assert(str2double(get_param('pendulum','AbsTol'))==1e-11);
assert(str2double(get_param('pendulum','MaxStep'))==0.001);
r=load('simulation_data.mat');
assert(abs(mean(diff(r.zc))-r.Tsim)<1e-14);
assert(r.err<1 && abs(r.time(end)-10)<1e-12);
assert(contains(fileread('results.txt'),'STATUS=PASS'));
im=imfinfo('angle.png'); fprintf('Angle image: %dx%d pixels\n',im.Width,im.Height);
fprintf('Raw data: %d samples, %d measured cycles, final time %.12g s\n',numel(r.time),numel(r.periods),r.time(end));
fprintf('T measured=%.15g s; T0=%.15g s; error=%.12g %%\n',r.Tsim,r.a.T0,r.err);
fprintf('Nonlinear ODE max difference=%.12g deg (%.12g %% of initial amplitude)\n',rad2deg(r.ode_error),100*r.ode_error/deg2rad(5));
close_system('pendulum',0);
f=fopen('LOG.md','a','n','UTF-8');
fprintf(f,'\nFinal audit PASS: saved SLX parameters, raw data / period, STATUS=PASS and PNG dimensions verified.\n'); fclose(f);
fprintf('DELIVERY_AUDIT=PASS\n');
end
