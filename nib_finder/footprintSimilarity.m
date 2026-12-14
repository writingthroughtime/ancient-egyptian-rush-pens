function [sim, dist] = footprintSimilarity(X, Y, scales)
%FOOTPRINTSIMILARITY Similarity of nib footprints over aspect, width dispersion and angle uncertainty.
%   [sim, dist] = footprintSimilarity(X, Y, scales)
%   X (nX x 3) and Y (nY x 3) hold one footprint per row as the three features
%   [aspect, widthDispersion, alphaCi95Deg]; scales (1 x 3) is the spread of
%   each feature in the ancient population (the reference the pens are
%   measured against). dist (nX x nY) is the standardised Euclidean distance,
%   every feature difference divided by its scale, so one unit is one spread
%   of the ancient data. sim = exp(-dist^2 / 2): 1 identical, 0.61 one scale
%   unit off in a single feature, near 0 far away. The angle itself is not a
%   feature: it depends on how the pen was held, not on the pen.

dist = zeros(size(X, 1), size(Y, 1));
for j = 1:3
    dist = dist + ((X(:, j) - Y(:, j).') / scales(j)).^2;
end
dist = sqrt(dist);
sim  = exp(-dist.^2 / 2);
end
