function support = scoreSkeletonPointAgainstBoundary(p, thetaSkel, r, e, thetaEdge, params)
%SCORESKELETONPOINTAGAINSTBOUNDARY Score one skeleton point against boundary.

support = struct;
support.p = p;
support.thetaSkel = thetaSkel;
support.r = r;
support.hasLeft = false;
support.hasRight = false;
support.left = emptySideStruct();
support.right = emptySideStruct();
support.scorePair = NaN;
support.isGood = false;

if ~isfinite(r) || r <= 0
    return
end

nLeft = [-sin(thetaSkel),  cos(thetaSkel)];
nRight = -nLeft;

V = e - p;
dist = hypot(V(:,1), V(:,2));

rTol = max(params.radiusTolMin, params.radiusTolFrac * r);
keep = abs(dist - r) <= rTol & dist > 0;

if ~any(keep)
    return
end

idxKeep = find(keep);
Vkeep = V(idxKeep,:);
distKeep = dist(idxKeep);
thetaEdgeKeep = thetaEdge(idxKeep);

sideVal = Vkeep * nLeft.';
idxLeftLocal = find(sideVal > 0);
idxRightLocal = find(sideVal < 0);

if ~isempty(idxLeftLocal)
    support.left = scoreOneSide( ...
        p, thetaSkel, r, nLeft, e, ...
        idxKeep(idxLeftLocal), Vkeep(idxLeftLocal,:), distKeep(idxLeftLocal), ...
        thetaEdgeKeep(idxLeftLocal), params);
    support.hasLeft = isfinite(support.left.score);
end

if ~isempty(idxRightLocal)
    support.right = scoreOneSide( ...
        p, thetaSkel, r, nRight, e, ...
        idxKeep(idxRightLocal), Vkeep(idxRightLocal,:), distKeep(idxRightLocal), ...
        thetaEdgeKeep(idxRightLocal), params);
    support.hasRight = isfinite(support.right.score);
end

if params.requireBothSides
    if support.hasLeft && support.hasRight
        support.scorePair = support.left.score + support.right.score;
        support.isGood = true;
    else
    	support.scorePair = NaN;
    	support.isGood = false;
	end
else
    if support.hasLeft && support.hasRight
        support.scorePair = support.left.score + support.right.score;
        support.isGood = true;
    elseif support.hasLeft
        support.scorePair = support.left.score;
        support.isGood = true;
    elseif support.hasRight
        support.scorePair = support.right.score;
        support.isGood = true;
    end
end

end

function out = scoreOneSide(p, thetaSkel, r, nSide, e, idxEdge, V, dist, thetaEdge, params)

phi = atan2(V(:,2), V(:,1));
thetaNormal = atan2(nSide(2), nSide(1));

dRadius = abs(dist - r) ./ max(r, 1);
dNormal = abs(wrapToPiLocal(phi - thetaNormal));
dTangent = lineAngleDifference(thetaEdge, thetaSkel);

keep = true(size(dRadius));

if isfield(params, 'maxNormalErr') && ~isempty(params.maxNormalErr)
    keep = keep & (dNormal <= params.maxNormalErr);
end

if isfield(params, 'maxTangentErr') && ~isempty(params.maxTangentErr)
    keep = keep & (dTangent <= params.maxTangentErr);
end

if ~any(keep)
    out = emptySideStruct();
    return
end

idxEdge = idxEdge(keep);
dist = dist(keep);
dRadius = dRadius(keep);
dNormal = dNormal(keep);
dTangent = dTangent(keep);

score = ...
    params.wRadius * dRadius + ...
    params.wNormal * dNormal + ...
    params.wTangent * dTangent;

[bestScore, kBest] = min(score);

out = struct;
out.idxEdge = idxEdge(kBest);
out.xy = e(idxEdge(kBest), :);
out.score = bestScore;
out.dRadius = dRadius(kBest);
out.dNormal = dNormal(kBest);
out.dTangent = dTangent(kBest);
out.distance = dist(kBest);

end

function s = emptySideStruct()

s = struct( ...
    'idxEdge', NaN, ...
    'xy', [NaN NaN], ...
    'score', NaN, ...
    'dRadius', NaN, ...
    'dNormal', NaN, ...
    'dTangent', NaN, ...
    'distance', NaN);

end