function [time,values]=timeseries_matrix(ts,channels)
% Normalize vector signals stored either N-by-C or C-by-1-by-N.
time=ts.Time(:);d=ts.Data;n=numel(time);
assert(numel(d)==n*channels,'Unexpected logged channel/sample count.');
if size(d,1)==n
 values=reshape(d,n,channels);
elseif size(d,ndims(d))==n
 values=reshape(d,channels,n)';
else
 error('Cannot identify time dimension in logged timeseries.');
end
end
