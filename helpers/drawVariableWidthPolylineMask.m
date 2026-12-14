function mask = drawVariableWidthPolylineMask(mask, xy, rVals)
%DRAWVARIABLEWIDTHPOLYLINEMASK Rasterize a variable-width polyline.

n = size(xy,1);
if n == 0
    return
end

if n == 1
    mask = stampDisk(mask, xy(1,1), xy(1,2), rVals(1));
    return
end

for k = 1:(n-1)
    p1 = xy(k,:);
    p2 = xy(k+1,:);

    r1 = rVals(k);
    r2 = rVals(k+1);

    segLen = hypot(p2(1)-p1(1), p2(2)-p1(2));
    nSamp = max(2, ceil(segLen));

    xs = linspace(p1(1), p2(1), nSamp);
    ys = linspace(p1(2), p2(2), nSamp);
    rs = linspace(r1, r2, nSamp);

    for i = 1:nSamp
        mask = stampDisk(mask, xs(i), ys(i), rs(i));
    end
end
end