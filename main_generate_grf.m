%% Generate layered resistivity models with Gaussian random field interfaces
clear; clc;
% close all;

cfg = config_default();
cfg.name = 'grf';
cfg.n_models = 1000;
cfg.seed = 1;                    % Nonnegative integer for reproducibility; [] uses the current RNG state
cfg.layer.zc_range = [-25 25];
cfg.layer.theta_range = [-15 15];  % baseline tilt
cfg.layer.grf.sigma = 5;          % prior standard deviation in cfg.len_unit
cfg.layer.grf.length_scale = 10;   % correlation length in cfg.len_unit

cfg = finalize_config(cfg);
ds = generate_models(cfg);
