%% Layered resistivity model generator - entry point
%  1) pick a preset   2) override any field   3) run
%  Presets: config_default.m (generic, SI)  |  config_hdd.m (HDD, input in ft)
clear; clc;

preset = 'default';           % 'default' | 'hdd'

switch preset
    case 'default', cfg = config_default();
    case 'hdd',     cfg = config_hdd();
    otherwise, error('Unknown preset "%s".', preset);
end

% ---- overrides (lengths in cfg.len_unit) -------------------------------
% cfg.n_models           = 24;
% cfg.layer.n_layers     = 4;
% cfg.layer.hmin         = 3;
% cfg.layer.min_center_clearance = 1;  % perpendicular distance in cfg.len_unit
% cfg.layer.theta_range  = [-20 20];
% cfg.layer.rho_range    = [0.1 1000];
% cfg.anomalies(end+1)   = make_anomaly('circle', 'xc',0, 'zc',10, 'r',2, 'rho',1e-6);
% cfg.out.save_shubin_h5 = true;  % optional legacy format
% cfg.seed               = 1;

cfg = finalize_config(cfg);   % validate + convert lengths to m
ds  = generate_models(cfg);
