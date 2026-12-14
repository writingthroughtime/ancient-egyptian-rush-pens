function xySmooth = smoothOpenCurve(xy, sigma, isLoop)
%SMOOTHOPENCURVE Smooth a polyline with Gaussian filtering.
%
% xySmooth = smoothOpenCurve(xy, sigma, isLoop)
%
% Open curves are reflection-padded; loops are circularly padded. Both are
% robust to curves shorter than the kernel half-width: an open curve can only
% reflect as many points as it has, so the result is indexed by the padding
% actually applied (not the nominal k), and a loop wraps around as many times
% as needed.

if nargin < 3
    isLoop = false;
end

n = size(xy,1);

if n <= 2 || sigma <= 0
    xySmooth = xy;
    return
end

k = ceil(3*sigma);
x = -k:k;
g = exp(-(x.^2) / (2*sigma^2));
g = g / sum(g);

if isLoop
    % circular padding by exactly k on each side (wraps for short loops)
    idxL = mod((-k:-1), n) + 1;          % the last k points, wrapping
    idxR = mod((0:k-1),     n) + 1;
    xPad = [xy(idxL,1); xy(:,1); xy(idxR,1)];
    yPad = [xy(idxL,2); xy(:,2); xy(idxR,2)];
    padL = k;
else
    % reflection padding, limited by how many points exist to reflect
    iL = min(k+1, n);
    iR = max(1, n-k);
    xPad = [flipud(xy(2:iL,1)); xy(:,1); flipud(xy(iR:n-1,1))];
    yPad = [flipud(xy(2:iL,2)); xy(:,2); flipud(xy(iR:n-1,2))];
    padL = iL - 1;                       % points actually added on the left
end

xs = conv(xPad, g, 'same');
ys = conv(yPad, g, 'same');

xySmooth = [xs(padL+1:padL+n), ys(padL+1:padL+n)];
end
