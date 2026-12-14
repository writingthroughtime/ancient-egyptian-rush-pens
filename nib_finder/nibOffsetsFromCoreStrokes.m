function nib = nibOffsetsFromCoreStrokes(coreStrokes)
%NIBOFFSETSFROMCORESTROKES Edge offsets at every core-stroke centre, page frame.
%
% nib = nibOffsetsFromCoreStrokes(coreStrokes)
%
% At every validated skeleton point of every core stroke, step 1 already found
% the nearest boundary point on each side along the normal to the tangent. We
% take the vector from the centre to each of those edge points and keep it in
% PAGE coordinates, deliberately NOT rotated into the stroke's own frame. The
% pen nib holds a fixed shape and orientation on the page while the stroke
% direction sweeps around, so each of these vectors is a point on the nib's
% outline: the nib's half-extent perpendicular to the direction of travel.
% Collected over many strokes and directions, the cloud traces the nib.
%
% Output struct nib (one row per edge point):
%   offsets   N x 2   edge minus centre, page frame (px)
%   side      N x 1   +1 = left edge, -1 = right edge
%   theta     N x 1   skeleton tangent angle at the centre (rad)
%   radius    N x 1   local half-width (bwdist) at the centre (px)
%   fragId    N x 1   which core stroke it came from
%   centre    N x 2   the skeleton centre point (px), for reference
%   signFileName

fg  = coreStrokes.fg;
skg = coreStrokes.skg;

off = zeros(0, 2); side = zeros(0, 1); th = zeros(0, 1);
rad = zeros(0, 1); fid = zeros(0, 1); ctr = zeros(0, 2);

for f = 1:numel(fg.fragments)
    fr  = fg.fragments(f);
    sec = skg.sections(fr.sectionId);
    for k = 1:numel(fr.idx)
        spt = sec.support(fr.idx(k));
        if ~spt.isGood || ~all(isfinite(spt.p))
            continue
        end
        c = spt.p;
        if spt.hasLeft && all(isfinite(spt.left.xy))
            off(end+1, :) = spt.left.xy - c;  side(end+1) = +1; %#ok<AGROW>
            th(end+1) = spt.thetaSkel; rad(end+1) = spt.r; fid(end+1) = f; ctr(end+1, :) = c; %#ok<AGROW>
        end
        if spt.hasRight && all(isfinite(spt.right.xy))
            off(end+1, :) = spt.right.xy - c; side(end+1) = -1; %#ok<AGROW>
            th(end+1) = spt.thetaSkel; rad(end+1) = spt.r; fid(end+1) = f; ctr(end+1, :) = c; %#ok<AGROW>
        end
    end
end

nib = struct();
nib.offsets      = off;
nib.side         = side(:);
nib.theta        = th(:);
nib.radius       = rad(:);
nib.fragId       = fid(:);
nib.centre       = ctr;
if isfield(coreStrokes, 'signFileName')
    nib.signFileName = coreStrokes.signFileName;
else
    nib.signFileName = '';          % core strokes from a facsimile component have no file of their own
end
end
