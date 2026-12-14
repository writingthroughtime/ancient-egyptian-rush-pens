function [recon, stats] = evaluateFragmentGraphReconstruction(fg, bw, mode)
%EVALUATEFRAGMENTGRAPHRECONSTRUCTION Render fg to a mask and compare to bw.

if nargin < 3
    mode = 'pointwise_radius';
end

recon = renderFragmentGraphMask(fg, size(bw), mode);

bw = logical(bw);
recon = logical(recon);

tp = nnz(recon & bw);
tn = nnz(~recon & ~bw);
fp = nnz(recon & ~bw);
fn = nnz(~recon & bw);

origArea = nnz(bw);
unionArea = nnz(recon | bw);

stats = struct;
stats.tp = tp;
stats.tn = tn;
stats.fp = fp;
stats.fn = fn;

% Symmetric pixel error
stats.errorArea = fp + fn;

% Normalize by original area so signs are comparable
stats.errorFrac = (fp + fn) / max(origArea, 1);

% Useful component-wise versions
stats.fpFrac = fp / max(origArea, 1);
stats.fnFrac = fn / max(origArea, 1);

% Old-style SSE if still desired
stats.sse = fp + fn;

% Overlap metrics
stats.precision = tp / max(tp + fp, 1);
stats.recall = tp / max(tp + fn, 1);
stats.f1 = 2 * stats.precision * stats.recall / max(stats.precision + stats.recall, eps);
stats.iou = tp / max(unionArea, 1);
end