function pixOrdered = traceLoopComponent(compMask)
%TRACELOOPCOMPONENT Trace an ordered loop in an 8-connected component.

[H, W] = size(compMask);
pix = find(compMask);

startPix = pix(1);
[r0, c0] = ind2sub([H W], startPix);
nbrs = getPixelNeighbors(compMask, r0, c0);
nbrPix = sub2ind([H W], nbrs(:,1), nbrs(:,2));

pixOrdered = startPix;
prevPix = NaN;
currPix = startPix;
nextPix = nbrPix(1);

while true
    pixOrdered(end+1,1) = nextPix; %#ok<AGROW>
    prevPix = currPix;
    currPix = nextPix;

    if currPix == startPix
        break
    end

    [r, c] = ind2sub([H W], currPix);
    nbrs = getPixelNeighbors(compMask, r, c);
    nbrPix = sub2ind([H W], nbrs(:,1), nbrs(:,2));

    if ~isnan(prevPix)
        nbrPix = nbrPix(nbrPix ~= prevPix);
    end

    if isempty(nbrPix)
        break
    end

    nextPix = nbrPix(1);
end

if numel(pixOrdered) >= 2 && pixOrdered(end) == pixOrdered(1)
    pixOrdered(end) = [];
end

end