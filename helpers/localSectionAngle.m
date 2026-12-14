function theta = localSectionAngle(xy, halfWindow, isLoop)
%LOCALSECTIONANGLE Estimate directed tangent angle along a section.
%
% theta = localSectionAngle(xy, halfWindow, isLoop)

if nargin < 3
    isLoop = false;
end

n = size(xy,1);
theta = zeros(n,1);

for i = 1:n
    if isLoop
        i1 = mod(i - halfWindow - 1, n) + 1;
        i2 = mod(i + halfWindow - 1, n) + 1;
        v = xy(i2,:) - xy(i1,:);
    else
        i1 = max(1, i-halfWindow);
        i2 = min(n, i+halfWindow);

        if i1 == 1
            i2 = min(n, 1 + 2*halfWindow);
        end
        if i2 == n
            i1 = max(1, n - 2*halfWindow);
        end

        v = xy(i2,:) - xy(i1,:);
    end

    if all(abs(v) < eps)
        if i > 1 && i < n
            v = xy(i+1,:) - xy(i-1,:);
        elseif i < n
            v = xy(i+1,:) - xy(i,:);
        else
            v = xy(i,:) - xy(i-1,:);
        end
    end

    theta(i) = atan2(v(2), v(1));
end

theta = unwrap(theta);
theta = atan2(sin(theta), cos(theta));
end