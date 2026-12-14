function [pixOrdered, isLoop] = orderSectionPixels(compMask, touchedNodeIds, nodeLabel)
%ORDERSECTIONPIXELS Order pixels in one skeleton section component.
%
% [pixOrdered, isLoop] = orderSectionPixels(compMask, touchedNodeIds, nodeLabel)

[H, W] = size(compMask);

% Endpoints within the component itself
endMaskComp = bwmorph(compMask, 'endpoints');
endPix = find(endMaskComp);

if ~isempty(endPix)
    isLoop = false;

    % Choose a start pixel
    if ~isempty(touchedNodeIds)
        % Prefer endpoint closest to first touched node
        nodePix = find(nodeLabel == touchedNodeIds(1));
        [rn, cn] = ind2sub([H W], nodePix);
        nodeXY = [mean(cn), mean(rn)];

        [re, ce] = ind2sub([H W], endPix);
        endXY = [ce, re];

        dist2 = sum((endXY - nodeXY).^2, 2);
        [~, k0] = min(dist2);
        startPix = endPix(k0);
    else
        startPix = endPix(1);
    end

    pixOrdered = traceOpenComponent(compMask, startPix);
else
    isLoop = true;
    pixOrdered = traceLoopComponent(compMask);
end

end