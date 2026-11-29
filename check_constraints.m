function valid = check_constraints(p, cfg)
% CHECK_CONSTRAINTS  Accept/reject a sampled model.
%   - interfaces keep their order with at least hmin vertical separation
%     (checked at both ends of each linear segment)
%   - optionally, every interface crosses the visible domain
%   - the model center keeps the required perpendicular interface clearance

    nI = numel(p.zic);
    if nI == 0
        valid = true;
        return
    end

    if isfield(p, 'interface_z')
        gaps = diff(p.interface_z, 1, 1);
        ordered = all(gaps(:) >= p.hmin & gaps(:) > 0);
        visible = ~cfg.layer.require_visible || ...
            all(max(p.interface_z, [], 2) >= p.zmin & min(p.interface_z, [], 2) <= p.zmax);
        [~, clearance] = interface_geometry(p, p.xc, p.zc);
        valid = ordered && visible && all(clearance >= cfg.layer.min_center_clearance);
        return
    end

    zL = p.zic + p.m * (p.xmin - p.xc);   % depth at left edge
    zR = p.zic + p.m * (p.xmax - p.xc);   % depth at right edge

    ordered = all(diff(zL) >= p.hmin & diff(zL) > 0) && ...
              all(diff(zR) >= p.hmin & diff(zR) > 0);

    visible = true;
    if cfg.layer.require_visible
        visible = all(max(zL, zR) >= p.zmin & min(zL, zR) <= p.zmax);
    end

    center_clearance = abs(p.zic - p.zc) ./ hypot(1, p.m);
    valid = ordered && visible && all(center_clearance >= cfg.layer.min_center_clearance);
end
