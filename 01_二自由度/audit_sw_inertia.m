function audit_sw_inertia()
load_system('arm2.slx');arm2_load_inertia('arm2');ws=get_param('arm2','ModelWorkspace');
names={'Upper STEP','Forearm STEP'};parts={'upper_arm','forearm'};
keys={'Mass','CenterOfMass','MomentsOfInertia','ProductsOfInertia'};
f=fopen('custom_inertia_audit.txt','w','n','UTF-8');cleanup=onCleanup(@()fclose(f));
fprintf(f,'Reference: massprops_table.csv, actual SW COM inertia in kg*m^2.\n');
fprintf(f,'Simscape products = -[SW_Iyz SW_Izx SW_Ixy].\n');
for i=1:2
 s=read_sw_inertia(parts{i});b=['arm2/' names{i}];
 assert(strcmp(get_param(b,'InertiaType'),'Custom'),'Not Custom inertia.');
 expected={s.mass,s.com,s.moments,s.products};
 fprintf(f,'\n%s: STEP=%s; InertiaType=Custom\n',parts{i},get_param(b,'ExtGeomFileName'));
 for k=1:numel(keys)
  expression=get_param(b,keys{k});value=evalin(ws,expression);
  assert(isequal(value,expected{k}),'CSV value mismatch for %s/%s',b,keys{k});
  fprintf(f,'%s expression=%s; value=%s\n',keys{k},expression,mat2str(value,17));
 end
 fprintf(f,'SW original matrix=%s\nPhysical tensor after sign conversion=%s\n',mat2str(s.sw_matrix,17),mat2str(s.tensor,17));
end
fprintf(f,'CUSTOM_INERTIA_AUDIT=PASS\n');close_system('arm2',0);
end
