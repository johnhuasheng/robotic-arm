diary('matlab_probe.txt');
fprintf('MATLAB %s\n',version); disp(ver);
load_system('sm_lib'); load_system('nesl_utility');
blocks = {'sm_lib/Body Elements/File Solid','sm_lib/Joints/Revolute Joint', ...
 'sm_lib/Frames and Transforms/Rigid Transform','sm_lib/Utilities/Mechanism Configuration', ...
 'nesl_utility/Solver Configuration','nesl_utility/PS-Simulink Converter'};
for k=1:numel(blocks)
 fprintf('\nBLOCK %s\n',blocks{k});
 try
  p=get_param(blocks{k},'DialogParameters'); names=fieldnames(p);
  for j=1:numel(names)
   fprintf('%s = ',names{j}); disp(get_param(blocks{k},names{j}));
   if isfield(p.(names{j}),'Enum') && ~isempty(p.(names{j}).Enum), disp(p.(names{j}).Enum); end
  end
 catch e, disp(getReport(e,'extended','hyperlinks','off')); end
end
diary off;
