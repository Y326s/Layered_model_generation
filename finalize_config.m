function cfg = finalize_config(cfg)
% FINALIZE_CONFIG  Validate cfg and convert every length to SI (m).
%   Call exactly once, after all overrides.

    if isfield(cfg, 'is_si') && cfg.is_si
        error('finalize_config: cfg has already been converted to SI.');
    end
    s = cfg.len2m;

    % ---- lengths -> m
    for f = {'xc','xsize','zmin','zmax'}
        cfg.domain.(f{1}) = cfg.domain.(f{1}) * s;
    end
    cfg.layer.hmin     = cfg.layer.hmin * s;
    if ~isfield(cfg.layer, 'min_center_clearance')
        cfg.layer.min_center_clearance = 0;
    end
    validateattributes(cfg.layer.min_center_clearance, {'numeric'}, ...
                       {'real', 'finite', 'scalar', 'nonnegative'});
    cfg.layer.min_center_clearance = cfg.layer.min_center_clearance * s;
    cfg.layer.zc_range = cfg.layer.zc_range * s;
    cfg.layer.zc_fixed = cfg.layer.zc_fixed * s;
    if isfield(cfg, 'tool_position')
        validateattributes(cfg.tool_position, {'numeric'}, {'real', 'finite', 'numel', 2});
        cfg.tool_position = reshape(double(cfg.tool_position), 1, 2) * s;
    end
    for k = 1:numel(cfg.anomalies)
        for f = {'xc','zc','r','w','h'}
            cfg.anomalies(k).(f{1}) = cfg.anomalies(k).(f{1}) * s;
        end
    end
    cfg.is_si = true;

    if isfield(cfg.layer, 'grf')
        validateattributes(cfg.layer.grf.sigma, {'numeric'}, ...
                           {'real', 'finite', 'scalar', 'nonnegative'});
        validateattributes(cfg.layer.grf.length_scale, {'numeric'}, ...
                           {'real', 'finite', 'scalar', 'positive'});
        validateattributes(cfg.grid.Nx, {'numeric'}, {'scalar', 'integer', '>=', 2});
        assert(isfinite(cfg.domain.xsize) && cfg.domain.xsize > 0, ...
               'GRF geometry needs a positive finite horizontal extent.');
        cfg.layer.grf.sigma = cfg.layer.grf.sigma * s;
        cfg.layer.grf.length_scale = cfg.layer.grf.length_scale * s;
        if isfield(cfg, 'tool_position')
            assert(abs(cfg.tool_position(1) - cfg.domain.xc) <= cfg.domain.xsize/2, ...
                   'GRF tool x must be within the sampled horizontal domain.');
        end
    end

    % ---- checks
    L  = cfg.layer;
    nL = L.n_layers;
    nI = nL - 1;
    assert(nL >= 1 && nL == round(nL), 'n_layers must be a positive integer.');
    assert(cfg.domain.zmax > cfg.domain.zmin, 'domain.zmax must exceed zmin.');
    if isfield(cfg.grid, 'cell_centered') && cfg.grid.cell_centered
        assert(cfg.grid.Nx >= 2 && cfg.grid.Nz >= 2, ...
               'A cell-centered grid needs at least two centers per axis.');
        assert(cfg.domain.xsize > 0, 'domain.xsize must be positive.');
    end
    assert(L.hmin >= 0, 'layer.hmin must be >= 0.');
    assert(all(L.rho_range > 0) && L.rho_range(2) >= L.rho_range(1), ...
           'layer.rho_range must be positive and increasing.');
    assert(L.theta_range(2) >= L.theta_range(1), 'theta_range must be increasing.');
    assert(all(abs(L.theta_range) < 90), 'theta_range must stay within (-90, 90) deg.');
    if ~isempty(L.rho_fixed)
        assert(numel(L.rho_fixed) == nL, 'layer.rho_fixed needs %d entries.', nL);
    end
    if ~isempty(L.theta_fixed)
        assert(numel(L.theta_fixed) == nI, 'layer.theta_fixed needs %d entries.', nI);
    end
    if ~isempty(L.zc_fixed)
        assert(numel(L.zc_fixed) == nI, 'layer.zc_fixed needs %d entries.', nI);
    elseif nI > 0
        assert(diff(L.zc_range) >= (nI-1)*L.hmin, ...
            'zc_range is too narrow for %d interfaces separated by hmin.', nI);
    end
end
