%% find_pen_nibs.m
% Run this first. The Nib Finder on the modern writing tests
% (pen_tests/modern/"<Support> Test <n> Pen <k>.png"), one result file per
% image in pen_tests/pen_results/, and the pens' features as
% results/pen_nibs.csv. compare_pens_akupal.m calls the same procedure
% (nib_finder/findPenNibs.m) itself, so running this script separately is
% only needed to redo the pens: delete a result file and run again.

%% Run control

testNumbers = 2;        % which writing tests (test 2: the directed stroke test used in the paper)
rerunDone   = false;    % true: recompute images that already have a result file
saveFigures = false;    % per-image pressed-nib SVG next to the result file
nWorkers    = 6;

%% Run

rootDir = fileparts(mfilename('fullpath'));
addpath(fullfile(rootDir, 'nib_finder'));
addpath(fullfile(rootDir, 'helpers'));
if ~exist(fullfile(rootDir, 'results'), 'dir'), mkdir(fullfile(rootDir, 'results')); end

T = findPenNibs(testNumbers, rerunDone, saveFigures, nWorkers);
writetable(T(:, setdiff(T.Properties.VariableNames, {'resultFile'}, 'stable')), fullfile(rootDir, 'results', 'pen_nibs.csv'));
disp(T(:, {'label', 'pen', 'chewed', 'aspect', 'alphaDeg', 'alphaCi95Deg', 'widthDispersion', 'lengthMm', 'thicknessMm', 'nPoints'}))
