function s=read_sw_inertia(partName,csvFile)
% SolidWorks IMassProperty.GetMomentOfInertia(0): about COM, part axes.
% SW products are +integral(x*y dm). Simscape uses negative products,
% in the vector order [Iyz Izx Ixy]. No numeric property is hand-entered.
if nargin<2,csvFile=fullfile(fileparts(mfilename('fullpath')),'massprops_table.csv');end
t=readtable(csvFile);r=t(strcmp(t.part,partName),:);
assert(height(r)==1,'Expected one CSV row for %s.',partName);
s=struct('part',partName,'source',csvFile,'mass',r.mass_kg, ...
 'com',[r.com_x_m r.com_y_m r.com_z_m]);
s.sw_matrix=[r.Ixx_kg_m2 r.Ixy_kg_m2 r.Ixz_kg_m2; ...
 r.Iyx_kg_m2 r.Iyy_kg_m2 r.Iyz_kg_m2;r.Izx_kg_m2 r.Izy_kg_m2 r.Izz_kg_m2];
assert(norm(s.sw_matrix-s.sw_matrix','fro')<1e-14,'Asymmetric CSV inertia.');
s.moments=diag(s.sw_matrix)';
s.products=-[s.sw_matrix(2,3) s.sw_matrix(3,1) s.sw_matrix(1,2)];
s.tensor=diag(s.moments)-(s.sw_matrix-diag(s.moments));
assert(s.mass>0&&all(isfinite([s.mass s.com s.moments s.products])),'Invalid CSV property.');
assert(all(eig(s.tensor)>0),'Inertia must be positive definite.');
end
