function mask = drawThickPolylineMask(mask, xy, radius)
%DRAWTHICKPOLYLINEMASK Rasterize a fixed-width polyline into a binary mask.

radius = max(0, radius);

if size(xy,1) == 1
    mask = stampDisk(mask, xy(1,1), xy(1,2), radius);
    return
end

for k = 1:(size(xy,1)-1)
    p1 = xy(k,:);
    p2 = xy(k+1,:);

    segLen = hypot(p2(1)-p1(1), p2(2)-p1(2));
    nSamp = max(2, ceil(segLen));

    xs = linspace(p1(1), p2(1), nSamp);
    ys = linspace(p1(2), p2(2), nSamp);

    for i = 1:nSamp
        mask = stampDisk(mask, xs(i), ys(i), radius);
    end
end
end