function map = iris(n)
%IRIS Colormap: a cosine sweep through red, orange, yellow, green, teal, blue.
%   map = iris(n) returns an n x 3 colormap (default: the current figure's
%   colormap length, 64 when there is none). Each channel is (cos(theta) + 1) / 2
%   with the channels offset by a third of a turn, theta running from 0 to
%   4*pi/3 so that the sweep stops at blue instead of returning to red. The
%   website (docs/index.html) reproduces the same function in JavaScript.

if nargin < 1 || isempty(n)
    f = get(groot, 'CurrentFigure');
    if isempty(f), n = 64; else, n = size(get(f, 'Colormap'), 1); end
end
t = linspace(0, 1, n).';
theta = t * (2*pi - 2*pi/3);
map = [(cos(theta) + 1) / 2, (cos(theta - 2*pi/3) + 1) / 2, (cos(theta - 4*pi/3) + 1) / 2];
end
