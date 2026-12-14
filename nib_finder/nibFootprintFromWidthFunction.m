function nibShape = nibFootprintFromWidthFunction(offsets, binDeg)
%NIBFOOTPRINTFROMWIDTHFUNCTION Reconstruct the nib as pressed once onto the page.
%
% nibShape = nibFootprintFromWidthFunction(offsets, binDeg)
%
% The edge offsets give the nib's SUPPORT function: h(beta) is the half-width
% measured along a stroke normal that points in direction beta. Drawn as a
% radius, that is the figure-8 "shadow" of the nib, not the nib. The nib itself
% is the region enclosed by all of its support lines,
%
%     footprint = { x : x . n(beta) <= h(beta)  for every direction beta },
%
% and each edge point maps back onto the nib outline at
%
%     x = h(beta) n(beta) + h'(beta) t(beta),     t perpendicular to n,
%
% which is the very point of the nib that traced that edge. Both are computed
% here with NO assumption about the nib's shape.
%
% Fine direction bins matter: the width function has a sharp cusp at its
% minimum, and coarse bins overestimate the thin axis. Default is 1 degree;
% with fewer points, widen it so each bin still holds enough for a median.
%
% Output struct nibShape
%   footprint   closed polygon (M x 2) of the measured nib
%   mapped      N x 2, every edge point moved onto the nib outline
%   dirDeg, h   the width function on a fine grid (0.5 deg)
%   length      full extent along the nib's long axis  (= max over beta of h(b)+h(b+pi))
%   thickness   full extent across it                    (= min of the same)
%   axisDeg     direction of the long axis, in [0, 180)

if nargin < 2 || isempty(binDeg), binDeg = 1; end

beta = mod(atan2(offsets(:,2), offsets(:,1)), 2*pi);
r    = hypot(offsets(:,1), offsets(:,2));

% median width function per direction bin
edgesRad = deg2rad(0:binDeg:360);
ctr      = edgesRad(1:end-1) + deg2rad(binDeg/2);
h        = nan(size(ctr));
for b = 1:numel(ctr)
    inBin = beta >= edgesRad(b) & beta < edgesRad(b+1);
    if any(inBin)
        h(b) = median(r(inBin));
    end
end
ok = isfinite(h);
if nnz(ok) < 8
    error('nibFootprintFromWidthFunction:tooSparse', 'Too few directions with data.');
end

% periodic linear interpolation onto a fine grid; NO smoothing, to keep the cusp
fine  = deg2rad(0:0.5:359.5);
c3    = [ctr(ok) - 2*pi, ctr(ok), ctr(ok) + 2*pi];
h3    = [h(ok),          h(ok),   h(ok)];
hFine = interp1(c3, h3, fine, 'linear');

% derivative of the width function (circular central difference)
dth   = fine(2) - fine(1);
hPrim = (circshift(hFine, -1) - circshift(hFine, 1)) / (2*dth);

% the footprint: intersection of every support half-plane
R = 1.1 * max(hFine);
g = linspace(-R, R, 401);
[GX, GY] = meshgrid(g, g);
inside = true(size(GX));
for k = 1:numel(fine)
    inside = inside & (GX*cos(fine(k)) + GY*sin(fine(k)) <= hFine(k));
end
pts       = [GX(inside), GY(inside)];
K         = convhull(pts(:,1), pts(:,2));
footprint = pts(K, :);

% every edge point mapped back onto the nib outline
hPrimAt = interp1([fine - 2*pi, fine, fine + 2*pi], [hPrim, hPrim, hPrim], beta, 'linear');
mapped  = [r.*cos(beta) - hPrimAt.*sin(beta), r.*sin(beta) + hPrimAt.*cos(beta)];

% extents: the nib's full width in direction beta is h(beta) + h(beta+pi)
half     = numel(fine) / 2;
widthFn  = hFine + circshift(hFine, -half);
[lenMax, iMax] = max(widthFn);
thick    = min(widthFn);

nibShape = struct();
nibShape.dirDeg    = rad2deg(fine(:));
nibShape.h         = hFine(:);
nibShape.hPrime    = hPrim(:);
nibShape.footprint = footprint;
nibShape.mapped    = mapped;
nibShape.length    = lenMax;
nibShape.thickness = thick;
nibShape.axisDeg   = mod(rad2deg(fine(iMax)), 180);
nibShape.binDeg    = binDeg;
end
