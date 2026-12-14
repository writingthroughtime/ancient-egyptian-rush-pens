function name = nibModelName(nibFit)
%NIBMODELNAME The model name of a fitted nib struct.
%   name = nibModelName(nibFit)
%
%   Returns nibFit.model when present. Older fits without that field are
%   identified by their parameter fields.

if isfield(nibFit, 'model')
    name = string(nibFit.model);
elseif isfield(nibFit, 'a') && isfield(nibFit, 'b')
    name = "ellipse";
elseif isfield(nibFit, 'beadAlong')
    name = "edgeEllipse";
elseif isfield(nibFit, 'edgeWidth') && isfield(nibFit, 'inkSpread')
    name = "stadium";
elseif isfield(nibFit, 'radius') && isfield(nibFit, 'halfAngleDeg')
    name = "lunula";
elseif isfield(nibFit, 'length') && isfield(nibFit, 'thickness')
    name = "rectangle";
else
    name = "";
end

end
