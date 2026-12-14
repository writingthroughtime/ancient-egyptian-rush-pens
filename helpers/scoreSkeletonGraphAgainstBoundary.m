function skg = scoreSkeletonGraphAgainstBoundary(skg, e, thetaEdge, d, params)
%SCORESKELETONGRAPHAGAINSTBOUNDARY Score all skeleton-section points against boundary.
%
% skg = scoreSkeletonGraphAgainstBoundary(skg, e, thetaEdge, d, params)
%
% Inputs
%   skg        skeleton graph struct from buildSkeletonGraph
%   e          Nx2 boundary coordinates [x y]
%   thetaEdge  Nx1 boundary tangent angles
%   d          distance transform image
%   params     scoring parameter struct
%
% Output
%   skg        updated skeleton graph with per-point support fields in
%              skg.sections(iSec).support and skg.sections(iSec).scorePair

for iSec = 1:numel(skg.sections)
    xy = skg.sections(iSec).xySmooth;
    thetaSkel = skg.sections(iSec).theta;

    nPts = size(xy,1);

    support = repmat(emptySupportStruct(), nPts, 1);
    scorePair = nan(nPts,1);
    isGood = false(nPts,1);

    for iPt = 1:nPts
        p = xy(iPt,:);
        th = thetaSkel(iPt);

        % Local radius from distance transform at nearest pixel
        col = round(p(1));
        row = round(p(2));

        if row < 1 || row > size(d,1) || col < 1 || col > size(d,2)
            continue
        end

        r = d(row, col);

        spt = scoreSkeletonPointAgainstBoundary(p, th, r, e, thetaEdge, params);

        support(iPt) = spt;
        scorePair(iPt) = spt.scorePair;
		isGood(iPt) = spt.isGood;
    end

    skg.sections(iSec).support = support;
    skg.sections(iSec).scorePair = scorePair;
    skg.sections(iSec).isGood = isGood;
end

end

function s = emptySupportStruct()

emptySide = struct( ...
    'idxEdge', NaN, ...
    'xy', [NaN NaN], ...
    'score', NaN, ...
    'dRadius', NaN, ...
    'dNormal', NaN, ...
    'dTangent', NaN, ...
    'distance', NaN);

s = struct( ...
    'p', [NaN NaN], ...
    'thetaSkel', NaN, ...
    'r', NaN, ...
    'hasLeft', false, ...
    'hasRight', false, ...
    'left', emptySide, ...
    'right', emptySide, ...
    'scorePair', NaN, ...
    'isGood', false);

end