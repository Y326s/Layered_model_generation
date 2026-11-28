function cfg = config_default()
% CONFIG_DEFAULT  Default (generic / "vanilla") layered-model settings.
%
%   All lengths below are given in cfg.len_unit and converted to SI (m)
%   by finalize_config.m. The default preset works directly in metres.
%   z axis points DOWNWARDS.
%
%   Copy this file (or override fields in main_generate.m) to make a new
%   preset. See config_hdd.m for an example in feet with anomalies.

    cfg.name     = 'default';
    cfg.len_unit = 'm';        % unit of every length in this file
    cfg.len2m    = 1;          % factor to convert len_unit -> m
    cfg.seed     = [2];         % [] = random; integer = reproducible run

    % ---------------- Model set -------------------------------------------
    cfg.n_models = 1000;         % number of models to generate

    % ---------------- Grid (number of samples) ----------------------------
    cfg.grid.Nx = 128;
    cfg.grid.Nz = 128;
    cfg.grid.cell_centered = true;

    % ---------------- Domain ----------------------------------------------
    % In the cell-centered grid, these bounds locate the outermost centers.
    cfg.domain.xc    = 0;
    cfg.domain.xsize = 60;
    cfg.domain.zmin  = -30;
    cfg.domain.zmax  = 30;

    % ---------------- Layers ----------------------------------------------
    % N layers -> N-1 straight interfaces z_k(x) = zc_k + tan(theta_k)*(x - xc)
    cfg.layer.n_layers = 3;

    % Minimum vertical separation between adjacent interfaces
    % (enforced at both side edges of the domain, hence everywhere).
    cfg.layer.hmin = 3;
    cfg.layer.min_center_clearance = 0.5;  % perpendicular distance to every interface

    % Interface depth at x = xc, sampled inside this range.
    cfg.layer.zc_range = [-30 30];
    cfg.layer.zc_fixed = [];   % e.g. [-10 10] to fix all interface depths

    % Interface tilt angle (deg), sampled uniformly inside this range.
    cfg.layer.theta_range = [-30 30];
    cfg.layer.theta_fixed = [];% 1x(N-1); NaN entries are still sampled

    % Layer resistivity (ohm-m), sampled inside this range.
    cfg.layer.rho_range = [0.1 1000];
    cfg.layer.rho_dist  = 'log';   % 'log' (log-uniform) | 'linear'
    cfg.layer.rho_fixed = [];      % 1xN; NaN entries are still sampled

    % Model must keep every interface visible inside the domain
    cfg.layer.require_visible = true;
    cfg.layer.max_tries       = 1000;

    % ---------------- Isolated anomalies ----------------------------------
    % Painted on top of the layered background, in order. Build entries with
    % make_anomaly, e.g.
    %   cfg.anomalies(end+1) = make_anomaly('circle', 'xc',0, 'zc',10, 'r',2, 'rho',1e-6);
    %   cfg.anomalies(end+1) = make_anomaly('rect',   'xc',-10, 'zc',5, 'w',4, 'h',2, 'rho',1e3);
    cfg.anomalies = make_anomaly();   % empty

    % ---------------- Output ----------------------------------------------
    cfg.out.dir            = fullfile(fileparts(mfilename('fullpath')), 'output');
    cfg.out.save_layered_h5 = true;  % layered_00001.h5, layered_00002.h5, ...
    cfg.out.save_ys_h5     = false;  % optional batch HDF5
    cfg.out.save_shubin_h5 = false;  % optional legacy Shubin HDF5
    cfg.out.save_png       = false;  % grayscale image of each model
    cfg.out.gray_range     = [0.1 1000];  % rho mapped to 0..255 (log scale)
    cfg.out.save_mat       = false;  % MATLAB workspace dump
    cfg.out.save_fig       = true;   % all_models_<ts>.png overview

    % ---------------- Plot ------------------------------------------------
    cfg.plot.show       = true;
    cfg.plot.clim       = log10([0.1 1000]);  % common log10(rho) color range; [] = auto
end
