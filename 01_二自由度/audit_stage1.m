function audit_stage1(requireScreenshots)
if nargin<1,requireScreenshots=true;end
root=fileparts(mfilename('fullpath'));cd(root);
audit_sw_inertia();
a=load('validation_A_data.mat');b=load('validation_B_data.mat');
assert(all(size(a.actual)==[5 2 2]));assert(max(a.errors,[],'all')<.001);
assert(abs(b.time(end)-5)<1e-10&&b.mx<1e-5);
E=zeros(size(b.time));p=arm_parameters(.3);
for k=1:numel(E)
 [M,~,~,V]=arm_terms(b.z(k,1:2),b.z(k,3:4),p);
 E(k)=.5*b.z(k,3:4)*M*b.z(k,3:4)'+V;
end
assert(max(abs(E-b.E))<1e-13,'Stored energy does not match independent formula.');
assert(abs(max(abs(E-E(1)))/abs(E(1))-b.mx)<1e-14);
small=load('validation_C_small_data.mat');large=load('validation_C_large_data.mat');
assert(abs(small.time(end)-5)<1e-10&&abs(large.time(end)-1)<1e-10);
assert(all(isfinite([small.delta(:);large.delta(:)])));
old=load(fullfile('validation_STEP_inertia','validation_B_data.mat'));
assert(old.mx>=1e-5,'The preserved original failure was changed.');
manifestText=fileread(fullfile('validation_STEP_inertia','manifest.json'));
manifest=jsondecode(erase(manifestText,char(65279))); % Preserve archive BOM; strip only in memory.
for k=1:numel(manifest)
 p=fullfile('validation_STEP_inertia',manifest(k).path);
 fid=fopen(p,'rb');bytes=fread(fid,Inf,'*uint8');fclose(fid);
 md=java.security.MessageDigest.getInstance('SHA-256');
 if ~isempty(bytes),md.update(typecast(bytes,'int8'),int32(0),int32(numel(bytes)));end
 hash=upper(reshape(dec2hex(typecast(md.digest(),'uint8'),2)',1,[]));
 assert(strcmp(hash,manifest(k).sha256),'Archive hash changed: %s',p);
end
plots={'workspace.png','validation_A_gravity.png','validation_B_energy.png', ...
 'validation_C_small.png','validation_C_large.png'};
for k=1:numel(plots),info=imfinfo(plots{k});assert(strcmp(info.Format,'png'));end
if requireScreenshots
 for image={'arm_assembly.png','mechanics_explorer.png'}
  info=imfinfo(image{1});assert(strcmp(info.Format,'png'),'Screenshot must be actual PNG.');
 end
end
assert(contains(fileread('results_stage1.txt'),'STAGE1_DYNAMICS=PASS'));
if requireScreenshots,file='delivery_audit_stage1.txt';else,file='numerical_audit_stage1.txt';end
f=fopen(file,'w','n','UTF-8');cleanup=onCleanup(@()fclose(f));
fprintf(f,'Actual saved data and model audit %s\n',char(datetime('now')));
fprintf(f,'A max error=%.15g %% <0.1%%\n',100*max(a.errors,[],'all'));
fprintf(f,'B drift=%.15g <1e-5, %d samples, energy independently recomputed.\n',b.mx,numel(b.time));
fprintf(f,'C small 5s max angle error=%.15g rad; C large 1s=%.15g rad\n',max(small.angleError),max(large.angleError));
fprintf(f,'Original STEP-derived B drift=%.15g, preserved; archive hashes=%d verified.\n',old.mx,numel(manifest));
fprintf(f,'CSV Custom inertia readback and sign/order audited; all scientific plots valid PNG.\n');
fprintf(f,'which -all arm2:\n');paths=which('arm2','-all');fprintf(f,'%s\n',paths{:});
if requireScreenshots
 fprintf(f,'Actual PNG screenshots checked. DELIVERY_AUDIT=PASS\n');
else
 fprintf(f,'Screenshots pending; NUMERICAL_AUDIT=PASS; full delivery audit not yet complete.\n');
end
end
