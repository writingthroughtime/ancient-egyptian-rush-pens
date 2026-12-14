function skg = buildSkeletonGraph(BWskel, d, params)
%BUILDSKELETONGRAPH Build a graph of skeleton sections and nodes.
%
% skg = buildSkeletonGraph(BWskel, d, params)
%
% Inputs
%   BWskel   logical skeleton image
%   d        distance transform image, same size as BWskel
%   params   struct with fields:
%              .sectionSmoothSigma
%              .sectionHalfWindow
%              .minSectionLength
%              .branchDilateRadius
%
% Output
%   skg      struct with fields:
%              .sections
%              .nodes
%              .links
%              .images
%              .params

if nargin < 3
    params = struct;
end

if ~isfield(params, 'sectionSmoothSigma'); params.sectionSmoothSigma = 2; end
if ~isfield(params, 'sectionHalfWindow'); params.sectionHalfWindow = 8; end
if ~isfield(params, 'minSectionLength'); params.minSectionLength = 3; end
if ~isfield(params, 'branchDilateRadius'); params.branchDilateRadius = 1; end

BWskel = logical(BWskel);
[H, W] = size(BWskel);

%% Find node pixels using built-ins

branchMask0 = bwmorph(BWskel, 'branchpoints');
endMask = bwmorph(BWskel, 'endpoints');

if params.branchDilateRadius > 0
    se = strel('disk', params.branchDilateRadius, 0);
    branchMask = imdilate(branchMask0, se) & BWskel;
else
    branchMask = branchMask0;
end

% Merge branch clusters into one node each
CCb = bwconncomp(branchMask, 8);

nodes = struct([]);
nodeLabel = zeros(H, W);
nodeId = 0;

for i = 1:CCb.NumObjects
    pix = CCb.PixelIdxList{i};
    if isempty(pix)
        continue
    end

    nodeId = nodeId + 1;

    [r, c] = ind2sub([H W], pix);
    xyAll = [c, r];
    xy = mean(xyAll, 1);

    nodes(nodeId).id = nodeId;
    nodes(nodeId).type = 'branch';
    nodes(nodeId).pixelIdxList = pix(:);
    nodes(nodeId).xy = xy;
    nodes(nodeId).sectionIds = [];
    nodes(nodeId).degree = NaN;

    nodeLabel(pix) = nodeId;
end

% Endpoints that are not already absorbed into a branch node
endPix = find(endMask & nodeLabel == 0);

for i = 1:numel(endPix)
    pix = endPix(i);

    nodeId = nodeId + 1;

    [r, c] = ind2sub([H W], pix);
    xy = [c, r];

    nodes(nodeId).id = nodeId;
    nodes(nodeId).type = 'end';
    nodes(nodeId).pixelIdxList = pix;
    nodes(nodeId).xy = xy;
    nodes(nodeId).sectionIds = [];
    nodes(nodeId).degree = NaN;

    nodeLabel(pix) = nodeId;
end

nodeMask = nodeLabel > 0;

%% Remove nodes to get section components

BWsec = BWskel & ~nodeMask;
CCs = bwconncomp(BWsec, 8);

sections = struct([]);
secId = 0;

for iComp = 1:CCs.NumObjects
    pix = CCs.PixelIdxList{iComp};

    if numel(pix) < params.minSectionLength
        continue
    end

    compMask = false(H, W);
    compMask(pix) = true;

    % Find adjacent nodes
    dil = imdilate(compMask, strel('square', 3));
    touchedNodeIds = unique(nodeLabel(dil & nodeMask));
    touchedNodeIds(touchedNodeIds == 0) = [];

    % Order pixels in this section
    [pixOrdered, isLoop] = orderSectionPixels(compMask, touchedNodeIds, nodeLabel);

    [r, c] = ind2sub([H W], pixOrdered);
    xy = [c, r];

    xySmooth = smoothOpenCurve(xy, params.sectionSmoothSigma, isLoop);
    theta = localSectionAngle(xySmooth, params.sectionHalfWindow, isLoop);

    dVals = d(pixOrdered);

    secId = secId + 1;

    sections(secId).id = secId;
    sections(secId).pixelIdx = pixOrdered(:);
    sections(secId).xy = xy;
    sections(secId).xySmooth = xySmooth;
    sections(secId).theta = theta;
    sections(secId).dVals = dVals(:);
    sections(secId).nodeIds = touchedNodeIds(:).';
    sections(secId).isLoop = isLoop;
    sections(secId).nPixels = numel(pixOrdered);
    sections(secId).arcLength = curveArcLength(xySmooth);
    sections(secId).type = classifySectionType(touchedNodeIds, isLoop);

    for j = 1:numel(touchedNodeIds)
        nid = touchedNodeIds(j);
        nodes(nid).sectionIds(end+1) = secId;
    end
end

%% Fill node degree and build link table

for iNode = 1:numel(nodes)
    nodes(iNode).sectionIds = unique(nodes(iNode).sectionIds);
    nodes(iNode).degree = numel(nodes(iNode).sectionIds);
end

links = struct([]);
kLink = 0;

for iSec = 1:numel(sections)
    nodeIds = sections(iSec).nodeIds;

    if isempty(nodeIds)
        continue
    end

    if numel(nodeIds) == 1
        kLink = kLink + 1;
        links(kLink).sectionId = iSec;
        links(kLink).nodeIds = nodeIds;
    else
        kLink = kLink + 1;
        links(kLink).sectionId = iSec;
        links(kLink).nodeIds = nodeIds(1:min(2,numel(nodeIds)));
    end
end

%% Pack output object

skg = struct;
skg.sections = sections;
skg.nodes = nodes;
skg.links = links;

skg.images = struct;
skg.images.skel = BWskel;
skg.images.nodeMask = nodeMask;
skg.images.branchMask = branchMask;
skg.images.endMask = endMask;
skg.images.sectionMask = BWsec;
skg.images.nodeLabel = nodeLabel;
skg.images.distance = d;

skg.params = params;

end

function out = classifySectionType(nodeIds, isLoop)
if isLoop
    out = 'loop';
elseif isempty(nodeIds)
    out = 'isolated';
elseif numel(nodeIds) == 1
    out = 'spur';
elseif numel(nodeIds) == 2
    out = 'link';
else
    out = 'multi';
end
end

function L = curveArcLength(xy)
if size(xy,1) < 2
    L = 0;
    return
end
ds = sqrt(sum(diff(xy,1,1).^2, 2));
L = sum(ds);
end