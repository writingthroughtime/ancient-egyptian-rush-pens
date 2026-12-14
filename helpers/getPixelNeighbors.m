function nbrs = getPixelNeighbors(BW, r, c)
%GETPIXELNEIGHBORS Return 8-neighbors of a pixel that are true in BW.

[H, W] = size(BW);

offs = [-1 -1; 0 -1; 1 -1; -1 0; 1 0; -1 1; 0 1; 1 1];
nbrs = zeros(0,2);

for k = 1:8
    rr = r + offs(k,2);
    cc = c + offs(k,1);

    if rr >= 1 && rr <= H && cc >= 1 && cc <= W && BW(rr,cc)
        nbrs(end+1,:) = [rr cc]; %#ok<AGROW>
    end
end

end