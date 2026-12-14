function [xy, xyTrue] = nibModelOutline(nibFit)
%NIBMODELOUTLINE The outline of a fitted nib model, as a closed polyline.
%   [xy, xyTrue] = nibModelOutline(nibFit)
%
%   xy is the outline that the edge offsets measure: for the centrally
%   symmetric models (ellipse, stadium, rectangle, edge plus elliptical bead)
%   the shape itself, for the lunula (circular segment) its central symmetrisation
%   (the offsets are half-widths about the skeleton, so they see only that).
%   xyTrue is the physical shape, which differs from xy only for the lunula:
%   the lunula is drawn with its extents centred on the origin, the flat
%   side toward alphaDeg.

alpha = deg2rad(nibFit.alphaDeg);
u = [cos(alpha),  sin(alpha)];
v = [-sin(alpha), cos(alpha)];

switch nibModelName(nibFit)

    case "ellipse"
        t  = linspace(0, 2*pi, 361).';
        xy = nibFit.a * cos(t) * u + nibFit.b * sin(t) * v;
        xyTrue = xy;

    case "stadium"
        xy = segmentPlusDisc(nibFit.edgeWidth / 2, nibFit.inkSpread, nibFit.inkSpread, u, v);
        xyTrue = xy;

    case "edgeEllipse"
        xy = segmentPlusDisc(nibFit.edgeWidth / 2, nibFit.beadAlong, nibFit.beadAcross, u, v);
        xyTrue = xy;

    case "rectangle"
        p = nibFit.length / 2;  q = nibFit.thickness / 2;
        corners = [p, q; -p, q; -p, -q; p, -q; p, q];
        xy = corners(:,1) * u + corners(:,2) * v;
        xyTrue = xy;

    case "lunula"
        R   = nibFit.radius;
        phi = deg2rad(nibFit.halfAngleDeg);
        c   = R * cos(phi);
        % the true lunula: arc over |psi| >= phi, then the chord back; the
        % circle centre is shifted so the extent along u is centred on 0
        t      = linspace(phi, 2*pi - phi, 241).';
        shift  = -(c - R) / 2;
        xyTrue = (R * cos(t) - shift) * u + R * sin(t) * v;
        xyTrue = [xyTrue; xyTrue(1, :)];
        % the symmetrisation: Minkowski average of the lunula and its
        % reflection, the convex hull of all (p - q) / 2
        P  = xyTrue(1:end-1, 1:2);
        D  = reshape(permute(P, [1 3 2]) - permute(P, [3 1 2]), [], 2) / 2;
        K  = convhull(D(:,1), D(:,2));
        xy = D(K, :);

    otherwise
        error('nibModelOutline:unknownModel', 'Not a recognised nib model.');
end

end


function xy = segmentPlusDisc(halfW, m1, m2, u, v)
% a straight edge of half-length halfW along u, dilated by an ellipse with
% semi-axes m1 along u and m2 along v (a disc when m1 = m2)
tRight = linspace(-pi/2,  pi/2, 91).';
tLeft  = linspace( pi/2, 3*pi/2, 91).';
capRight =  halfW * u + m1 * cos(tRight) * u + m2 * sin(tRight) * v;
capLeft  = -halfW * u + m1 * cos(tLeft)  * u + m2 * sin(tLeft)  * v;
xy = [capRight; capLeft; capRight(1, :)];
end
