function mask = renderFragmentGraphMask(fg, imageSize, mode)
%RENDERFRAGMENTGRAPHMASK Render a binary mask from fragment centerlines.
%
% mode:
%   'mean_fragment_radius'  -> use mean(section dVals) per fragment
%   'pointwise_radius'      -> use per-point dVals

if nargin < 3
    mode = 'mean_fragment_radius';
end

mask = false(imageSize);

for iFrag = 1:numel(fg.fragments)
    frag = fg.fragments(iFrag);

    xy = frag.xySmooth;
    if isempty(xy)
        continue
    end

    switch lower(mode)
        case 'mean_fragment_radius'
            r = mean(frag.dVals(isfinite(frag.dVals)));
            if isempty(r) || ~isfinite(r)
                continue
            end
            mask = drawThickPolylineMask(mask, xy, r);

        case 'pointwise_radius'
            mask = drawVariableWidthPolylineMask(mask, xy, frag.dVals);

        otherwise
            error('Unknown render mode: %s', mode)
    end
end
end