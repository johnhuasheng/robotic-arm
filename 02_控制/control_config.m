function cfg=control_config()
root=fileparts(mfilename('fullpath'));stage1=fullfile(fileparts(root),'01_二自由度');addpath(stage1);
cfg.pnom=arm_parameters(.3);[cfg.q0,~,cfg.A]=reference_2r(0);
[cfg.M0,~,~]=arm_terms(cfg.q0,[0;0],cfg.pnom);
cfg.wn=12;cfg.zeta=1;cfg.Kp=diag(cfg.M0)*cfg.wn^2;
cfg.Kd=diag(cfg.M0)*2*cfg.zeta*cfg.wn;
p=cfg.pnom;cfg.g_coeff=p.g*[p.m1*p.c1+(p.m2+p.mp)*p.L1;p.m2*p.c2+p.mp*p.L2];
cfg.mp_nom=.3;cfg.duration=3;cfg.motionDuration=2;
end
