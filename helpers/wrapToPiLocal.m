function a = wrapToPiLocal(a)
%WRAPTOPILOCAL Wrap angles to [-pi, pi].
a = atan2(sin(a), cos(a));
end