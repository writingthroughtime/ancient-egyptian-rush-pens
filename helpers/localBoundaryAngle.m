function theta = localBoundaryAngle(e, halfWindow)
%LOCALBOUNDARYANGLE Estimate directed local tangent angle on a closed boundary.
%
% theta = localBoundaryAngle(e, halfWindow)
%
% Inputs
%   e           Nx2 array of boundary points [x y]
%   halfWindow  number of points on each side to include
%
% Output
%   theta       Nx1 vector of directed tangent angles in radians, in [-pi, pi]
%
% Notes
%   - The boundary is treated as closed, so indexing wraps around.
%   - The angle follows the point ordering in e.
%   - This returns a directed tangent, not an unoriented line angle.

n = size(e,1);
theta = zeros(n,1);

for i = 1:n
    i1 = mod(i - halfWindow - 1, n) + 1;
    i2 = mod(i + halfWindow - 1, n) + 1;

    v = e(i2,:) - e(i1,:);

    % Fallback in case of duplicated points or degenerate local neighborhood
    if all(v == 0)
        i1 = mod(i - 1 - 1, n) + 1;
        i2 = mod(i + 1 - 1, n) + 1;
        v = e(i2,:) - e(i1,:);
    end

    theta(i) = atan2(v(2), v(1));
end

% Unwrap so the angle evolves smoothly along the contour
theta = unwrap(theta);

% Wrap back to [-pi, pi]
theta = atan2(sin(theta), cos(theta));

end