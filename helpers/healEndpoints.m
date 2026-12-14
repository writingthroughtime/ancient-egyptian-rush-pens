function skg = healEndpoints(skg, fg)
%HEALENDPOINTS Extend valid runs to true skeleton endpoints.
%
% For each section:
%   - if the section begins at a true skeleton endpoint, extend validity
%     from the first valid fragment back to section index 1
%   - if the section ends at a true skeleton endpoint, extend validity
%     from the last valid fragment forward to the last section index

for iSec = 1:numel(skg.sections)
    sec = skg.sections(iSec);

    if ~isfield(sec, 'isValid') || isempty(sec.isValid)
        continue
    end

    fragIds = fg.sectionFragmentIds{iSec};
    if isempty(fragIds)
        continue
    end

    % Sort fragments in section order
    fragStarts = zeros(numel(fragIds),1);
    for k = 1:numel(fragIds)
        fragStarts(k) = fg.fragments(fragIds(k)).idxRange(1);
    end
    [~, order] = sort(fragStarts, 'ascend');
    fragIds = fragIds(order);

    firstFrag = fg.fragments(fragIds(1));
    lastFrag  = fg.fragments(fragIds(end));

    [startNodeId, endNodeId] = getSectionTerminalNodeIds(sec, skg.nodes);

    % Heal toward section start if it is a true skeleton endpoint
    if isfinite(startNodeId) && strcmpi(skg.nodes(startNodeId).type, 'end')
        skg.sections(iSec).isValid(1:firstFrag.idxRange(1)) = true;
    end

    % Heal toward section end if it is a true skeleton endpoint
    if isfinite(endNodeId) && strcmpi(skg.nodes(endNodeId).type, 'end')
        skg.sections(iSec).isValid(lastFrag.idxRange(2):numel(sec.isValid)) = true;
    end
end
end