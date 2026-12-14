function d = lineAngleDifference(theta1, theta2)
%LINEANGLEDIFFERENCE Unoriented angular difference between line directions.
%
% d = lineAngleDifference(theta1, theta2)
%
% Returns values in [0, pi/2], where 0 means parallel as lines.

d = abs(wrapToPiLocal(theta1 - theta2));
d = min(d, pi - d);
end