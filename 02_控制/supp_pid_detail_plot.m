function supp_pid_detail_plot()
% Refine plot presentation from saved data; keep earlier PNG unchanged.
root=fileparts(mfilename('fullpath'));cd(root);d=load('supp_pid_all.mat','runs');
assert(~isfile('supp_pid_comparison_v2.png'),'Preserve prior image.');
fig=figure('Visible','off','Color','w','Position',[100 100 1100 800]);
xyall=cell2mat(cellfun(@(r)r.xy,d.runs,'UniformOutput',false));
for k=1:3
 r=d.runs{k};subplot(2,2,1);hold on;plot(r.time,max(r.error_norm*1000,1e-10),'LineWidth',1.3);
 subplot(2,2,2);hold on;plot(r.xy(:,1),r.xy(:,2),'LineWidth',1.3);
 subplot(2,2,3);hold on;plot(r.time,r.integral(:,1),'LineWidth',1.3);
 subplot(2,2,4);hold on;plot(r.time,r.integral(:,2),'LineWidth',1.3);
end
subplot(2,2,1);set(gca,'YScale','log');ylim([1e-4 200]);grid on;xline(2,':');xlabel('Time(s)');ylabel('PID Cartesian error(mm)');legend('mp0','mp0.3','mp0.6');
subplot(2,2,2);plot([.30 .15],[.05 .25],'k--','LineWidth',1.2);grid on;axis equal;
xlim([min(xyall(:,1))-.02,max(xyall(:,1))+.02]);ylim([min(xyall(:,2))-.02,max(xyall(:,2))+.02]);xlabel('X(m)');ylabel('Y(m)');legend('mp0','mp0.3','mp0.6','Desired','Location','best');
for j=1:2,subplot(2,2,j+2);grid on;xline(2,':');xlabel('Time(s)');ylabel(sprintf('Integral error%d (rad s)',j));end
exportgraphics(fig,'supp_pid_comparison_v2.png','Resolution',150);close(fig);disp('SUPPLEMENT_PID_DETAIL_PLOT=PASS');
end
