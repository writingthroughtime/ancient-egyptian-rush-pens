function xySmooth = smoothClosedCurve(xy, sigma)
%SMOOTHCLOSEDCURVE Gaussian smoothing of a closed polyline.
%   The curve is padded circularly by k points on each side. The padding
%   wraps with mod, so a boundary shorter than k points (a tiny hole, for
%   instance) is handled by going round it more than once.

n = size(xy,1);

if n <= 2 || sigma <= 0
    xySmooth = xy;
    return
end

k = ceil(3*sigma);
x = -k:k;
g = exp(-(x.^2)/(2*sigma^2));
g = g / sum(g);

idxLeft  = mod((-k:-1), n) + 1;      % the k points before the start, wrapping
idxRight = mod((0:k-1),  n) + 1;     % the k points after the end, wrapping

xPad = [xy(idxLeft,1); xy(:,1); xy(idxRight,1)];
yPad = [xy(idxLeft,2); xy(:,2); xy(idxRight,2)];

xs = conv(xPad, g, 'same');
ys = conv(yPad, g, 'same');

xySmooth = [xs(k+1:k+n), ys(k+1:k+n)];
end
