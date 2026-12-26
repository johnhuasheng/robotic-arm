function p=arm_parameters(mp)
if nargin<1,mp=.3;end
root=fileparts(mfilename('fullpath'));t=readtable(fullfile(root,'massprops_table.csv'));
a=t(strcmp(t.part,'upper_arm'),:);b=t(strcmp(t.part,'forearm'),:);
assert(height(a)==1&&height(b)==1,'CAD mass table is incomplete.');
p=struct('L1',.25,'L2',.20,'m1',a.mass_kg,'m2',b.mass_kg,'c1',a.com_x_m, ...
 'c2',b.com_x_m,'I1',a.Izz_kg_m2,'I2',b.Izz_kg_m2,'g',9.81,'mp',mp);
end
