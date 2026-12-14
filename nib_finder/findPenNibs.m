function [T, R, nibParams] = findPenNibs(testNumbers, rerunDone, saveFigures, nWorkers)
%FINDPENNIBS Nib Finder on the modern writing tests, resumable, one place for the procedure.
%   T = findPenNibs(testNumbers) runs nibFromFacsimileImage on every
%   pen_tests/modern/"<Support> Test <n> Pen <k>.png" whose test number is in
%   testNumbers and that has no result file pen_tests/pen_results/nib_<stem>.mat yet,
%   then loads all results and returns them as a table (failed images are
%   dropped). Delete a result file to have that image redone.
%
%   [T, R, nibParams] = findPenNibs(testNumbers, rerunDone, saveFigures, nWorkers)
%   rerunDone true recomputes images that already have a result file,
%   saveFigures writes the per-image pressed-nib SVG next to the result file,
%   nWorkers is the parfor pool size (default 6). R is the cell array of
%   result structs, nibParams the parameter struct used, so that a caller
%   running the Nib Finder on other images uses the same settings.
%
%   Table columns: label, group ("modern"), manuscript (""), pen, support,
%   test, aspect, alphaDeg, alphaCi95Deg, lengthMm, thicknessMm, directionR2,
%   widthDispersion, nPoints, resultFile, chewed (true for the pens whose
%   tip was chewed into a brush, chewedPens below, false for cut nibs).
%
%   alphaCi95Deg, the angle uncertainty (alphaCiBootstrap.m, a bootstrap of
%   the edge-offset cloud), is computed here for any result file that does
%   not hold it yet and written back into the file, so it is done once.

if nargin < 2 || isempty(rerunDone),   rerunDone   = false; end
if nargin < 3 || isempty(saveFigures), saveFigures = false; end
if nargin < 4 || isempty(nWorkers),    nWorkers    = 6;     end

%% Parameters of the modern pen procedure

modernMmPerPixel = 25.4 / 600;     % all modern sheets are scanned at 600 dpi
chewedPens       = [3 4 5 6];      % pens whose tip was chewed into a brush; the others are cut nibs
excludeEndsFrac  = 1.5;            % drop skeleton points within this many half-widths of a junction or stroke end
nibParams = struct('inkIsDark', true, 'excludeEndsFrac', excludeEndsFrac, 'targetHalfWidthPx', 30, 'maxUpsample', 8, ...
    'minInkHalfWidths', 4, 'padPixels', 100, 'minPointsPerComponentFit', 200, 'binDeg', 5, 'mmPerPixel', modernMmPerPixel);

%% Paths and image list

thisDir    = fileparts(mfilename('fullpath'));          % nib_finder/
rootDir    = fullfile(thisDir, '..');                    % repository root
addpath(thisDir);
addpath(fullfile(rootDir, 'helpers'));
modernDir  = fullfile(rootDir, 'pen_tests', 'modern');
resultsDir = fullfile(rootDir, 'pen_tests', 'pen_results');
if ~exist(resultsDir, 'dir'), mkdir(resultsDir); end

M = dir(fullfile(modernDir, '*.png'));
path = strings(0, 1); label = strings(0, 1); pen = []; support = strings(0, 1); test = []; stem = strings(0, 1);
for f = 1:numel(M)
    tok = regexp(M(f).name, '^(\w+) Test (\d+) Pen (\d+)\.png$', 'tokens', 'once');
    if isempty(tok) || ~ismember(str2double(tok{2}), testNumbers), continue, end
    path(end+1, 1) = fullfile(M(f).folder, M(f).name); %#ok<AGROW>
    pen(end+1, 1) = str2double(tok{3}); support(end+1, 1) = lower(string(tok{1})); test(end+1, 1) = str2double(tok{2}); %#ok<AGROW>
    label(end+1, 1) = "Pen " + tok{3} + " " + lower(tok{1}) + " (test " + tok{2} + ")"; %#ok<AGROW>
    [~, stem(end+1, 1)] = fileparts(M(f).name); %#ok<AGROW>
end
n = numel(path);
resultFile = fullfile(resultsDir, "nib_" + arrayfun(@nibSafeTextName, stem) + ".mat");
if n == 0, error('no modern test images for tests %s in %s', mat2str(testNumbers), modernDir); end

%% Nib Finder on the images without a result file

todo = find(rerunDone | ~isfile(resultFile));
if ~isempty(todo), fprintf('Nib Finder on %d of %d modern tests\n', numel(todo), n); end
parfor (k = 1:numel(todo), nWorkers)
    i = todo(k);
    p = nibParams;
    if saveFigures
        p.figureFile = strrep(resultFile(i), ".mat", ".svg"); p.figureTitle = label(i);
    end
    r = nibFromFacsimileImage(path(i), p);
    r.label = label(i);
    saveResult(resultFile(i), r);
    if isempty(r.error)
        fprintf('%-28s aspect %.3f angle %5.1f  %.2f x %.2f mm  R2 %5.2f disp %5.2f  (%d pts, %.0f s)\n', label(i), r.aspect, r.alphaDeg, ...
            r.lengthPx * modernMmPerPixel, r.thicknessPx * modernMmPerPixel, r.directionR2, r.widthDispersion, r.nPoints, r.seconds);
    else
        fprintf('%-28s FAILED: %s\n', label(i), r.error);
    end
end

%% Load and tabulate

R = cell(n, 1);
for i = 1:n, s = load(resultFile(i), 'nibImage'); R{i} = s.nibImage; end
R = addAngleUncertainty(R, resultFile, label, nibParams.binDeg);
ok = cellfun(@(r) isempty(r.error), R);
if any(~ok), fprintf('dropped (failed): %s\n', strjoin(label(~ok), ', ')); end
R = R(ok); label = label(ok); pen = pen(ok); support = support(ok); test = test(ok); resultFile = resultFile(ok);
n = numel(R);
T = table(label, repmat("modern", n, 1), repmat("", n, 1), pen, support, test, ...
    cellfun(@(r) r.aspect, R), cellfun(@(r) r.alphaDeg, R), cellfun(@(r) r.alphaCi95Deg, R), ...
    cellfun(@(r) r.lengthPx, R) * modernMmPerPixel, cellfun(@(r) r.thicknessPx, R) * modernMmPerPixel, ...
    cellfun(@(r) r.directionR2, R), cellfun(@(r) r.widthDispersion, R), cellfun(@(r) r.nPoints, R), resultFile, ...
    'VariableNames', {'label', 'group', 'manuscript', 'pen', 'support', 'test', 'aspect', 'alphaDeg', 'alphaCi95Deg', 'lengthMm', 'thicknessMm', ...
    'directionR2', 'widthDispersion', 'nPoints', 'resultFile'});
T.chewed = ismember(T.pen, chewedPens);
T = sortrows(T, {'test', 'pen'});
end

function saveResult(file, nibImage)
save(file, 'nibImage');
end

function R = addAngleUncertainty(R, resultFile, label, binDeg)
% angle uncertainty (alphaCiBootstrap) for every result that lacks the field,
% written back into its result file; failed results get NaN without a file write
todo = find(cellfun(@(r) ~isfield(r, 'alphaCi95Deg'), R));
if ~isempty(todo), fprintf('Angle uncertainty (bootstrap) for %d of %d results\n', numel(todo), numel(R)); end
for i = todo.'
    r = R{i};
    if isempty(r.error) && isfield(r, 'offsetsSample')
        r.alphaCi95Deg = alphaCiBootstrap(r.offsetsSample, binDeg);
        fprintf('%-28s angle %5.1f +- %4.1f deg\n', label(i), r.alphaDeg, r.alphaCi95Deg);
        R{i} = r;
        saveResult(resultFile(i), r);
    else
        r.alphaCi95Deg = NaN; R{i} = r;
    end
end
end
