function runs = logicalRuns(mask)
%LOGICALRUNS Return [start end] rows for contiguous true runs in a logical vector.

mask = mask(:);

if isempty(mask)
    runs = zeros(0,2);
    return
end

d = diff([false; mask; false]);
iStart = find(d == 1);
iEnd = find(d == -1) - 1;

runs = [iStart iEnd];
end