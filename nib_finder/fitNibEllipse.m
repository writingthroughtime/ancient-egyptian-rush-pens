function nibFit = fitNibEllipse(offsets, binDeg, quantileLevel)
%FITNIBELLIPSE Fit an elliptical nib to a cloud of edge offsets.
%
% nibFit = fitNibEllipse(offsets, binDeg)
% nibFit = fitNibEllipse(offsets, binDeg, quantileLevel)
%
% quantileLevel (default 0.5) picks which quantile of the half-widths in
% each direction bin is fitted. The median is the typical ink track; a low
% quantile (0.1, 0.25) follows the thinnest consistent strokes, closer to
% the nib's contact under the least ink spread. The output field
% quantileLevel records the choice; rMedian holds that quantile per bin.
%
% A reed nib was cut by hand from an organic object, and the ink's surface
% tension rounds off whatever corners it had, so the ink-on-page profile is
% plausibly an ellipse even if the nib were nominally rectangular. The support
% function (half-width against normal direction beta) of an ellipse with
% semi-axes a, b at angle alpha is
%
%     h(beta) = sqrt( a^2 cos^2(beta - alpha) + b^2 sin^2(beta - alpha) ),
%
% so h^2 is linear in (a^2, b^2) for a fixed alpha. We grid alpha, solve a
% non-negative least-squares problem in h^2 at each step, then refine the best
% (alpha, a, b) with fminsearch on the residual in h itself. As with the
% rectangle fit, the data are the median half-width per direction bin,
% weighted by bin count, so outliers barely matter.
%
% Output struct nibFit (same fields as fitNibRectangle, so they compare):
%   alphaDeg     angle of the long axis, in [0, 180)
%   length       2a   thickness  2b   aspect  a/b
%   a, b         semi-axes
%   dirDeg, rMedian, rModel, n   the width function and the fit per bin
%   rmsResidual  count-weighted RMS residual in h (compare with the rectangle)

if nargin < 2 || isempty(binDeg), binDeg = 5; end
if nargin < 3 || isempty(quantileLevel), quantileLevel = 0.5; end

beta = mod(atan2(offsets(:,2), offsets(:,1)), 2*pi);
r    = hypot(offsets(:,1), offsets(:,2));

edgesRad = deg2rad(0:binDeg:360);
ctr      = edgesRad(1:end-1) + deg2rad(binDeg/2);
rMed     = nan(size(ctr));
nBin     = zeros(size(ctr));
for k = 1:numel(ctr)
    inBin   = beta >= edgesRad(k) & beta < edgesRad(k+1);
    nBin(k) = nnz(inBin);
    if nBin(k) > 0
        rMed(k) = binQuantile(r(inBin), quantileLevel);
    end
end
keep = nBin > 0;
ctr  = ctr(keep);  rMed = rMed(keep);  nBin = nBin(keep);
ctr  = ctr(:);     rMed = rMed(:);     nBin = nBin(:);
w    = sqrt(nBin);

% coarse: grid alpha, linear in (a^2, b^2)
bestSse = inf; bestP = [0 0 0];
for alphaDeg = 0:0.5:179.5
    a  = deg2rad(alphaDeg);
    A  = [cos(ctr - a).^2, sin(ctr - a).^2];
    pq = lsqnonneg(A .* w, (rMed.^2) .* w);
    hModel = sqrt(max(A * pq, 0));
    sse = sum(nBin .* (hModel - rMed).^2);
    if sse < bestSse
        bestSse = sse; bestP = [alphaDeg, sqrt(pq(1)), sqrt(pq(2))];
    end
end

% fine: refine (alpha, a, b) on the residual in h
residualInH = @(p) sum(nBin .* (sqrt(p(2)^2 * cos(ctr - deg2rad(p(1))).^2 ...
                                    + p(3)^2 * sin(ctr - deg2rad(p(1))).^2) - rMed).^2);
p = fminsearch(residualInH, bestP, optimset('Display', 'off', 'TolX', 1e-6, 'TolFun', 1e-9));

alphaDeg = p(1); a = abs(p(2)); b = abs(p(3));
if b > a
    [a, b]   = deal(b, a);
    alphaDeg = alphaDeg + 90;
end
alphaDeg = mod(alphaDeg, 180);
al = deg2rad(alphaDeg);

nibFit = struct();
nibFit.model       = "ellipse";
nibFit.alphaDeg    = alphaDeg;
nibFit.a           = a;
nibFit.b           = b;
nibFit.length      = 2*a;
nibFit.thickness   = 2*b;
nibFit.aspect      = a / max(b, eps);
nibFit.dirDeg      = rad2deg(ctr);
nibFit.rMedian     = rMed;
nibFit.rModel      = sqrt(a^2 * cos(ctr - al).^2 + b^2 * sin(ctr - al).^2);
nibFit.n           = nBin;
nibFit.rmsResidual = sqrt(residualInH(p) / sum(nBin));
nibFit.quantileLevel = quantileLevel;
end


function q = binQuantile(x, level)
% the level-quantile of x by interpolation of the sorted values (the median
% for level 0.5), with no toolbox
x = sort(x(:));
if numel(x) == 1 || level <= 0, q = x(1); return, end
if level >= 1, q = x(end); return, end
q = interp1(linspace(0, 1, numel(x)), x, level);
end
