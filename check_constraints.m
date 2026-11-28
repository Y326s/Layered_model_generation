function valid = check_constraints(p, cfg)
% CHECK_CONSTRAINTS  Accept/reject a sampled model.
%   - interfaces keep their order with at least hmin vertical separation
%     (checked at both side edges; interfaces are straight lines, so this
%     holds across the whole domain)
%   - optionally, every interface crosses the visible domain
%   - the model center keeps the required perpendicular interface clearance

    nI = numel(p.zic);
    if nI == 0
        valid = true;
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
