function mask = stampDisk(mask, x, y, radius)
%STAMPDISK Stamp a filled disk into a binary image.
%
% Robust to non-scalar / NaN / out-of-bounds inputs: the centre and radius are
% coerced to scalars (so the stamped patch and the disk mask are always the same
% size), and empty or invalid ranges are skipped.

x      = x(1);
y      = y(1);
radius = radius(1);

if ~isfinite(radius) || radius < 0 || ~isfinite(x) || ~isfinite(y)
    return
end

r  = max(0, round(radius));
cx = round(x);
cy = round(y);

xMin = max(1, cx - r);
xMax = min(size(mask,2), cx + r);
yMin = max(1, cy - r);
yMax = min(size(mask,1), cy + r);

if xMin > xMax || yMin > yMax
    return
end

[xg, yg] = meshgrid(xMin:xMax, yMin:yMax);
diskMask = (xg - cx).^2 + (yg - cy).^2 <= radius.^2;

mask(yMin:yMax, xMin:xMax) = mask(yMin:yMax, xMin:xMax) | diskMask;
end
