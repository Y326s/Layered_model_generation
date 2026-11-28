function cfg = config_hdd()
% CONFIG_HDD  Near-surface HDD (horizontal directional drilling) preset.
%
%   Starts from config_default and overrides it. Lengths are entered in FEET
%   (cfg.len_unit = 'ft') and converted to metres by finalize_config.m;
%   plots are labelled in feet.
%
%   Layer 1 (z < 0 ft) is air, layers 2-3 are soil. Two highly conductive
%   pipes are added as isolated anomalies.

    cfg = config_default();

    cfg.name     = 'hdd';
    cfg.len_unit = 'ft';
    cfg.len2m    = 0.3048;
    in = 1/12;                 % inch -> ft, for readability below

    cfg.n_models = 1;
    cfg.grid.Nx  = 1001;
    cfg.grid.Nz  = 751;
    cfg.grid.cell_centered = false;

    cfg.domain.xc    = 0;
    cfg.domain.xsize = 40;
    cfg.domain.zmin  = -15;
    cfg.domain.zmax  = 10;

    cfg.layer.n_layers    = 3;
    cfg.layer.hmin        = 0;
    cfg.layer.min_center_clearance = 0; % fixed ground surface is 2.5 ft from center
    cfg.layer.zc_range    = [250 800];  % original fallback if fixed depths are cleared
    cfg.layer.zc_fixed    = [0 9];      % ground surface at 0 ft, interface at 9 ft
    cfg.layer.theta_fixed = [0 0];      % flat; use [] (or NaN) to sample theta_range
    cfg.layer.theta_range = [-30 30];
    cfg.layer.rho_fixed   = [1e4 NaN NaN];  % air fixed, soil layers sampled
    % cfg.layer.rho_fixed = [1e4 10 10];    % original HDD values

    % Pipes (rho = 1e-6 ohm-m)
    cfg.anomalies = make_anomaly();
    cfg.anomalies(end+1) = make_anomaly('circle', 'xc', 0, 'zc', 6, ...
                                        'r', 3*in, 'rho', 1e-6);
    cfg.anomalies(end+1) = make_anomaly('rect', 'xc', -8, 'zc', 2.5, ...
                                        'w', 8*in, 'h', 12*in, 'rho', 1e-6);

    cfg.out.gray_range = [1e-6 1e4];
    cfg.plot.clim       = [-6 4];
end
