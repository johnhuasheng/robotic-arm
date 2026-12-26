function supp_inverse_dynamics()
root=fileparts(mfilename('fullpath'));cd(root);cfg=control_config();
assert(~isfile('supp_inverse_dynamics.mat'),'New result name required; do not overwrite.');
t=(0:.00025:3)';q=zeros(numel(t),2);dq=q;ddq=q;fk=0;
for k=1:numel(t)
 [a,b,c,x]=supp_reference(t(k));q(k,:)=a';dq(k,:)=b';ddq(k,:)=c';
 fk=max(fk,norm([.25*cos(a(1))+.20*cos(sum(a));.25*sin(a(1))+.20*sin(sum(a))]-x));
end
assert(fk<1e-9,'Reference FK acceptance failed; stop.');
steps=[.001 .0005 .00025];diffErrors=zeros(3,2);
for j=1:3
 h=steps(j);ti=(h:h:2-h)';er=zeros(numel(ti),2);
 for k=1:numel(ti)
  [~,vp]=supp_reference(ti(k)+h);[~,vm]=supp_reference(ti(k)-h);
  [~,~,acc]=supp_reference(ti(k));er(k,:)=((vp-vm)/(2*h)-acc)';
 end
 diffErrors(j,:)=max(abs(er),[],1);
end
writetable(array2table([steps' diffErrors],'VariableNames',{'difference_step_s','max_ddq1_abs_error_rad_s2','max_ddq2_abs_error_rad_s2'}),'supp_acceleration_difference.csv');
loads=[0 .3 .6];tau=zeros(numel(t),2,3);peak=zeros(3,2);peakTime=peak;rows=cell(3,1);
for mi=1:3
 p=arm_parameters(loads(mi));
 for k=1:numel(t),[M,h,G]=arm_terms(q(k,:)',dq(k,:)',p);tau(k,:,mi)=(M*ddq(k,:)'+h+G)';end
 for axis=1:2
  [peak(mi,axis),idx]=max(abs(tau(:,axis,mi)));peakTime(mi,axis)=t(idx);
  if idx>1&&idx<numel(t)
   [tp,neg]=fminbnd(@(tt)-abs(component(tt,p,axis)),t(idx-1),t(idx+1),optimset('TolX',1e-12));
   if -neg>peak(mi,axis),peak(mi,axis)=-neg;peakTime(mi,axis)=tp;end
  end
 end
 rows{mi}={loads(mi),peak(mi,1),peak(mi,2),peakTime(mi,1),peakTime(mi,2),2*peak(mi,1),2*peak(mi,2)};
end
metrics=cell2table(vertcat(rows{:}),'VariableNames',{'mp_actual_kg','peak_tau1_Nm','peak_tau2_Nm','peak_time1_s','peak_time2_s','safety2_joint1_Nm','safety2_joint2_Nm'});
writetable(metrics,'supp_inverse_dynamics_peaks.csv');save('supp_inverse_dynamics.mat','t','q','dq','ddq','tau','metrics','steps','diffErrors','fk');
old=readtable('results_stage2.csv');oldPeaks=[max(old.peak_tau1_Nm),max(old.peak_tau2_Nm)];
comparison=table({'Original six-experiment maximum';'Perfect tracking inverse dynamics mp0.6'},[oldPeaks(1);peak(3,1)],[oldPeaks(2);peak(3,2)], ...
 [2*oldPeaks(1);2*peak(3,1)],[2*oldPeaks(2);2*peak(3,2)],'VariableNames',{'method','peak1_Nm','peak2_Nm','safety2_joint1_Nm','safety2_joint2_Nm'});
writetable(comparison,'supp_motor_comparison.csv');
fig=figure('Visible','off','Color','w','Position',[100 100 1000 700]);
for j=1:2,subplot(2,1,j);plot(t,squeeze(tau(:,j,:)),'LineWidth',1.1);grid on;xline(2,':');xlabel('Time (s)');ylabel(sprintf('ID torque %d (N m)',j));legend('mp=0','mp=0.3','mp=0.6');end
exportgraphics(fig,'supp_inverse_dynamics_torques.png','Resolution',150);close(fig);
fprintf('INVERSE_DYNAMICS_COMPLETE\n');disp(metrics);disp(comparison);disp(diffErrors);
end
function val=component(t,p,j)
[q,dq,ddq]=supp_reference(t);[M,h,G]=arm_terms(q,dq,p);v=M*ddq+h+G;val=v(j);
end
