function [startNodeId, endNodeId] = getSectionTerminalNodeIds(sec, nodes)
%GETSECTIONTERMINALNODEIDS Assign skeleton graph nodes to section start/end.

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

nodeXY = zeros(numel(nodeIds), 2);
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

for k = 1:numel(idxEndOrder)
    cand = nodeIds(idxEndOrder(k));
    if cand ~= startNodeId
        endNodeId = cand;
        return
    end
end

endNodeId = nodeIds(idxEndOrder(1));
end