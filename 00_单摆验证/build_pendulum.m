function build_pendulum()
root=fileparts(mfilename('fullpath')); cd(root);
log=fopen('LOG.md','a','n','UTF-8');
fprintf(log,'\n### MATLAB build_pendulum actual execution %s\n',char(datetime('now'))); fclose(log);
try
 a=check_analytic();
 assert(isfile('link.STEP'),'Missing actual SolidWorks STEP output.');
 mdl='pendulum';
 if bdIsLoaded(mdl), close_system(mdl,0); end
 load_system('sm_lib'); load_system('nesl_utility'); new_system(mdl);
 add_block('sm_lib/Frames and Transforms/World Frame',[mdl '/World'],'Position',[40 150 80 190]);
 add_block('sm_lib/Frames and Transforms/Rigid Transform',[mdl '/Downward zero'], ...
  'Position',[150 145 210 195],'RotationMethod','StandardAxis', ...
  'RotationStandardAxis','+Z','RotationAngle','-90','RotationAngleUnits','deg');
 j=[mdl '/Pivot Z'];
 add_block('sm_lib/Joints/Revolute Joint',j,'Position',[290 130 350 210]);
 % Track the original B/F handles before exposing the q sensor port.
 p0=get_param(j,'PortHandles'); jb=p0.LConn(1); jf=p0.RConn(1);
 set_param(j,'PositionTargetSpecify','on','PositionTargetValue','5', ...
  'PositionTargetValueUnits','deg','PositionTargetPriority','High', ...
  'VelocityTargetSpecify','on','VelocityTargetValue','0','VelocityTargetValueUnits','deg/s', ...
  'VelocityTargetPriority','High','TorqueActuationMode','NoTorque', ...
  'MotionActuationMode','ComputedMotion','DampingCoefficient','0', ...
  'SpringStiffness','0','SensePosition','on');
 p1=get_param(j,'PortHandles');
 old=[p0.LConn(:);p0.RConn(:)]; allp=[p1.LConn(:);p1.RConn(:)];
 qp=setdiff(allp,old);
 fprintf('Joint ports before/after sensor:\n'); disp(p0); disp(p1);
 assert(numel(qp)==1,'Cannot identify unique joint angle sensor port.');
 solid=[mdl '/Link STEP'];
 add_block('sm_lib/Body Elements/File Solid',solid,'Position',[450 135 550 205], ...
  'ExtGeomFileName','link.STEP','UnitType','FromFile','InertiaType','CalculateFromGeometry', ...
  'BasedOnType','Density','Density','2700','DensityUnits','kg/m^3');
 add_block('sm_lib/Utilities/Mechanism Configuration',[mdl '/Gravity'], ...
  'Position',[45 45 130 95],'GravityVector','[0 -9.81 0]','GravityVectorUnits','m/s^2');
 add_block('nesl_utility/Solver Configuration',[mdl '/Solver Configuration'],'Position',[160 40 220 100]);
 add_block('nesl_utility/PS-Simulink Converter',[mdl '/Angle rad'],'Position',[410 280 470 320],'Unit','rad');
 add_block('simulink/Sinks/To Workspace',[mdl '/Angle data'],'Position',[550 275 650 325], ...
  'VariableName','angle_data','SaveFormat','Timeseries','MaxDataPoints','inf');
 w=get_param([mdl '/World'],'PortHandles'); tr=get_param([mdl '/Downward zero'],'PortHandles');
 s=get_param(solid,'PortHandles'); cfg=get_param([mdl '/Gravity'],'PortHandles');
 sol=get_param([mdl '/Solver Configuration'],'PortHandles'); cv=get_param([mdl '/Angle rad'],'PortHandles');
 out=get_param([mdl '/Angle data'],'PortHandles');
 add_line(mdl,w.RConn(1),tr.LConn(1),'autorouting','on');
 add_line(mdl,tr.RConn(1),jb,'autorouting','on');
 add_line(mdl,jf,s.RConn(1),'autorouting','on');
 add_line(mdl,w.RConn(1),cfg.RConn(1),'autorouting','on');
 add_line(mdl,w.RConn(1),sol.RConn(1),'autorouting','on');
 add_line(mdl,qp,cv.LConn(1),'autorouting','on');
 add_line(mdl,cv.Outport(1),out.Inport(1),'autorouting','on');
 set_param(mdl,'SolverType','Variable-step','Solver','ode15s','StopTime','10', ...
  'RelTol','1e-9','AbsTol','1e-11','MaxStep','0.001','ReturnWorkspaceOutputs','on', ...
  'SimscapeLogType','all');
 set_param(mdl,'SimMechanicsOpenEditorOnUpdate','off');
 annotation=Simulink.Annotation(mdl,sprintf(['STEP CAD geometry; rho=2700 kg/m^3\n' ...
  'Pivot: hole1 at model origin; axis Z\nWorld gravity: [0 -9.81 0] m/s^2\n' ...
  'Rigid rotation -90 deg about Z makes q=0 vertically downward\nq(0)=5 deg, dq(0)=0, no torque/damping/spring']));
 annotation.Position=[270 20 720 110];
 save_system(mdl,fullfile(root,'pendulum.slx'));
 set_param(mdl,'SimulationCommand','update');
 fprintf('MODEL COMPILED SUCCESSFULLY\n');
 simout=sim(mdl);
 ts=simout.get('angle_data'); time=ts.Time; theta=ts.Data(:);
 assert(abs(time(end)-10)<1e-8 && numel(time)>5000,'Incomplete simulation.');
 assert(abs(theta(1)-deg2rad(5))<1e-7,'Initial angle mismatch.');
 assert(max(abs(theta))<deg2rad(5.01),'Unexpected equilibrium/axis/amplitude.');
 % Same-direction zero crossings, with linear interpolation; no toolbox needed.
 ix=find(theta(1:end-1)>0 & theta(2:end)<=0);
 zc=time(ix)-theta(ix).*(time(ix+1)-time(ix))./(theta(ix+1)-theta(ix));
 periods=diff(zc); assert(numel(periods)>=5,'Insufficient observed cycles.');
 Tsim=mean(periods); err=100*abs(Tsim-a.T0)/a.T0;
 % Independent nonlinear physical-pendulum solution validates File Solid inertia/pivot.
 [~,qref]=ode113(@(~,q)[q(2);-a.m*a.g*a.d/a.Ip*sin(q(1))],time,[deg2rad(5);0], ...
  odeset('RelTol',1e-11,'AbsTol',1e-13));
 ode_error=max(abs(theta-qref(:,1)));
 q0=deg2rad(5); Tfinite=a.T0*(2/pi)*ellipke(sin(q0/2)^2);
 fig=figure('Visible','off','Color','w','Position',[100 100 1200 650]);
 plot(time,rad2deg(theta),'b-','LineWidth',1.3); hold on;
 plot(time(1:100:end),rad2deg(qref(1:100:end,1)),'r.','MarkerSize',5);
 grid on; xlim([0 10]); ylim([-5.5 5.5]); xlabel('Time (s)'); ylabel('Angle from downward equilibrium (deg)');
 title(sprintf('CAD physical pendulum: measured T=%.9f s, small-angle T=%.9f s, error=%.5f%%',Tsim,a.T0,err));
 legend('Simscape File Solid (STEP geometry)','Independent nonlinear ODE','Location','southoutside');
 exportgraphics(fig,'angle.png','Resolution',180); close(fig);
 save('simulation_data.mat','time','theta','zc','periods','Tsim','err','qref','ode_error','a','Tfinite');
 f=fopen('results.txt','w','n','UTF-8'); cleanup=onCleanup(@()fclose(f));
 fprintf(f,'Source: actual MATLAB R2024b Simscape Multibody simulation, not synthesized data.\n');
 fprintf(f,'Timestamp: %s\n',char(datetime('now')));
 fprintf(f,'CAD: link.STEP, File Solid CalculateFromGeometry, BasedOnType=Density, Density=2700 kg/m^3.\n');
 fprintf(f,'Pivot hole1 origin; revolute Z; gravity=[0 -9.81 0] m/s^2; rigid zero rotation=-90 deg Z.\n');
 fprintf(f,'Initial angle=%.12g deg, initial angular velocity target=0 deg/s.\n',rad2deg(theta(1)));
 fprintf(f,'Actual simulation end=%.12g s; samples=%d.\n',time(end),numel(time));
 fprintf(f,'Solver=ode15s; RelTol=1e-9; AbsTol=1e-11; MaxStep=0.001 s.\n');
 fprintf(f,'Mass analytic=%.15g kg, SolidWorks=%.15g kg, relative error=%.9g %%\n',a.m,a.sw_m,a.mass_error_pct);
 fprintf(f,'COM analytic=[%.15g %.15g %.15g] m, SolidWorks=[%.15g %.15g %.15g] m\n',a.com,a.sw_com);
 fprintf(f,'COM norm relative error=%.9g %%\n',a.com_error_pct);
 fprintf(f,'Icom analytic XYZ=[%.15g %.15g %.15g] kg*m^2\n',a.Ic);
 fprintf(f,'Icom SW XYZ=[%.15g %.15g %.15g] kg*m^2\n',a.sw_Ic);
 fprintf(f,'Icom relative errors XYZ=[%.9g %.9g %.9g] %%\n',a.inertia_error_pct);
 fprintf(f,'Ipivot analytic=%.15g kg*m^2; SolidWorks=%.15g; relative error=%.9g %%\n',a.Ip,a.sw_Ip,a.pivot_error_pct);
 fprintf(f,'d=%.15g m, g=%.15g m/s^2\n',a.d,a.g);
 fprintf(f,'T_small_angle=2*pi*sqrt(Ipivot/(m*g*d))=%.15g s\n',a.T0);
 fprintf(f,'T_measured=%.15g s (mean of %d full cycles between downward zero crossings)\n',Tsim,numel(periods));
 fprintf(f,'Period relative error=%.12g %% ; target <1%%: %s\n',err,string(err<1));
 fprintf(f,'Cycle period std=%.12g s; min=%.12g s; max=%.12g s\n',std(periods),min(periods),max(periods));
 fprintf(f,'Finite-amplitude theory at 5 deg=%.15g s; measured error=%.12g %%\n',Tfinite,100*abs(Tsim-Tfinite)/Tfinite);
 fprintf(f,'Independent nonlinear ODE maximum angular difference=%.12g rad\n',ode_error);
 fprintf(f,'Downward zero crossing times (s):'); fprintf(f,' %.12g',zc); fprintf(f,'\n');
 fprintf(f,'Independent ODE error / initial amplitude=%.12g %%\n',100*ode_error/q0);
 fprintf(f,'Supplementary waveform tolerance=1%% of initial amplitude (%.12g rad).\n',0.01*q0);
 assert(err<1,'Period error exceeds 1%%.');
 assert(ode_error<0.01*q0,'Waveform deviation exceeds 1%% of initial amplitude.');
 fprintf(f,'STATUS=PASS\n'); clear cleanup;
 save_system(mdl);
 fprintf('SIMULATION PASS: Tsim=%.12g s, T0=%.12g s, error=%.9g %%\n',Tsim,a.T0,err);
 log=fopen('LOG.md','a','n','UTF-8'); fprintf(log,'Model compiled and simulated for 10 s. Period error=%.12g %%. PASS.\n',err); fclose(log);
 close_system(mdl,0);
catch e
 log=fopen('LOG.md','a','n','UTF-8'); fprintf(log,'MATLAB FAILED:\n```text\n%s\n```\n',getReport(e,'extended','hyperlinks','off')); fclose(log);
 rethrow(e);
end
end
