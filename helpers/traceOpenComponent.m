function pixOrdered = traceOpenComponent(compMask, startPix)
%TRACEOPENCOMPONENT Trace an ordered open pixel path in an 8-connected component.

[H, W] = size(compMask);

pixOrdered = startPix;
prevPix = NaN;
currPix = startPix;

while true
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

    pixOrdered(end+1,1) = nextPix; %#ok<AGROW>
    prevPix = currPix;
    currPix = nextPix;
end

end