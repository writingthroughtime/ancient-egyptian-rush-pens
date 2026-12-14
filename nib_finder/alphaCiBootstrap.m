function ci = alphaCiBootstrap(offsets, binDeg, nDraws, maxPoints)
%ALPHACIBOOTSTRAP Angle uncertainty of a nib ellipse: 95 % half-width by bootstrap.
%   ci = alphaCiBootstrap(offsets) resamples the edge-offset cloud (n x 2,
%   normalized offsets as the Nib Finder stores them) with replacement within
%   each direction bin, so every draw keeps the directional coverage of the
%   page, refits the ellipse (fitNibEllipse) to each draw, and returns 1.96
%   times the axial circular sd of the refitted angles, in degrees. A well-cut
%   nib with a clean cloud pins its angle down, a round or ragged nib leaves
%   it loose. NaN when the cloud has fewer than 500 points.
%
%   ci = alphaCiBootstrap(offsets, binDeg, nDraws, maxPoints)
%   binDeg direction bin width (default 5, the Nib Finder's), nDraws number
%   of bootstrap draws (default 200), maxPoints: larger clouds are thinned to
%   this many evenly spaced points first (default 20000, the size of the Nib
%   Finder's offsetsSample, so pens and texts are treated alike). The random
%   stream is seeded so that reruns give the same value.

if nargin < 2 || isempty(binDeg),    binDeg    = 5;     end
if nargin < 3 || isempty(nDraws),    nDraws    = 200;   end
if nargin < 4 || isempty(maxPoints), maxPoints = 20000; end

ci = NaN;
if size(offsets, 1) < 500, return, end
if size(offsets, 1) > maxPoints
    offsets = offsets(round(linspace(1, size(offsets, 1), maxPoints)), :);
end
beta  = mod(atan2(offsets(:,2), offsets(:,1)), 2*pi);
binId = min(floor(beta / deg2rad(binDeg)) + 1, round(360 / binDeg));
[~, ~, grp] = unique(binId);
members = accumarray(grp, (1:numel(grp))', [], @(v) {v});
rng(1, 'twister');
alphas = nan(nDraws, 1);
for d = 1:nDraws
    idx = cell(numel(members), 1);
    for g = 1:numel(members)
        m = members{g};
        idx{g} = m(randi(numel(m), numel(m), 1));
    end
    idx = vertcat(idx{:});
    f = fitNibEllipse(offsets(idx, :), binDeg);
    alphas(d) = f.alphaDeg;
end
% axial circular sd on the doubled angles
C = mean(cosd(2 * alphas)); S = mean(sind(2 * alphas));
Rbar = hypot(C, S);
ci = 1.96 * rad2deg(sqrt(-2 * log(max(Rbar, eps)))) / 2;
end
