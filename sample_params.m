function p = sample_params(cfg)
% SAMPLE_PARAMS  Draw one random layered model from cfg (SI units).
%
%   Interface k (k = 1..N-1):  z_k(x) = p.zic(k) + p.m(k) * (x - p.xc)

    D  = cfg.domain;
    L  = cfg.layer;
    nL = L.n_layers;
    nI = nL - 1;

    % ---- domain
    p.xc    = D.xc;
    p.xsize = D.xsize;
    p.xmin  = D.xc - D.xsize/2;
    p.xmax  = D.xc + D.xsize/2;
    p.zmin  = D.zmin;
    p.zmax  = D.zmax;
    p.zc    = (D.zmin + D.zmax)/2;
    p.zsize = D.zmax - D.zmin;
    p.hmin  = L.hmin;
    p.n_layers = nL;

    % ---- tilt angles (deg)
    theta = L.theta_range(1) + diff(L.theta_range) * rand(1, nI);
    if ~isempty(L.theta_fixed)
        tf = L.theta_fixed(:).';
        theta(~isnan(tf)) = tf(~isnan(tf));
    end
    p.theta = theta;
    p.m     = tand(theta);

    % ---- interface depths at x = xc
    if ~isempty(L.zc_fixed)
        zic = sort(L.zc_fixed(:).');
    else
        % sorted uniform draws, then shifted so neighbours are >= hmin apart
        span = diff(L.zc_range) - (nI-1)*L.hmin;
        zic  = sort(L.zc_range(1) + span * rand(1, nI)) + (0:nI-1)*L.hmin;
    end
    p.zic = zic;

    % ---- layer resistivities (ohm-m)
    a = L.rho_range(1);  b = L.rho_range(2);
    switch lower(L.rho_dist)
        case 'log',    rho = 10.^(log10(a) + (log10(b) - log10(a)) * rand(1, nL));
        case 'linear', rho = a + (b - a) * rand(1, nL);
        otherwise, error('Unknown layer.rho_dist "%s".', L.rho_dist);
    end
    if ~isempty(L.rho_fixed)
        rf = L.rho_fixed(:).';
        rho(~isnan(rf)) = rf(~isnan(rf));
    end
    p.rho = rho;
end
