function [coreStrokes, stages] = findCoreStrokes(bw, params)
%FINDCORESTROKES The deterministic core-stroke pipeline of step 1, as a function.
%   coreStrokes = findCoreStrokes(bw)
%   coreStrokes = findCoreStrokes(bw, params)
%   [coreStrokes, stages] = findCoreStrokes(...)
%
%   bw is a logical ink mask ALREADY in the page frame (y up: flip before
%   calling if the image came in row-down) and already padded so that no ink
%   touches the border. The function skeletonises, builds the edge pool with
%   hole boundaries, builds and scores the skeleton graph, sets validity,
%   builds the fragment graph and heals endpoints then midpoints. It returns
%   the same coreStrokes struct that step_1_find_core_strokes.m saves, minus
%   signFileName. No figures.
%
%   params (all optional, defaults are step 1's):
%       boundarySigma, boundaryHalfWindow, skelParams, scoreParams,
%       scoreMax, minRunLen
%
%   stages (only computed when asked for; used by the diagnostic figures)
%       .initial       fg, recon, eval before any repair
%       .healEndpoints fg, recon, eval after the first repair

if nargin < 2, params = struct; end

boundarySigma      = getOr(params, 'boundarySigma', 2);
boundaryHalfWindow = getOr(params, 'boundaryHalfWindow', 20);
scoreMax           = getOr(params, 'scoreMax', 0.5);
minRunLen          = getOr(params, 'minRunLen', 4);

skelParams = getOr(params, 'skelParams', struct( ...
    'sectionSmoothSigma', 2, 'sectionHalfWindow', 8, ...
    'minSectionLength', 3, 'branchDilateRadius', 1));

scoreParams = getOr(params, 'scoreParams', struct( ...
    'radiusTolMin', 1.5, 'radiusTolFrac', 0.30, ...
    'wRadius', 1.0, 'wNormal', 2.0, 'wTangent', 0.5, ...
    'maxNormalErr', 0.75, 'maxTangentErr', 0.90, ...
    'requireBothSides', true));

bw = logical(bw);

%% Basic geometry

d = bwdist(~bw);
s = double(bwskel(bw));

%% Global edge pool from all boundaries, holes included

B = bwboundaries(bw, 'holes');

e          = [];
theta      = [];
edgeCompId = [];

for iComp = 1:numel(B)
    ei = B{iComp} * [0 1; 1 0];                        % [row col] -> [x y]
    ei = smoothClosedCurve(ei, boundarySigma);
    thetai = localBoundaryAngle(ei, boundaryHalfWindow);

    e          = [e; ei];                                        %#ok<AGROW>
    theta      = [theta; thetai];                                %#ok<AGROW>
    edgeCompId = [edgeCompId; iComp * ones(size(ei,1),1)];      %#ok<AGROW>
end

%% Skeleton graph, scored against the boundary

skg = buildSkeletonGraph(logical(s), d, skelParams);
skg = scoreSkeletonGraphAgainstBoundary(skg, e, theta, d, scoreParams);
skg = initializeSectionValidity(skg, scoreMax);

%% Fragment graph, then the two deterministic repairs

wantStages = nargout > 1;
stages     = struct();

fg = buildFragmentGraph(skg, scoreMax, minRunLen);
if wantStages
    [r, ev] = evaluateFragmentGraphReconstruction(fg, bw, 'pointwise_radius');
    stages.initial = struct('fg', fg, 'recon', r, 'eval', ev);
end

skg = healEndpoints(skg, fg);
fg  = buildFragmentGraph(skg, scoreMax, minRunLen);
if wantStages
    [r, ev] = evaluateFragmentGraphReconstruction(fg, bw, 'pointwise_radius');
    stages.healEndpoints = struct('fg', fg, 'recon', r, 'eval', ev);
end

skg = healMidpoints(skg, fg);
fg  = buildFragmentGraph(skg, scoreMax, minRunLen);

[recon, evalStats] = evaluateFragmentGraphReconstruction(fg, bw, 'pointwise_radius');

%% Pack

coreStrokes = struct();
coreStrokes.bw         = bw;
coreStrokes.d          = d;
coreStrokes.s          = s;
coreStrokes.e          = e;
coreStrokes.theta      = theta;
coreStrokes.edgeCompId = edgeCompId;
coreStrokes.skg        = skg;
coreStrokes.fg         = fg;
coreStrokes.recon      = recon;
coreStrokes.eval       = evalStats;
coreStrokes.scoreMax   = scoreMax;
coreStrokes.minRunLen  = minRunLen;
coreStrokes.params     = struct('boundarySigma', boundarySigma, ...
    'boundaryHalfWindow', boundaryHalfWindow, 'skelParams', skelParams, ...
    'scoreParams', scoreParams);

end

function v = getOr(s, name, default)
if isfield(s, name) && ~isempty(s.(name))
    v = s.(name);
else
    v = default;
end
end
