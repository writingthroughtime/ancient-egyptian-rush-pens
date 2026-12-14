function skg = healMidpoints(skg, fg)
%HEALMIDPOINTS Fill gaps between consecutive valid fragments on a section.
%
% Since each section is already a non-branching skeleton segment, any gap
% between consecutive valid fragments on the same section is deterministically
% promoted to valid.

for iSec = 1:numel(skg.sections)
    sec = skg.sections(iSec);

    if ~isfield(sec, 'isValid') || isempty(sec.isValid)
        continue
    end

    fragIds = fg.sectionFragmentIds{iSec};
    if numel(fragIds) < 2
        continue
    end

    % Sort fragments in section order
    fragStarts = zeros(numel(fragIds),1);
    for k = 1:numel(fragIds)
        fragStarts(k) = fg.fragments(fragIds(k)).idxRange(1);
    end
    [~, order] = sort(fragStarts, 'ascend');
    fragIds = fragIds(order);

    for k = 1:(numel(fragIds)-1)
        f1 = fg.fragments(fragIds(k));
        f2 = fg.fragments(fragIds(k+1));

        i1 = f1.idxRange(2);
        i2 = f2.idxRange(1);

        if i2 >= i1
            skg.sections(iSec).isValid(i1:i2) = true;
        end
    end
end
end