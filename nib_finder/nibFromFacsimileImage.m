function result = nibFromFacsimileImage(imagePath, params)
%NIBFROMFACSIMILEIMAGE The nib of one binarised facsimile, as a small struct of parameters.
%
% result = nibFromFacsimileImage(imagePath, params)
%
% The pipeline of find_nib_from_facsimile.m without its figures and without
% keeping the heavy intermediates: ink components -> step 1 core strokes per
% component (findCoreStrokes, serial here so that the caller can parfor
% over images) -> edge offsets pooled over the image -> ellipse fit, plus
% an ellipse per component for the angle spread and the per-component
% aspect, and the two shape-free footprints. Everything returned is a few
% numbers.
%
% params (all optional):
%   inkIsDark [true]
%   targetHalfWidthPx [30]  the stroke half-width the pipeline is tuned for
%                           (step 1's smoothing, windows and tolerances are
%                           in pixels). An image whose median half-width is
%                           below this is upsampled to it, by bicubic
%                           interpolation of the mask and a threshold at
%                           0.5, which recovers a smooth sub-pixel edge from
%                           the staircase. maxUpsample [8] caps the factor.
%   minInkHalfWidths [4]    components smaller than this many squared
%                           half-widths (at the working scale) are dust
%   padPixels [100], minPointsPerComponentFit [200], binDeg [5]
%
% result fields: nComponents, nComponentsDone, nPoints, halfWidthPx,
%   a, b, aspect, alphaDeg, rms (pooled ellipse, normalised units),
%   lengthPx, thicknessPx, aspectComponents, alphaMeanDeg, alphaSpreadDeg,
%   nComponentsFit, footprintLengthPx, footprintThicknessPx (projected),
%   quantileAspect10, quantileAspect25 (ellipse at lower quantiles),
%   imageSize, inkPixels, seconds, error (empty when fine)
%   figureFile (optional, default none): path of an SVG to draw the pressed
%   nib into, with figureTitle (text for the title) and mmPerPixel (NaN when
%   unknown, then sizes are labelled in original pixels).
%   excludeEndsFrac (default 0): offsets within this many local half-widths
%   of a skeleton junction or endpoint are dropped before any fit, so the
%   width function is taken on stroke bodies only. nPointsRaw counts the
%   offsets before that cut, nPoints after.
%   halfWidthOrigPx (before upsampling), upsampleFactor; lengthPx and
%   thicknessPx are in ORIGINAL pixels, so mm_per_pixel applies to them

if nargin < 2, params = struct(); end
P = @(name, default) getOr(params, name, default);
inkIsDark    = P('inkIsDark', true);
targetHalfWidthPx = P('targetHalfWidthPx', 30);
maxUpsample  = P('maxUpsample', 8);
minInkHalfWidths = P('minInkHalfWidths', 4);
padPixels    = P('padPixels', 100);
minPointsFit = P('minPointsPerComponentFit', 200);
binDeg       = P('binDeg', 5);
excludeEndsFrac = P('excludeEndsFrac', 0);   % drop offsets whose centre is closer than this many local
                                              % half-widths to a skeleton junction or endpoint (0 = keep all)

result = emptyResult();
tStart = tic;

try
    %% Load and binarise
    img = imread(imagePath);
    if size(img, 3) == 4
        ink = img(:, :, 4) > 0;
    elseif islogical(img)
        ink = img; if inkIsDark, ink = ~ink; end
    else
        grey = im2gray(img);
        if inkIsDark, ink = grey < 128; else, ink = grey >= 128; end
    end
    ink = flipud(ink);
    result.imageSize = size(ink);
    result.inkPixels = nnz(ink);

    %% Working scale: upsample coarse facsimiles to the half-width the pipeline expects
    d0   = bwdist(~ink);
    skel0 = bwskel(ink);
    halfWidthOrig = median(d0(skel0));
    if ~isfinite(halfWidthOrig) || halfWidthOrig <= 0
        result.error = 'no measurable strokes';
        result.seconds = toc(tStart);
        return
    end
    result.halfWidthOrigPx = halfWidthOrig;
    upsample = 1;
    if halfWidthOrig < targetHalfWidthPx
        upsample = min(maxUpsample, targetHalfWidthPx / halfWidthOrig);
        ink = imresize(double(ink), upsample, 'bicubic') > 0.5;
    end
    result.upsampleFactor = upsample;
    minInkPixels = minInkHalfWidths * (halfWidthOrig * upsample)^2;

    %% Components -> core strokes -> offsets
    components     = bwconncomp(ink, 8);
    componentSizes = cellfun(@numel, components.PixelIdxList);
    componentIdx   = find(componentSizes >= minInkPixels);
    boundingBoxes  = regionprops(components, 'BoundingBox');
    result.nComponents = numel(componentIdx);

    allOffsets = zeros(0, 2);
    allComp    = zeros(0, 1);
    nDone = 0; nFailed = 0; lastErr = '';
    nOffsetsRaw = 0;
    for k = 1:numel(componentIdx)
        label = componentIdx(k);
        box  = boundingBoxes(label).BoundingBox;
        cols = ceil(box(1)) : floor(box(1) + box(3));
        rows = ceil(box(2)) : floor(box(2) + box(4));
        [pixRows, pixCols] = ind2sub(size(ink), components.PixelIdxList{label});
        crop = false(numel(rows), numel(cols));
        crop(sub2ind(size(crop), pixRows - rows(1) + 1, pixCols - cols(1) + 1)) = true;
        crop = padarray(crop, [1 1] * padPixels, 0, 'both');
        try
            cs  = findCoreStrokes(crop);
            nib = nibOffsetsFromCoreStrokes(cs);
        catch err
            nFailed = nFailed + 1; lastErr = err.message;
            continue
        end
        if isempty(nib.offsets), continue, end
        nOffsetsRaw = nOffsetsRaw + size(nib.offsets, 1);
        if excludeEndsFrac > 0
            % Junctions and retraces add width in every direction, tails take it
            % away in the thin direction, and neither is the nib: keep only the
            % offsets taken on the body of a stroke, away from both.
            skel = bwskel(crop);
            special = bwmorph(skel, 'branchpoints') | bwmorph(skel, 'endpoints');
            if any(special(:))
                dSpecial = bwdist(special);
                c = round(nib.centre);
                c(:,1) = min(max(c(:,1), 1), size(crop, 2)); c(:,2) = min(max(c(:,2), 1), size(crop, 1));
                dAt = dSpecial(sub2ind(size(crop), c(:,2), c(:,1)));
                keepO = dAt >= excludeEndsFrac * nib.radius;
                nib.offsets = nib.offsets(keepO, :);
                if size(nib.offsets, 1) < 10, continue, end
            end
        end
        nDone = nDone + 1;
        allOffsets = [allOffsets; nib.offsets];                            %#ok<AGROW>
        allComp    = [allComp; repmat(nDone, size(nib.offsets, 1), 1)];    %#ok<AGROW>
    end
    result.nComponentsDone = nDone;
    result.nComponentsFailed = nFailed;
    result.excludeEndsFrac = excludeEndsFrac;
    result.nPointsRaw = nOffsetsRaw;
    result.nPoints = size(allOffsets, 1);
    if result.nPoints < 500
        result.error = sprintf('too few edge points (%d): %d of %d components gave offsets, %d failed in findCoreStrokes', ...
            result.nPoints, nDone, numel(componentIdx), nFailed);
        if nFailed > 0, result.error = sprintf('%s (last error: %s)', result.error, lastErr); end
        result.seconds = toc(tStart);
        return
    end

    %% Pooled fit, normalised by the image's median half-width
    halfWidthPx = median(hypot(allOffsets(:,1), allOffsets(:,2)));
    offsetsN    = allOffsets / halfWidthPx;
    fit = fitNibEllipse(offsetsN, binDeg);
    result.halfWidthPx = halfWidthPx;
    result.a = fit.a;  result.b = fit.b;
    result.aspect   = fit.b / max(fit.a, eps);
    result.alphaDeg = fit.alphaDeg;
    result.rms      = fit.rmsResidual;
    result.lengthPx    = 2 * fit.a * halfWidthPx / upsample;      % original pixels
    result.thicknessPx = 2 * fit.b * halfWidthPx / upsample;

    q10 = fitNibEllipse(offsetsN, binDeg, 0.10);
    q25 = fitNibEllipse(offsetsN, binDeg, 0.25);
    result.quantileAspect10 = q10.b / max(q10.a, eps);
    result.quantileAspect25 = q25.b / max(q25.a, eps);

    %% Width variation within a direction, which the binned fits discard
    % Every fit above sees only one quantile of h per direction bin. A pen whose
    % width is set by geometry (cut reed) leaves little spread within a bin, a pen
    % whose width follows pressure (rush) leaves a lot. directionR2 is the share
    % of the variance of h explained by the per-bin median, widthDispersion the
    % count-weighted mean of IQR/median within bins.
    beta = mod(atan2(offsetsN(:,2), offsetsN(:,1)), 2*pi);
    h    = hypot(offsetsN(:,1), offsetsN(:,2));
    binIdx = min(floor(beta / deg2rad(binDeg)) + 1, round(360 / binDeg));
    nBins  = round(360 / binDeg);
    binMed = accumarray(binIdx, h, [nBins 1], @median, NaN);
    binIqr = accumarray(binIdx, h, [nBins 1], @(x) iqrByInterp(x), NaN);
    binN   = accumarray(binIdx, 1, [nBins 1]);
    hModel = binMed(binIdx);
    result.directionR2    = 1 - sum((h - hModel).^2) / max(sum((h - mean(h)).^2), eps);
    okB = binN >= 20 & isfinite(binMed) & binMed > 0;
    result.widthDispersion = sum(binN(okB) .* binIqr(okB) ./ binMed(okB)) / max(sum(binN(okB)), 1);

    % keep a subsample of the raw offsets so later measures need no rerun
    keep = min(size(offsetsN, 1), 20000);
    result.offsetsSample = offsetsN(round(linspace(1, size(offsetsN, 1), keep)), :);

    %% Per-component fits: aspect median and angle spread
    % A component whose edge directions all fall in one or two direction bins (a
    % straight dash) cannot constrain an ellipse: the design matrix is rank 1, the
    % fit returns aspect 0 at alpha 0, and that value would enter the medians as a
    % measurement. Such components are counted and skipped.
    compAspect = nan(nDone, 1); compAlpha = nan(nDone, 1);
    nDegenerate = 0;
    for c = 1:nDone
        inC = allComp == c;
        if nnz(inC) < minPointsFit, continue, end
        betaC = atan2(allOffsets(inC, 2), allOffsets(inC, 1));
        doubledC  = exp(2i * betaC);
        resultantC = abs(mean(doubledC));                                        % 1 = one direction
        binsC = numel(unique(floor(mod(rad2deg(betaC), 180) / 10)));             % occupied 10-degree bins, mod 180
        if resultantC > 0.7 || binsC < 6
            nDegenerate = nDegenerate + 1;
            continue
        end
        f = fitNibEllipse(allOffsets(inC, :), 10);
        compAspect(c) = f.b / max(f.a, eps);
        compAlpha(c)  = f.alphaDeg;
    end
    okC = isfinite(compAspect);
    result.nComponentsFit = nnz(okC);
    result.nComponentsDegenerate = nDegenerate;
    if nnz(okC) >= 3
        result.aspectComponents = median(compAspect(okC));
        doubled   = deg2rad(2 * compAlpha(okC));
        resultant = hypot(mean(cos(doubled)), mean(sin(doubled)));
        result.alphaMeanDeg   = mod(rad2deg(atan2(mean(sin(doubled)), mean(cos(doubled)))) / 2, 180);
        result.alphaSpreadDeg = rad2deg(sqrt(-2 * log(max(resultant, eps)))) / 2;
    end

    %% Shape-free footprint (projected), in pixels
    try
        footprintBinDeg = max(1, min(5, ceil(360 * 150 / result.nPoints)));
        fp = nibFootprintProjected(offsetsN, footprintBinDeg, 0.5);
        result.footprintLengthPx    = fp.length    * halfWidthPx / upsample;
        result.footprintThicknessPx = fp.thickness * halfWidthPx / upsample;
    catch
    end

    %% Figure: the nib, pressed once onto the page (only when a file name is given)
    % Same drawing as figure 3 of find_nib.m: the measured footprint from the
    % width function, the edge points mapped onto its outline, the ellipse and
    % its major axis labelled in mm when the image has a scale, else in
    % original pixels. Drawn off screen so it works inside parfor.
    figureFile = P('figureFile', '');
    if strlength(string(figureFile)) > 0
        try
            nibShape = nibFootprintFromWidthFunction(offsetsN, footprintBinDeg);
            nToDraw  = min(P('maxPointsDrawn', 20000), size(nibShape.mapped, 1));
            drawIdx  = round(linspace(1, size(nibShape.mapped, 1), nToDraw));
            mmPerPixel = P('mmPerPixel', NaN);
            toOrigPx = @(hw) hw * halfWidthPx / upsample;
            if isfinite(mmPerPixel) && mmPerPixel > 0
                sizeText = @(hw) sprintf('%.2f mm', toOrigPx(hw) * mmPerPixel);
            else
                sizeText = @(hw) sprintf('%.0f px', toOrigPx(hw));
            end
            ellipseColour = [0.72 0.30 0.28];

            % workers have no display: a docked default window style cannot be applied there
            set(groot, 'DefaultFigureWindowStyle', 'normal');
            fig = figure('Visible', 'off', 'WindowStyle', 'normal', 'Position', [100 100 760 820]);
            ax = axes(fig); hold(ax, 'on'); axis(ax, 'equal'); grid(ax, 'on')
            fill(ax, nibShape.footprint(:,1), nibShape.footprint(:,2), [0.84 0.84 0.84], ...
                'EdgeColor', [0.45 0.45 0.45], 'LineWidth', 1.5)
            scatter(ax, nibShape.mapped(drawIdx,1), nibShape.mapped(drawIdx,2), 3, 'filled', ...
                'MarkerFaceColor', [0.10 0.40 0.90], 'MarkerFaceAlpha', 0.08)
            outline = nibModelOutline(fit);
            aM = deg2rad(fit.alphaDeg); uM = [cos(aM), sin(aM)];
            halfLength = max(outline * uM.');
            plot(ax, outline(:,1), outline(:,2), '-', 'Color', [ellipseColour, 0.9], 'LineWidth', 2.5)
            axisEnds = [-1; 1] * halfLength * uM;
            plot(ax, axisEnds(:,1), axisEnds(:,2), '--', 'Color', [ellipseColour, 0.9], 'LineWidth', 1.5)
            text(ax, axisEnds(2,1), axisEnds(2,2), "  " + sizeText(2 * halfLength), ...
                'Color', ellipseColour, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom')
            plot(ax, 0, 0, 'k+', 'MarkerSize', 14, 'LineWidth', 2)
            xlabel(ax, 'median half-widths'); ylabel(ax, 'median half-widths')
            legend(ax, {'measured nib footprint', sprintf('edge points on the outline (%d drawn)', nToDraw), ...
                sprintf('ellipse  %s x %s, b/a %.2f', sizeText(2 * fit.a), sizeText(2 * fit.b), result.aspect), ...
                'model axis (alpha)'}, 'Location', 'southoutside')
            title(ax, sprintf('The nib, pressed once (ellipse): %s\n%d components (%d fitted) | angle %.0f deg, within-image spread %.1f deg | per-component b/a %.2f', ...
                P('figureTitle', ''), result.nComponentsDone, result.nComponentsFit, fit.alphaDeg, ...
                result.alphaSpreadDeg, result.aspectComponents), 'Interpreter', 'none')
            print(fig, '-dsvg', '-painters', char(figureFile));
            close(fig)
        catch figErr
            if exist('fig', 'var') && isvalid(fig), close(fig), end
            warning('nib figure not saved for %s: %s', char(figureFile), figErr.message);
        end
    end

catch err
    result.error = err.message;
end
result.seconds = toc(tStart);
end


function r = emptyResult()
r = struct('nComponents', 0, 'nComponentsDone', 0, 'nComponentsFailed', 0, 'nPoints', 0, 'nPointsRaw', 0, 'excludeEndsFrac', 0, 'halfWidthPx', NaN, ...
    'a', NaN, 'b', NaN, 'aspect', NaN, 'alphaDeg', NaN, 'rms', NaN, 'lengthPx', NaN, 'thicknessPx', NaN, ...
    'quantileAspect10', NaN, 'quantileAspect25', NaN, 'directionR2', NaN, 'widthDispersion', NaN, 'offsetsSample', zeros(0, 2), ...
    'aspectComponents', NaN, 'alphaMeanDeg', NaN, 'alphaSpreadDeg', NaN, 'nComponentsFit', 0, 'nComponentsDegenerate', 0, ...
    'footprintLengthPx', NaN, 'footprintThicknessPx', NaN, ...
    'imageSize', [NaN NaN], 'inkPixels', NaN, 'halfWidthOrigPx', NaN, 'upsampleFactor', NaN, 'seconds', NaN, 'error', '');
end


function v = getOr(s, name, default)
if isfield(s, name) && ~isempty(s.(name)), v = s.(name); else, v = default; end
end


function q = iqrByInterp(x)
% interquartile range by interpolation of the sorted values (no toolbox)
x = sort(x(:));
n = numel(x);
if n < 4, q = NaN; return, end
pos = @(p) interp1((0.5:n) / n, x, p, 'linear', 'extrap');
q = pos(0.75) - pos(0.25);
end
