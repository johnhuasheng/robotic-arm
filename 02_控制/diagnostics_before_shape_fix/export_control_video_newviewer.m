function export_control_video()
root=fileparts(mfilename('fullpath'));cd(root);addpath(root,fullfile(fileparts(root),'01_二自由度'));
log=fopen('LOG.md','a','n','UTF-8');fprintf(log,'\nexport_control_video actual run %s\n',char(datetime('now')));fclose(log);
try
 load('experiments_all.mat','runs');assert(numel(runs)==6,'Six experiments must finish first.');
 mdl='arm2_ctrl';load_system([mdl '.slx']);ws=get_param(mdl,'ModelWorkspace');cfg=control_config();
 assignin(ws,'controller_id',2);assignin(ws,'m_p',.3);assignin(ws,'q_initial',cfg.q0');
 set_param(mdl,'SimMechanicsOpenEditorOnUpdate','on');o=sim(mdl);
 % These calls follow the shipped R2024b Explorer toolstrip implementation.
 explorer=sm.gui.internal.MultibodyExplorer(mdl);viewer=explorer.getViewer();
 viewer.setViewConvention('YUp');viewer.setView('Front');viewer.fitView();drawnow;
 smwritevideo(mdl,fullfile(root,'C2_mp03_Yup.mp4'),'VideoFormat','mpeg-4', ...
  'FrameRate',30,'PlaybackSpeedRatio',1,'FrameSize',[960 720]);
 v=VideoReader('C2_mp03_Yup.mp4');frames=0;first=[];last=[];
 while hasFrame(v),frame=readFrame(v);frames=frames+1;if isempty(first),first=frame;end;last=frame;end
 assert(frames>0&&v.Duration>=2.9,'Video incomplete.');
 imwrite(first,'video_first_frame.png');imwrite(last,'video_last_frame.png');
 f=fopen('video_export.txt','w','n','UTF-8');
 fprintf(f,'Source: actual C2 simulation, mp_actual=mp_nom=0.3kg; no trajectory substitution.\n');
 fprintf(f,'smwritevideo called with YUp / front view, FrameRate30, FrameSize960x720, speed1.\n');
 fprintf(f,'Video duration=%.12g s; frames fully decoded=%d; fps=%.12g; size=%dx%d\n',v.Duration,frames,v.FrameRate,v.Width,v.Height);
 fprintf(f,'VIDEO_STATUS=PASS\n');fclose(f);
 save('video_simulation.mat','o');close_system(mdl,0);
 fprintf('VIDEO_EXPORT=PASS, frames=%d duration=%g\n',frames,v.Duration);
catch e
 f=fopen('video_export.txt','w','n','UTF-8');fprintf(f,'VIDEO_STATUS=FAILED\n%s\n',getReport(e,'extended','hyperlinks','off'));fclose(f);
 f=fopen('LOG.md','a','n','UTF-8');fprintf(f,'Video export error:\n%s\n',getReport(e,'extended','hyperlinks','off'));fclose(f);
 if bdIsLoaded('arm2_ctrl'),close_system('arm2_ctrl',0);end
 rethrow(e);
end
end
