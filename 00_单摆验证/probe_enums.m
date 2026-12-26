load_system('sm_lib');
b='sm_lib/Body Elements/File Solid';
p=Simulink.Mask.get(b); disp(p.getParameter('BasedOnType'));
disp(get_param(b,'MaskStyles'));
disp(get_param(b,'MaskNames'));
