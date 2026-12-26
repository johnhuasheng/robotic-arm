function supp_run_numeric()
root=fileparts(mfilename('fullpath'));cd(root);addpath(root);
f=fopen('LOG.md','a','n','UTF-8');fprintf(f,'\nSupplement numeric actual run %s: ID -> cloned model -> six gain scan -> three PID cases.\n',char(datetime('now')));fclose(f);
try
 supp_inverse_dynamics();supp_build_model();supp_experiments('scan');supp_experiments('pid');
catch e
 f=fopen('supp_numeric_failure.txt','w','n','UTF-8');fprintf(f,'%s\n',getReport(e,'extended','hyperlinks','off'));fclose(f);
 f=fopen('LOG.md','a','n','UTF-8');fprintf(f,'Supplement stopped on error:\n%s\n',getReport(e,'extended','hyperlinks','off'));fclose(f);rethrow(e);
end
end
