function export_control_video(mode)
% Desktop: prepare -> set actual Explorer Y up / Front -> write.
if nargin<1,mode='prepare';end
root=fileparts(mfilename('fullpath'));cd(root);addpath(root,fullfile(fileparts(root),'01_二自由度'));
log=fopen('LOG.md','a','n','UTF-8');fprintf(log,'\nexport_control_video actual run %s\n',char(datetime('now')));fclose(log);
try
 load('experiments_all.mat','runs');assert(numel(runs)==6,'Six experiments must finish first.');
 mdl='arm2_ctrl';cfg=control_config();
 if strcmp(mode,'prepare')
  load_system([mdl '.slx']);ws=get_param(mdl,'ModelWorkspace');
  assignin(ws,'controller_id',2);assignin(ws,'m_p',.3);assignin(ws,'q_initial',cfg.q0');
  set_param(mdl,'SimMechanicsOpenEditorOnUpdate','on');o=sim(mdl);
  save('video_candidate_simulation.mat','o');
  f=fopen('video_export.txt','w');fprintf(f,'VIDEO_STATUS=PREPARED\nActual C2/mp0.3 simulation finished. Set visible Explorer Y up (XY Front), Front view, then export_control_video(''write'').\n');fclose(f);
  fprintf('VIDEO_PREVIEW_READY: actual C2/mp0.3; set Y-up/Front and write.\n');return;
 end
 assert(strcmp(mode,'write')&&bdIsLoaded(mdl),'Prepare visible model before write.');
 ws=get_param(mdl,'ModelWorkspace');assert(evalin(ws,'controller_id')==2&&evalin(ws,'m_p')==.3);
 load('video_candidate_simulation.mat','o');
 % View convention is checked in the actual desktop UI; use public exporter.
 candidate=fullfile(root,['C2_mp03_Yup_' char(datetime('now','Format','HHmmss')) '.mp4']);
 smwritevideo(mdl,candidate,'VideoFormat','mpeg-4', ...
  'FrameRate',30,'PlaybackSpeedRatio',1,'FrameSize',[960 720]);
 pause(5);validate_control_video(candidate);
 save('video_simulation.mat','o');close_system(mdl,0);
 fprintf('VIDEO_EXPORT=PASS\n');
catch e
 f=fopen('video_export.txt','w','n','UTF-8');fprintf(f,'VIDEO_STATUS=FAILED\n%s\n',getReport(e,'extended','hyperlinks','off'));fclose(f);
 f=fopen('LOG.md','a','n','UTF-8');fprintf(f,'Video export error:\n%s\n',getReport(e,'extended','hyperlinks','off'));fclose(f);
 if bdIsLoaded('arm2_ctrl'),close_system('arm2_ctrl',0);end
 rethrow(e);
end
end
