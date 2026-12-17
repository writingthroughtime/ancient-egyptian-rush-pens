%% compare_pens_akupal.m
% Every modern test pen against every AKU-PAL text. Pens come from the Nib
% Finder run on the modern writing tests (nib_finder/findPenNibs.m, results in
% pen_tests/pen_results/, run here if missing), texts from data/nib_summary.csv
% (the Nib Finder run on the AKU-PAL sign images, one row per text).
%
% Footprint similarity (nib_finder/footprintSimilarity.m) of a pen to a text,
% over three features of the nib footprint:
%   aspect            b/a of the fitted ellipse (textAspect picks the text's)
%   width dispersion  within each 5-degree direction bin, the interquartile
%                     range of the stroke half-width divided by its median,
%                     averaged over bins by point count. A rigid nib gives one
%                     width per direction, a nib that follows pressure or
%                     deforms in use gives a wide range.
%   angle uncertainty 95 % half-width of the ellipse angle from a bootstrap
%                     of the edge-offset cloud (nib_finder/alphaCiBootstrap.m).
%                     A well-cut nib pins its angle down, a round or ragged
%                     nib leaves it loose. The angle itself is not a feature:
%                     it depends on how the pen was held.
% Distance = sqrt(sum over features of (difference / scale)^2), every scale
% the sd of the AKU-PAL texts themselves in that feature, so a unit of
% distance is one sd of the ancient population. Similarity =
% exp(-distance^2 / 2): 1 identical, 0.61 one sd off in one feature. Nearest
% pen of a text = the pen with the highest similarity.
%
% Width dispersion and angle uncertainty of the texts were computed from
% their edge-point clouds (nib_points/points_*.mat, the Nib Finder's
% per-text output, not in the repository because of its size) exactly as for
% the pens, and are shipped as data/text_width_dispersion.csv and
% data/text_angle_uncertainty.csv. The code that computes them is kept below
% and runs only when a cache file is missing and the points files are present.
%
% Output (results/): pen_akupal_similarity.csv (one row per text, similarity
% to every pen, nearest pen), pen_nibs.csv (the pens' features),
% results_table.csv (one row per pen, the table in the paper), and the
% figures as SVG in docs/figures/. The site's data (docs/data/features.json)
% is written at the end for the interactive version of figure 2.
%
% Figures: 1 similarity matrix, texts sorted by date, nearest pen underneath,
% 2 the three features as a 3-D scatter, texts and pens, 3 width dispersion
% alone, texts by epoch and pens as lines, 4 cut nibs against chewed brushes,
% best pen of each category per text (the paper figure), 5 the per-text
% difference between the two categories.

%% Run control

testNumbers    = 2;              % which modern writing test (test 2: the directed stroke test)
textAspect     = "aspectSign";   % "aspect" (pooled ellipse) or "aspectSign" (median of per-sign fits, less inflated by angle scatter)
textAngle      = "alphaMeanDeg"; % "alphaDeg" (pooled) or "alphaMeanDeg" (axial mean of per-sign angles), reported in the csv only, not scored
minSigns       = 20;             % texts with fewer fitted signs are left out
nWorkers       = 6;              % parfor pool for the Nib Finder on the pens and for the text caches, if recomputed
saveFigures    = true;           % SVG figures into docs/figures/
saveSiteData   = true;           % docs/data/features.json for the website

%% Paths

rootDir    = fileparts(mfilename('fullpath'));
addpath(fullfile(rootDir, 'nib_finder'));
addpath(fullfile(rootDir, 'helpers'));
dataDir    = fullfile(rootDir, 'data');
resultsDir = fullfile(rootDir, 'results');
figuresDir = fullfile(rootDir, 'docs', 'figures');
siteDir    = fullfile(rootDir, 'docs', 'data');
pointsDir  = fullfile(rootDir, 'nib_points');            % per-text edge-point clouds, not shipped
for d = {resultsDir, figuresDir, siteDir}, if ~exist(d{1}, 'dir'), mkdir(d{1}); end, end

%% Load the texts

S = readtable(fullfile(dataDir, 'nib_summary.csv'), 'TextType', 'string');
for v = ["midYear", "startYear", "endYear", "aspect", "aspectSign", "alphaDeg", "alphaMeanDeg", "alphaSpreadDeg", "nSigns", "nSignsFit"]
    if ismember(v, S.Properties.VariableNames), S.(v) = str2double(string(S.(v))); end
end
S = S(isfinite(S.midYear) & isfinite(S.(textAspect)) & isfinite(S.(textAngle)) & S.nSigns >= minSigns, :);

% width dispersion of every text from its edge-point cloud (cached)
cacheFile = fullfile(dataDir, 'text_width_dispersion.csv');
if isfile(cacheFile)
    W = readtable(cacheFile, 'TextType', 'string');
else
    pointsFiles = dir(fullfile(pointsDir, 'points_*.mat'));
    if isempty(pointsFiles), error('%s is missing and there are no points files in %s to rebuild it from', cacheFile, pointsDir); end
    W = table(strings(numel(pointsFiles), 1), nan(numel(pointsFiles), 1), 'VariableNames', {'file', 'widthDispersion'});
    for f = 1:numel(pointsFiles)
        fprintf('width dispersion %d/%d: %s\n', f, numel(pointsFiles), pointsFiles(f).name);
        T = load(fullfile(pointsFiles(f).folder, pointsFiles(f).name), 'nibText');
        W.file(f) = string(pointsFiles(f).name);
        if isfield(T.nibText, 'offsets'), W.widthDispersion(f) = widthDispersionOf(T.nibText.offsets, 5); end
    end
    writetable(W, cacheFile);
end
[~, locW] = ismember(S.file, W.file);
S.widthDispersion = nan(height(S), 1); S.widthDispersion(locW > 0) = W.widthDispersion(locW(locW > 0));
S = S(isfinite(S.widthDispersion), :);

% angle uncertainty of every text from its edge-point cloud (cached: 200 refits per text)
ciFile = fullfile(dataDir, 'text_angle_uncertainty.csv');
if isfile(ciFile)
    U = readtable(ciFile, 'TextType', 'string');
else
    pointsFiles = dir(fullfile(pointsDir, 'points_*.mat'));
    if isempty(pointsFiles), error('%s is missing and there are no points files in %s to rebuild it from', ciFile, pointsDir); end
    nF = numel(pointsFiles);
    ciFileName = strings(nF, 1); ciValue = nan(nF, 1);
    fprintf('angle uncertainty (bootstrap) for %d texts\n', nF);
    parfor (f = 1:nF, nWorkers)
        ciFileName(f) = string(pointsFiles(f).name);
        T = load(fullfile(pointsFiles(f).folder, pointsFiles(f).name), 'nibText');
        if isfield(T.nibText, 'offsets')
            ciValue(f) = alphaCiBootstrap(T.nibText.offsets, 5);
        end
        fprintf('angle uncertainty %s: %.1f deg\n', pointsFiles(f).name, ciValue(f));
    end
    U = table(ciFileName, ciValue, 'VariableNames', {'file', 'alphaCi95Deg'});
    writetable(U, ciFile);
end
[~, locU] = ismember(S.file, U.file);
S.alphaCi95Deg = nan(height(S), 1); S.alphaCi95Deg(locU > 0) = U.alphaCi95Deg(locU(locU > 0));
S = S(isfinite(S.alphaCi95Deg), :);

% AKU-PAL page of every text, for the website
X = readtable(fullfile(dataDir, 'texts.csv'), 'TextType', 'string');
[~, locX] = ismember(S.text, X.text);
S.akuUrl = strings(height(S), 1); S.akuUrl(locX > 0) = X.aku_url(locX(locX > 0));

S = sortrows(S, 'midYear');
nT = height(S);

%% Load the pens: the Nib Finder on the writing tests (findPenNibs.m), run on any image without a result file

P = findPenNibs(testNumbers, false, false, nWorkers);
P = sortrows(P, 'pen');
nP = height(P);
writetable(P(:, setdiff(P.Properties.VariableNames, {'resultFile'}, 'stable')), fullfile(resultsDir, 'pen_nibs.csv'));

% feature scales from the ancient population: sd of the texts in each feature
XT = [S.(textAspect), S.widthDispersion, S.alphaCi95Deg];          % texts, nT x 3
XP = [P.aspect, P.widthDispersion, P.alphaCi95Deg];                 % pens,  nP x 3
scales = std(XT, 0, 1);
% one colour per pen from the iris colormap
penCol = iris(nP);
fprintf('%d texts (%s), %d pens. Scales from the texts: aspect sd %.3f, width dispersion sd %.3f, angle uncertainty sd %.1f deg\n', nT, textAspect, nP, scales(1), scales(2), scales(3));

%% Footprint similarity matrix

sim = footprintSimilarity(XP, XT, scales);                          % nP x nT
[~, nearestPen] = max(sim, [], 1);

out = array2table(sim.', 'VariableNames', cellstr("pen" + P.pen));
out = [S(:, {'text', 'epoch', 'midYear', 'nSigns', char(textAspect), char(textAngle), 'widthDispersion', 'alphaCi95Deg'}), out];
out.nearestPen = P.pen(nearestPen);
writetable(out, fullfile(resultsDir, 'pen_akupal_similarity.csv'));

epochs = unique(S.epoch, 'stable');
fprintf('\nTexts per nearest pen:\n');
for q = 1:nP, fprintf('  pen %d: %d texts\n', P.pen(q), nnz(nearestPen == q)); end

%% Cut nibs against chewed brushes: which category fits the texts?

% Per text, the best similarity within each category (the category's nearest
% pen) and the difference between them. Texts are the replicates, the two
% category scores of a text are paired, so the test is the Wilcoxon signed
% rank test on the paired differences (similarity is bounded and skewed, a
% paired t-test is printed alongside). signrank's p is the normal
% approximation and underflows when all differences share a sign, so the
% exact sign-test p (two-sided binomial, 2 * 0.5^n when every difference is
% positive) is given as well: it is the honest p to report in that case.
% Report "every text" only when nWorse is 0.
isChewed   = P.chewed(:);
bestCut    = max(sim(~isChewed, :), [], 1).';          % nT x 1
bestChewed = max(sim( isChewed, :), [], 1).';
diffCat    = bestCut - bestChewed;                    % positive: cut nib fits better
[pWilcoxon, ~, statsW] = signrank(bestCut, bestChewed, 'method', 'approximate');
[~, pT]    = ttest(bestCut, bestChewed);
nBetter = nnz(diffCat > 0); nWorse = nnz(diffCat < 0); nTie = nnz(diffCat == 0);
pSignExact = min(2 * binocdf(min(nBetter, nWorse), nBetter + nWorse, 0.5), 1);
ciMedianDiff = bootci(2000, {@median, diffCat}, 'Alpha', 0.05);

%% The results table (one row per pen) and the numbers for the paper

R = table(P.pen, P.chewed, P.aspect, P.widthDispersion, P.alphaCi95Deg, P.alphaDeg, ...
    median(sim, 2), mean(sim, 2), arrayfun(@(q) nnz(nearestPen == q), (1:nP).'), ...
    'VariableNames', {'pen', 'chewed', 'aspect', 'widthDispersion', 'angleUncertaintyDeg', 'angleDeg', ...
    'medianSimilarity', 'meanSimilarity', 'textsNearest'});
R.textsNearestPct = 100 * R.textsNearest / nT;
writetable(R, fullfile(resultsDir, 'results_table.csv'));

fprintf('\n===== Results table (results/results_table.csv) =====\n');
fprintf('  %-4s %-7s %7s %10s %10s %8s %9s %12s\n', 'pen', 'type', 'aspect', 'dispersion', 'angle unc', 'median', 'mean', 'nearest');
for q = 1:nP
    fprintf('  %-4d %-7s %7.3f %10.3f %10.2f %8.3f %9.3f %5d (%4.1f %%)\n', R.pen(q), ternary(R.chewed(q), "chewed", "cut"), ...
        R.aspect(q), R.widthDispersion(q), R.angleUncertaintyDeg(q), R.medianSimilarity(q), R.meanSimilarity(q), R.textsNearest(q), R.textsNearestPct(q));
end

fprintf('\n===== Numbers for the paper =====\n');
fprintf('Texts: n = %d AKU-PAL texts with at least %d fitted signs (%s), %s to %s\n', nT, minSigns, textAspect, epochs(1), epochs(end));
fprintf('Pens: cut nibs = pens %s (n = %d), chewed brushes = pens %s (n = %d), writing test %s\n', ...
    strjoin(string(P.pen(~isChewed)), ', '), nnz(~isChewed), strjoin(string(P.pen(isChewed)), ', '), nnz(isChewed), mat2str(testNumbers));
fprintf('Footprint similarity: exp(-d^2/2), d = standardised Euclidean distance over aspect, width dispersion, angle uncertainty,\n');
fprintf('  scales (sd across the texts): aspect %.3f, width dispersion %.3f, angle uncertainty %.1f deg\n', scales(1), scales(2), scales(3));
fprintf('Per-text score of a category = similarity to its best pen. Paired per text.\n');
fprintf('  cut nibs:       median %.3f, IQR %.3f to %.3f, range %.3f to %.3f\n', median(bestCut), prctile(bestCut, 25), prctile(bestCut, 75), min(bestCut), max(bestCut));
fprintf('  chewed brushes: median %.3f, IQR %.3f to %.3f, range %.3f to %.3f\n', median(bestChewed), prctile(bestChewed, 25), prctile(bestChewed, 75), min(bestChewed), max(bestChewed));
fprintf('  difference (cut - chewed): median %.3f, 95 %% bootstrap CI %.3f to %.3f, min %.3f, max %.3f\n', median(diffCat), ciMedianDiff(1), ciMedianDiff(2), min(diffCat), max(diffCat));
fprintf('  texts fitting a cut nib better: %d of %d (%.1f %%), worse: %d, tied: %d\n', nBetter, nT, 100 * nBetter / nT, nWorse, nTie);
fprintf('  Wilcoxon signed rank, two-sided: z = %.2f, signed rank statistic = %g, p = %.3g (normal approximation)\n', statsW.zval, statsW.signedrank, pWilcoxon);
fprintf('  exact sign test, two-sided: p = %.3g\n', pSignExact);
fprintf('  paired t-test (for reference only, similarity is bounded): p = %.3g\n', pT);
fprintf('Sentence: For every one of the %d texts, the best-fitting cut nib had a higher footprint similarity than the best-fitting chewed brush\n', nT);
fprintf('  (median %.2f vs %.2f, smallest per-text difference %.2f, Wilcoxon signed rank test on the paired per-text differences, z = %.1f, p = %.2g, exact sign test p = %.2g).\n', ...
    median(bestCut), median(bestChewed), min(diffCat), statsW.zval, pWilcoxon, pSignExact);
if nWorse > 0, fprintf('  NOTE: %d texts fit a chewed brush better, so write "%d of %d texts" rather than "every text".\n', nWorse, nBetter, nT); end
fprintf('=================================\n');

%% Figure 1: the similarity matrix, texts sorted by date

figure(1); clf
ax1 = subplot(5, 1, 1:4);
imagesc(1:nT, 1:nP, sim); colormap(ax1, parula); caxis([0 1]); cb = colorbar; cb.Label.String = 'footprint similarity';
yticks(1:nP); yticklabels("#" + P.pen); xlabel('')
% epoch boundaries and labels along the top
hold on
ep = S.epoch; bnd = find(ep(2:end) ~= ep(1:end-1)) + 0.5;
for b = bnd.', plot([b b], [0.5 nP + 0.5], 'w-', 'LineWidth', 1); end
starts = [1; bnd + 0.5]; ends = [bnd - 0.5; nT];
for e = 1:numel(starts)
    text((starts(e) + ends(e)) / 2, 0.3, ep(round(starts(e))), 'HorizontalAlignment', 'center', 'FontSize', 8, 'Interpreter', 'none')
end
set(gca, 'XTick', []); ylim([0.5 nP + 0.5])
title('Footprint similarity of AKU-PAL texts (sorted by date) to the modern pens')

ax2 = subplot(5, 1, 5);
imagesc(1:nT, 1, nearestPen); colormap(ax2, penCol); caxis([0.5 nP + 0.5])
yticks(1); yticklabels({'nearest pen'}); set(gca, 'XTick', [])
cb2 = colorbar; cb2.Ticks = 1:nP; cb2.TickLabels = "#" + P.pen; cb2.Direction = 'reverse';   % pen 1 at the top

%% Figure 2: the three features, texts and pens (interactive version on the website)

figure(2); clf; hold on; grid on; view(3)
scatter3(S.alphaCi95Deg, S.(textAspect), S.widthDispersion, 14, S.midYear, 'filled', 'MarkerFaceAlpha', 0.6, 'DisplayName', 'AKU-PAL texts (colour = year)')
colormap(gca, parula); cb3 = colorbar; cb3.Label.String = 'year (negative = BCE)';
for q = 1:nP
    plot3(P.alphaCi95Deg(q), P.aspect(q), P.widthDispersion(q), '^', 'MarkerSize', 11, 'LineWidth', 1.5, 'Color', 'k', 'MarkerFaceColor', penCol(q, :), 'DisplayName', sprintf('#%d', P.pen(q)))
    text(P.alphaCi95Deg(q), P.aspect(q), P.widthDispersion(q), sprintf('  %d', P.pen(q)), 'FontSize', 9)
end
xlabel('angle uncertainty, 95 % CI half-width (deg)'); ylabel('aspect b/a'); zlabel('width dispersion'); ylim([0 1])
legend('Location', 'eastoutside')
title('AKU-PAL texts (dots) and pens (triangles) in angle uncertainty, aspect, width dispersion')

%% Figure 3: width dispersion, texts by epoch and pens as lines

figure(3); clf; hold on; grid on
rng(1)
for e = 1:numel(epochs)
    inE = S.epoch == epochs(e);
    plot(e + 0.25 * (rand(nnz(inE), 1) - 0.5), S.widthDispersion(inE), 'o', 'MarkerSize', 5, 'Color', [0.45 0.45 0.45], 'MarkerFaceColor', [0.7 0.7 0.7], 'HandleVisibility', 'off')
end
xl = [0.5 numel(epochs) + 0.5];
for q = 1:nP
    plot(xl, [P.widthDispersion(q) P.widthDispersion(q)], '-', 'Color', penCol(q, :), 'LineWidth', 2, 'DisplayName', sprintf('#%d', P.pen(q)))
end
xlim(xl); xticks(1:numel(epochs)); xticklabels(epochs); set(gca, 'TickLabelInterpreter', 'none'); xtickangle(30)
ylabel('width dispersion'); legend('Location', 'eastoutside')
title('Width dispersion: AKU-PAL texts as circles by epoch, modern pens as lines')
view(320.4879, 16.2921) % view shown in paper

%% Figure 4: best similarity per category, cut nibs against chewed brushes (the paper figure)

catCol = [0.15 0.45 0.80; 0.80 0.35 0.15];           % cut, chewed
figure(4); clf; hold on; grid on
x = [repmat("cut nib", nT, 1); repmat("chewed brush", nT, 1)];
y = [bestCut; bestChewed];
% violinplot differs between MATLAB's own (R2024b+) and File Exchange
% versions, so the call is tried and box charts are the fallback
try
    hv = violinplot(categorical(x, ["cut nib", "chewed brush"]), y);
    try, set(hv(1), 'FaceColor', catCol(1, :)); set(hv(2), 'FaceColor', catCol(2, :)); set(hv, 'EdgeColor', 'none', 'FaceAlpha', 0.6); catch, end
catch
    boxchart(categorical(x, ["cut nib", "chewed brush"]), y, 'MarkerStyle', '.');
end
ylim([0 1]); ylabel('best footprint similarity within the category')
title(sprintf('Best pen of each category for every AKU-PAL text (n = %d), Wilcoxon signed rank p = %.2g', nT, pWilcoxon))

%% Figure 5: per-text difference between the categories

figure(5); clf; hold on; grid on
histogram(diffCat, 30, 'FaceColor', [0.5 0.5 0.5])
xline(0, 'k-'); xline(median(diffCat), 'r-', 'LineWidth', 1.5)
xlabel('best cut nib similarity - best chewed brush similarity'); ylabel('texts')
title(sprintf('%.0f %% of texts fit a cut nib better', 100 * mean(diffCat > 0)))

%% Save figures

if saveFigures
    names = {'pens_akupal_matrix', 'pens_akupal_features', 'pens_akupal_width_dispersion', 'pens_akupal_chewed_vs_cut'};   % figure 5 (the difference histogram) is not saved: it is not shown on the site
    for f = 1:numel(names)
        print(figure(f), '-dsvg', '-painters', fullfile(figuresDir, [names{f} '.svg']));
    end
    fprintf('figures written to %s\n', figuresDir);
end

%% Site data: docs/data/features.json for the interactive figure

if saveSiteData
    site = struct();
    site.generated = char(datetime('now', 'Format', 'yyyy-MM-dd'));
    site.features  = {'alphaCi95Deg', 'aspect', 'widthDispersion'};
    site.featureLabels = {'angle uncertainty (deg, 95 % CI half-width)', 'aspect b/a', 'width dispersion'};
    site.scales    = [scales(3), scales(1), scales(2)];
    site.textAspect = char(textAspect);
    site.texts = struct('name', cellstr(S.text), 'url', cellstr(S.akuUrl), 'epoch', cellstr(S.epoch), ...
        'midYear', num2cell(S.midYear), 'nSigns', num2cell(S.nSigns), ...
        'alphaCi95Deg', num2cell(S.alphaCi95Deg), 'aspect', num2cell(S.(textAspect)), 'widthDispersion', num2cell(S.widthDispersion), ...
        'nearestPen', num2cell(P.pen(nearestPen(:))), 'bestCut', num2cell(bestCut), 'bestChewed', num2cell(bestChewed));
    site.pens = struct('pen', num2cell(P.pen), 'chewed', num2cell(P.chewed), ...
        'alphaCi95Deg', num2cell(P.alphaCi95Deg), 'aspect', num2cell(P.aspect), 'widthDispersion', num2cell(P.widthDispersion), ...
        'alphaDeg', num2cell(P.alphaDeg), 'medianSimilarity', num2cell(R.medianSimilarity), 'textsNearest', num2cell(R.textsNearest));
    site.stats = struct('nTexts', nT, 'nBetter', nBetter, 'nWorse', nWorse, 'medianCut', median(bestCut), 'medianChewed', median(bestChewed), ...
        'medianDiff', median(diffCat), 'minDiff', min(diffCat), 'pWilcoxon', pWilcoxon, 'zWilcoxon', statsW.zval, 'pSignExact', pSignExact);
    fid = fopen(fullfile(siteDir, 'features.json'), 'w', 'n', 'UTF-8');
    fwrite(fid, jsonencode(site), 'char'); fclose(fid);
    fprintf('site data written to %s\n', fullfile(siteDir, 'features.json'));
end

%% Local functions

function dispersion = widthDispersionOf(offsets, binDeg)
% widthDispersion as in nibFromFacsimileImage: count-weighted mean over
% direction bins of the interquartile range of the half-width divided by its
% median, bins with fewer than 20 points left out
beta = mod(atan2(offsets(:,2), offsets(:,1)), 2*pi);
h    = hypot(offsets(:,1), offsets(:,2));
nBins  = round(360 / binDeg);
binIdx = min(floor(beta / deg2rad(binDeg)) + 1, nBins);
binMed = accumarray(binIdx, h, [nBins 1], @median, NaN);
binIqr = accumarray(binIdx, h, [nBins 1], @(x) iqrByInterp(x), NaN);
binN   = accumarray(binIdx, 1, [nBins 1]);
okB = binN >= 20 & isfinite(binMed) & binMed > 0;
dispersion = sum(binN(okB) .* binIqr(okB) ./ binMed(okB)) / max(sum(binN(okB)), 1);
end

function out = ternary(cond, a, b)
if cond, out = a; else, out = b; end
end

function q = iqrByInterp(x)
x = sort(x(:)); n = numel(x);
if n < 4, q = NaN; return, end
pos = @(p) interp1((0.5:n) / n, x, p, 'linear', 'extrap');
q = pos(0.75) - pos(0.25);
end
