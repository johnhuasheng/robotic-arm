function supp_init_model(mdl)
init_control_model(mdl);cfg=control_config();ws=get_param(mdl,'ModelWorkspace');
wn=evalin(ws,'ctrl_wn');ci=evalin(ws,'controller_id');d=diag(cfg.M0);
assignin(ws,'Kp',d*wn^2);assignin(ws,'Kd',d*2*wn);
if ci==3,ki=d*(4/27)*wn^3;else,ki=zeros(2,1);end
assignin(ws,'Ki',ki);
end
