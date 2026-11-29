%% Fixed-geometry layered resistivity sweep
clear; clc;

cfg = config_default();
cfg.name = 'resistivity_sweep';
cfg.seed = [];

% Interfaces are listed from top to bottom. Depths are measured at x = xc
% in cfg.len_unit. Positive dip deepens the interface toward the right.
cfg.layer.zc_fixed = [-5, 15];
cfg.layer.theta_fixed = [10, -20];

% One list per layer, top to bottom, in ohm-m. Model i takes entry i
% from every list. Repeat values in a list to hold that layer constant.
rho_top = [5, 10, 20, 40];
rho_middle = [20, 40, 80, 160];
rho_bottom = [100, 150, 225, 350];
rho_lists = {rho_top, rho_middle, rho_bottom};

cfg.layer.n_layers = numel(rho_lists);
n_models = numel(rho_lists{1});
rho_series = zeros(n_models, cfg.layer.n_layers);
for layer = 1:cfg.layer.n_layers
    validateattributes(rho_lists{layer}, {'numeric'}, ...
        {'vector', 'real', 'finite', 'positive', 'nonempty', 'numel', n_models}, ...
        mfilename, sprintf('resistivity list for layer %d', layer));
    rho_series(:, layer) = rho_lists{layer}(:);
end
cfg.layer.rho_range = [min(rho_series(:)), max(rho_series(:))];

cfg = finalize_config(cfg);
ds = generate_models(cfg, rho_series);
