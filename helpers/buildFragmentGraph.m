function fg = buildFragmentGraph(skg, scoreMax, minRunLen)
%BUILDFRAGMENTGRAPH Build fragment graph from scored skeleton graph.
%
% fg = buildFragmentGraph(skg, scoreMax, minRunLen)
%
% Key behavior:
%   - A fragment is a contiguous run of good points in one section.
%   - Fragments are linked within a section in order.
%   - The FIRST fragment in a section is attached to that section's start node.
%   - The LAST fragment in a section is attached to that section's end node.
%   - Fragments from different sections are linked through common connector nodes.

if nargin < 3
    minRunLen = 4;
end

nSections = numel(skg.sections);

fragments = struct([]);
endNodes = struct([]);
edges = struct([]);
sectionFragmentIds = cell(nSections,1);

fragId = 0;
endNodeId = 0;
edgeId = 0;

%% Copy connector-node info explicitly for debugging

connectorNodes = struct([]);
for iNode = 1:numel(skg.nodes)
    connectorNodes(iNode).id = skg.nodes(iNode).id;
    connectorNodes(iNode).xy = skg.nodes(iNode).xy;
    connectorNodes(iNode).type = skg.nodes(iNode).type;
    connectorNodes(iNode).sectionIds = skg.nodes(iNode).sectionIds;
end

%% Build fragments section by section

for iSec = 1:nSections
    sec = skg.sections(iSec);
    nPts = size(sec.xySmooth, 1);

    goodMask = getSectionGoodMask(sec, scoreMax);
    runs = logicalRuns(goodMask);

    if isempty(runs)
        sectionFragmentIds{iSec} = [];
        continue
    end

    % Filter short runs
    keepRun = (runs(:,2) - runs(:,1) + 1) >= minRunLen;
    runs = runs(keepRun,:);

    if isempty(runs)
        sectionFragmentIds{iSec} = [];
        continue
    end

    % Determine section terminal connector nodes
    [startNodeId, endNodeIdSection] = assignSectionTerminalNodes(sec, skg.nodes);

    fragIdsThisSection = zeros(size(runs,1),1);

    for iRun = 1:size(runs,1)
        i1 = runs(iRun,1);
        i2 = runs(iRun,2);
        idx = i1:i2;

        fragId = fragId + 1;
        fragIdsThisSection(iRun) = fragId;

        fragments(fragId).id = fragId;
        fragments(fragId).sectionId = iSec;
        fragments(fragId).idxRange = [i1 i2];
        fragments(fragId).idx = idx(:);
        fragments(fragId).xy = sec.xy(idx,:);
        fragments(fragId).xySmooth = sec.xySmooth(idx,:);
        fragments(fragId).theta = sec.theta(idx);
        fragments(fragId).dVals = sec.dVals(idx);
        fragments(fragId).scorePair = sec.scorePair(idx);
        fragments(fragId).nPoints = numel(idx);

        % Placeholder: connector nodes assigned AFTER all runs are known
        fragments(fragId).connectorNodeIds = [NaN NaN];

        % Create endpoint graph nodes
        endNodeId = endNodeId + 1;
        endNodes(endNodeId).id = endNodeId;
        endNodes(endNodeId).fragmentId = fragId;
        endNodes(endNodeId).sectionId = iSec;
        endNodes(endNodeId).endType = 'start';
        endNodes(endNodeId).sectionIndex = i1;
        endNodes(endNodeId).xy = sec.xySmooth(i1,:);
        endNodes(endNodeId).theta = sec.theta(i1);
        endNodes(endNodeId).width = sec.dVals(i1);
        endNodes(endNodeId).connectorNodeId = NaN;
        startEndNodeId = endNodeId;

        endNodeId = endNodeId + 1;
        endNodes(endNodeId).id = endNodeId;
        endNodes(endNodeId).fragmentId = fragId;
        endNodes(endNodeId).sectionId = iSec;
        endNodes(endNodeId).endType = 'end';
        endNodes(endNodeId).sectionIndex = i2;
        endNodes(endNodeId).xy = sec.xySmooth(i2,:);
        endNodes(endNodeId).theta = sec.theta(i2);
        endNodes(endNodeId).width = sec.dVals(i2);
        endNodes(endNodeId).connectorNodeId = NaN;
        endEndNodeId = endNodeId;

        fragments(fragId).endNodeIds = [startEndNodeId endEndNodeId];
    end

    % Store section fragments
    sectionFragmentIds{iSec} = fragIdsThisSection(:).';

    % IMPORTANT FIX:
    % Assign connector nodes to FIRST and LAST fragment in the section,
    % not only if the fragment literally touches the section endpoint.
    if ~isempty(fragIdsThisSection)
        firstFragId = fragIdsThisSection(1);
        lastFragId  = fragIdsThisSection(end);

        if isfinite(startNodeId)
            fragments(firstFragId).connectorNodeIds(1) = startNodeId;
            endNodes(fragments(firstFragId).endNodeIds(1)).connectorNodeId = startNodeId;
        end

        if isfinite(endNodeIdSection)
            fragments(lastFragId).connectorNodeIds(2) = endNodeIdSection;
            endNodes(fragments(lastFragId).endNodeIds(2)).connectorNodeId = endNodeIdSection;
        end
    end
end

%% Link adjacent fragments within each section

for iSec = 1:nSections
    fragIds = sectionFragmentIds{iSec};

    if numel(fragIds) < 2
        continue
    end

    starts = zeros(numel(fragIds),1);
    for k = 1:numel(fragIds)
        starts(k) = fragments(fragIds(k)).idxRange(1);
    end

    [~, order] = sort(starts, 'ascend');
    fragIds = fragIds(order);

    for k = 1:(numel(fragIds)-1)
        fA = fragments(fragIds(k));
        fB = fragments(fragIds(k+1));

        endA = fA.endNodeIds(2);   % end of earlier fragment
        endB = fB.endNodeIds(1);   % start of later fragment

        edgeId = edgeId + 1;
        edges(edgeId).id = edgeId;
        edges(edgeId).endNodeIds = [endA endB];
        edges(edgeId).type = 'within_section';
        edges(edgeId).sectionId = iSec;
        edges(edgeId).connectorNodeId = NaN;
    end
end

%% Link fragment endpoints across sections through common connector nodes

if ~isempty(endNodes)
    connectorIds = [endNodes.connectorNodeId];
    connectorIds = unique(connectorIds(isfinite(connectorIds)));

    for iConn = 1:numel(connectorIds)
        nodeId = connectorIds(iConn);

        idxEnds = find([endNodes.connectorNodeId] == nodeId);

        if numel(idxEnds) < 2
            continue
        end

        for a = 1:(numel(idxEnds)-1)
            for b = (a+1):numel(idxEnds)
                ea = idxEnds(a);
                eb = idxEnds(b);

                % skip same fragment
                if endNodes(ea).fragmentId == endNodes(eb).fragmentId
                    continue
                end

                edgeId = edgeId + 1;
                edges(edgeId).id = edgeId;
                edges(edgeId).endNodeIds = [ea eb];
                edges(edgeId).type = 'through_node';
                edges(edgeId).sectionId = NaN;
                edges(edgeId).connectorNodeId = nodeId;
            end
        end
    end
end

%% Pack output

fg = struct;
fg.fragments = fragments;
fg.endNodes = endNodes;
fg.edges = edges;
fg.connectorNodes = connectorNodes;
fg.sectionFragmentIds = sectionFragmentIds;
fg.scoreMax = scoreMax;
fg.minRunLen = minRunLen;
fg.images = skg.images;

end

function goodMask = getSectionGoodMask(sec, scoreMax)

if isfield(sec, 'isValid') && ~isempty(sec.isValid)
    goodMask = logical(sec.isValid(:));
    return
end

if isfield(sec, 'isGood')
    goodMask = logical(sec.isGood(:));
elseif isfield(sec, 'support')
    goodMask = false(numel(sec.support),1);
    for i = 1:numel(sec.support)
        goodMask(i) = sec.support(i).isGood;
    end
else
    goodMask = isfinite(sec.scorePair(:));
end

goodMask = goodMask & isfinite(sec.scorePair(:)) & (sec.scorePair(:) < scoreMax);
end

function [startNodeId, endNodeId] = assignSectionTerminalNodes(sec, nodes)

startNodeId = NaN;
endNodeId = NaN;

if ~isfield(sec, 'nodeIds') || isempty(sec.nodeIds)
    return
end

nodeIds = sec.nodeIds(:).';
nodeIds = nodeIds(isfinite(nodeIds));

if isempty(nodeIds)
    return
end

pStart = sec.xySmooth(1,:);
pEnd = sec.xySmooth(end,:);

nodeXY = zeros(numel(nodeIds),2);
for k = 1:numel(nodeIds)
    nodeXY(k,:) = nodes(nodeIds(k)).xy;
end

dStart = hypot(nodeXY(:,1) - pStart(1), nodeXY(:,2) - pStart(2));
dEnd   = hypot(nodeXY(:,1) - pEnd(1),   nodeXY(:,2) - pEnd(2));

if numel(nodeIds) == 1
    if dStart <= dEnd
        startNodeId = nodeIds(1);
    else
        endNodeId = nodeIds(1);
    end
    return
end

[~, idxStartOrder] = sort(dStart, 'ascend');
[~, idxEndOrder] = sort(dEnd, 'ascend');

startNodeId = nodeIds(idxStartOrder(1));

endAssigned = false;
for k = 1:numel(idxEndOrder)
    cand = nodeIds(idxEndOrder(k));
    if cand ~= startNodeId
        endNodeId = cand;
        endAssigned = true;
        break
    end
end

if ~endAssigned
    endNodeId = nodeIds(idxEndOrder(1));
end

end