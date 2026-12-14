function skg = initializeSectionValidity(skg, scoreMax)
%INITIALIZESECTIONVALIDITY Initialize per-section validity masks from score.

for iSec = 1:numel(skg.sections)
    sec = skg.sections(iSec);

    if isfield(sec, 'isGood')
        isScoredGood = logical(sec.isGood(:));
    elseif isfield(sec, 'support')
        isScoredGood = false(numel(sec.support), 1);
        for i = 1:numel(sec.support)
            isScoredGood(i) = sec.support(i).isGood;
        end
    else
        isScoredGood = isfinite(sec.scorePair(:));
    end

    isValid = isScoredGood & isfinite(sec.scorePair(:)) & (sec.scorePair(:) < scoreMax);

    skg.sections(iSec).isScoredGood = isScoredGood;
    skg.sections(iSec).isValid = isValid;
end
end