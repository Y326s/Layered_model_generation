function [depths, clearance] = interface_geometry(p, x, z)
% INTERFACE_GEOMETRY Evaluate interfaces and optionally distance to a point.
%   Depths have one row per interface and one column per query x.

    if ~isfield(p, 'interface_z')
        depths = p.zic(:) + p.m(:) .* (x(:).' - p.xc);
        if nargout > 1
            clearance = abs(depths - z) ./ hypot(1, p.m(:));
        end
        return
    end

    % Linear interpolation defines the geometry between the sampled columns.
    depths = interp1(p.interface_x, p.interface_z.', x(:), 'linear', 'extrap').';
    if nargout > 1
        dx = diff(p.interface_x);
        dz = diff(p.interface_z, 1, 2);
        rx = x - p.interface_x(1:end-1);
        rz = z - p.interface_z(:, 1:end-1);
        t = (rx .* dx + rz .* dz) ./ (dx.^2 + dz.^2);
        t = max(0, min(1, t));
        clearance = min(hypot(rx - t .* dx, rz - t .* dz), [], 2);
    end
end
