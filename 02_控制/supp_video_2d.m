function supp_video_2d()
% Scientific rendering of SAVED ACTUAL SIMULATION q; not an Explorer video.
root=fileparts(mfilename('fullpath'));cd(root);
counter='supp_video_attempts.txt';attempt=0;if isfile(counter),attempt=str2double(strtrim(fileread(counter)));end
assert(attempt<2,'Two failures reached for this video method; stop and report.');
attempt=attempt+1;f=fopen(counter,'w');fprintf(f,'%d',attempt);fclose(f);
file=fullfile(root,sprintf('由仿真数据绘制_C1_C2_mp06_v1_attempt%d.mp4',attempt));
assert(~isfile(file),'Do not overwrite existing video.');
log=fopen('LOG.md','a','n','UTF-8');fprintf(log,'\n2D plot+VideoWriter attempt%d, actual saved run_C1/2_mp_060.mat, %s\n',attempt,char(datetime('now')));fclose(log);
try
 a=load('run_C1_mp_060.mat','run');b=load('run_C2_mp_060.mat','run');runs={a.run,b.run};
 allpoints=[0 0;.30 .05;.15 .25];
 for k=1:2,r=runs{k};assert(r.mp==.6);q=r.z(:,1:2);elbow=.25*[cos(q(:,1)),sin(q(:,1))];allpoints=[allpoints;r.xy;elbow];end
 lower=min(allpoints,[],1)-.06;upper=max(allpoints,[],1)+.06;
 fig=figure('Visible','off','Color','w','Position',[100 100 1200 640],'MenuBar','none','ToolBar','none');
 cleanfig=onCleanup(@()close(fig));ax=gobjects(2,1);arm=gobjects(2,1);trail=arm;dot=arm;
 for k=1:2
  ax(k)=subplot(1,2,k);hold on;plot([.30 .15],[.05 .25],'k--','LineWidth',1.5);
  trail(k)=plot(nan,nan,'Color',[.1 .5 .8],'LineWidth',1.5);arm(k)=plot(nan,nan,'o-','Color',[.8 .25 .1],'LineWidth',3,'MarkerFaceColor',[.8 .25 .1]);
  dot(k)=plot(nan,nan,'kp','MarkerFaceColor','y','MarkerSize',10);plot(0,0,'ks','MarkerFaceColor','k');
  axis equal;xlim([lower(1) upper(1)]);ylim([lower(2) upper(2)]);grid on;xlabel('X (m)');ylabel('Y (m)');
  title(sprintf('C%d, m_p=0.6 kg',k));legend('Desired line','Actual endpoint trail','Actual arm','Desired endpoint','Base','Location','southoutside');
 end
 heading=sgtitle('由仿真数据绘制 | C1 vs C2 | t = 0.000 s','FontName','Microsoft YaHei','FontSize',15);
 writer=VideoWriter(file,'MPEG-4');writer.FrameRate=30;writer.Quality=95;open(writer);cw=onCleanup(@()close(writer));
 frameTimes=(0:90)'/30;
 for j=1:numel(frameTimes)
  tt=frameTimes(j);
  for k=1:2
   r=runs{k};q=interp1(r.time,r.z(:,1:2),tt,'pchip');e=.25*[cos(q(1)) sin(q(1))];x=e+.20*[cos(sum(q)) sin(sum(q))];
   set(arm(k),'XData',[0 e(1) x(1)],'YData',[0 e(2) x(2)]);
   idx=r.time<=tt;set(trail(k),'XData',[r.xy(idx,1);x(1)],'YData',[r.xy(idx,2);x(2)]);
   [~,~,xd]=reference_2r(tt);set(dot(k),'XData',xd(1),'YData',xd(2));
  end
  heading.String=sprintf('由仿真数据绘制 | C1 vs C2 | t = %.3f s',tt);drawnow;
  frame=getframe(fig);writeVideo(writer,frame);
 end
 clear cw;v=VideoReader(file);n=0;first=[];last=[];while hasFrame(v),im=readFrame(v);n=n+1;if n==1,first=im;end;last=im;end
 assert(n==91&&v.Width>=1000&&v.Height>=600&&any(first(:)~=last(:)),'Video decode validation failed.');
 imwrite(first,sprintf('supp_video_first_frame_attempt%d.png',attempt));imwrite(last,sprintf('supp_video_last_frame_attempt%d.png',attempt));
 f=fopen('supp_video_status.txt','w','n','UTF-8');fprintf(f,'VIDEO_2D_RENDER=PASS\nFile=%s\nSource=run_C1_mp_060.mat and run_C2_mp_060.mat\n',file);
 fprintf(f,'Label=由仿真数据绘制; not Mechanics Explorer. PCHIP of actual joint states at30fps.\nFrames=%d Duration=%.12g Size=%dx%d\n',n,v.Duration,v.Width,v.Height);
 fprintf(f,'Fixed bounds including both actual elbows/endpoints/all times, desired path and origin, margin0.06m.\nFirst/last decoded PNGs saved for visual inspection.\n');fclose(f);
 disp('SUPPLEMENT_VIDEO_RENDER=PASS');
catch e
 f=fopen(sprintf('supp_video_failure_attempt%d.txt',attempt),'w','n','UTF-8');fprintf(f,'%s',getReport(e,'extended','hyperlinks','off'));fclose(f);
 f=fopen('LOG.md','a','n','UTF-8');fprintf(f,'2D video attempt%d FAILED:\n%s\n',attempt,getReport(e,'extended','hyperlinks','off'));fclose(f);rethrow(e);
end
end
