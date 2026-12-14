function nibShape = nibFootprintProjected(offsets, binDeg, quantileLevel)
%NIBFOOTPRINTPROJECTED The convex body whose support function is closest to the measured width function.
%
% nibShape = nibFootprintProjected(offsets, binDeg, quantileLevel)
%
% The measured width function h(beta) (one quantile of the half-widths per
% direction bin, the median by default) is not in general the support
% function of any convex body: noise and pixel-grid ripple put dips in it
% that no convex shape can follow. nibFootprintFromWidthFunction takes the
% body UNDER all of h (the intersection of half-planes), which is set by
% the lowest bins and is biased small. This function instead finds the
% valid support function g closest to h in count-weighted least squares:
%
%     minimise  sum_k n_k (g_k - h_k)^2
%     subject to  g_{k-1} + g_{k+1} - 2 g_k cos(dtheta) >= 0   for every k
%
% The constraint says every face of the polygon with outward normals at the
% bin directions and support values g has non-negative length, which is
% exactly convexity for such a polygon. Solved with Hildreth's method (dual
% coordinate ascent), no toolbox. The result passes through the middle of
% h rather than under its minima, so it is the shape-free estimate to set
% beside the ellipse fit.
%
% Output struct nibShape
%   footprint   closed polygon (M x 2), the fitted convex body
%   dirDeg, h   the measured width function on the bin grid
%   g           the fitted (valid) support function on the same grid
%   n           samples per bin
%   rmsResidual count-weighted rms of g - h
%   length      full extent along the long axis (max over beta of g(b) + g(b + pi))
%   thickness   full extent across it (min of the same)
%   axisDeg     direction of the long axis, in [0, 180)

if nargin < 2 || isempty(binDeg),        binDeg = 1;          end
if nargin < 3 || isempty(quantileLevel), quantileLevel = 0.5; end

beta = mod(atan2(offsets(:,2), offsets(:,1)), 2*pi);
r    = hypot(offsets(:,1), offsets(:,2));

%% The measured width function per bin

edgesRad = deg2rad(0:binDeg:360);
ctr      = edgesRad(1:end-1) + deg2rad(binDeg/2);
K        = numel(ctr);
h        = nan(K, 1);
n        = zeros(K, 1);
for k = 1:K
    inBin = beta >= edgesRad(k) & beta < edgesRad(k+1);
    n(k)  = nnz(inBin);
    if n(k) > 0
        x = sort(r(inBin));
        if numel(x) == 1, h(k) = x; else, h(k) = interp1(linspace(0, 1, numel(x)), x, quantileLevel); end
    end
end

% empty bins: periodic linear interpolation, weight zero
if any(~isfinite(h))
    ok  = isfinite(h);
    if nnz(ok) < 8, error('nibFootprintProjected:tooSparse', 'Too few directions with data.'); end
    c3  = [ctr(ok) - 2*pi, ctr(ok), ctr(ok) + 2*pi];
    h3  = [h(ok); h(ok); h(ok)];
    h(~ok) = interp1(c3, h3, ctr(~ok), 'linear');
end
w = max(n, 1e-3);                                   % weights, a token weight for empty bins

%% Hildreth's method for the constrained least squares
%
% Constraint i: a_i' g >= 0 with a_i having +1 at k-1 and k+1 and -2 cos(d)
% at k (indices wrap). KKT: g = h + W^-1 A' lambda with lambda >= 0. Cycle
% over the constraints, each time moving lambda_i to the value that makes
% its constraint tight (clipped at zero), until g stops changing.

d      = deg2rad(binDeg);
prev   = [K, 1:K-1];
next   = [2:K, 1];
cosd   = cos(d);
% a_i' W^-1 a_i for every i (same structure everywhere)
aWa    = 1 ./ w(prev) + 1 ./ w(next) + (2 * cosd)^2 ./ w;
lambda = zeros(K, 1);
g      = h;

for sweep = 1:2000
    gBefore = g;
    for i = 1:K
        violation = g(prev(i)) + g(next(i)) - 2 * cosd * g(i);          % a_i' g
        lambdaNew = max(0, lambda(i) - violation / aWa(i));
        delta     = lambdaNew - lambda(i);
        if delta ~= 0
            lambda(i)  = lambdaNew;
            g(prev(i)) = g(prev(i)) + delta / w(prev(i));
            g(next(i)) = g(next(i)) + delta / w(next(i));
            g(i)       = g(i)       - delta * 2 * cosd / w(i);
        end
    end
    if max(abs(g - gBefore)) < 1e-7 * max(abs(h)), break, end
end

%% The polygon: vertex between consecutive support lines

nx = cos(ctr(:)); ny = sin(ctr(:));
vx = zeros(K, 1); vy = zeros(K, 1);
for k = 1:K
    j   = next(k);
    M   = [nx(k), ny(k); nx(j), ny(j)];
    v   = M \ [g(k); g(j)];
    vx(k) = v(1); vy(k) = v(2);
end
footprint = [vx, vy; vx(1), vy(1)];

%% Extents

half    = round(K / 2);
widthFn = g + g([half+1:K, 1:half]);                 % g(beta) + g(beta + pi), K even assumed
[lenMax, iMax] = max(widthFn);

nibShape = struct();
nibShape.footprint     = footprint;
nibShape.dirDeg        = rad2deg(ctr(:));
nibShape.h             = h;
nibShape.g             = g;
nibShape.n             = n;
nibShape.rmsResidual   = sqrt(sum(n .* (g - h).^2) / max(sum(n), 1));
nibShape.length        = lenMax;
nibShape.thickness     = min(widthFn);
nibShape.axisDeg       = mod(rad2deg(ctr(iMax)), 180);
nibShape.binDeg        = binDeg;
nibShape.quantileLevel = quantileLevel;
end
