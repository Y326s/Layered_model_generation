function ds = generate_models(cfg, rho_series)
% GENERATE_MODELS  Sample, build, plot and save a set of layered models.
%   cfg must come from finalize_config (SI units). Returns the data set ds.

    % Each row of rho_series specifies one model, with columns top to bottom.
    run_timer = tic;
    is_sweep = nargin == 2;
    use_grf = isfield(cfg.layer, 'grf');
    if is_sweep
        assert(~use_grf, 'GRF geometry is supported by the random generator entry point.');
        n_interfaces = cfg.layer.n_layers - 1;
        validateattributes(rho_series, {'numeric'}, ...
            {'2d', 'ncols', cfg.layer.n_layers, 'real', 'finite', 'positive', 'nonempty'});
        validateattributes(cfg.layer.zc_fixed, {'numeric'}, ...
            {'real', 'finite', 'numel', n_interfaces});
        validateattributes(cfg.layer.theta_fixed, {'numeric'}, ...
            {'real', 'finite', 'numel', n_interfaces, '>', -90, '<', 90});
        assert(all(diff(cfg.layer.zc_fixed(:)) > 0), ...
               'Fixed interface depths must be in increasing order.');
        fixed_model = sample_params(cfg);
        assert(check_constraints(fixed_model, cfg), ...
               'Fixed geometry violates the layer spacing, visibility, or center clearance constraints.');
        cfg.n_models = size(rho_series, 1);
        cfg.layer.rho_dist = 'explicit';
    end
    if ~isempty(cfg.seed), rng(cfg.seed); end
    if ~exist(cfg.out.dir, 'dir'), mkdir(cfg.out.dir); end

    ts = char(datetime('now', 'Format', 'MMddyy_HHmmss'));
    seed = -1;
    if ~isempty(cfg.seed), seed = cfg.seed; end
    folder_name = sprintf('modelset_%s_%d', ts, seed);
    base_dir = cfg.out.dir;
    run_dir = fullfile(base_dir, folder_name);
    suffix = 0;
    while true
        [ok, msg, msg_id] = mkdir(run_dir);
        if ~ok, error('Could not create output folder: %s', msg); end
        if isempty(msg_id), break; end
        suffix = suffix + 1;
        run_dir = fullfile(base_dir, sprintf('%s_%d', folder_name, suffix));
    end
    Nm = cfg.n_models;
    save_layered = ~isfield(cfg.out, 'save_layered_h5') || cfg.out.save_layered_h5;
    if save_layered
        model_dir = fullfile(run_dir, 'h5');
        [ok, msg] = mkdir(model_dir);
        if ~ok, error('Could not create the HDF5 folder: %s', msg); end
        manifest = repmat(struct('id', 0, 'file', '', 'parameters', struct(), ...
                                 'sha256_Rh', ''), 1, Nm);
        tool_layer2_count = 0;
    end
    Nx = cfg.grid.Nx;
    Nz = cfg.grid.Nz;
    nL = cfg.layer.n_layers;
    nI = nL - 1;

    % ---- grid sample locations (identical for every model)
    D = cfg.domain;
    x = linspace(D.xc - D.xsize/2, D.xc + D.xsize/2, Nx);
    z = linspace(D.zmin, D.zmax, Nz);
    [XX, ZZ] = meshgrid(x, z);

    % Factor the squared-exponential covariance once for the entire run.
    if use_grf && nI > 0
        g = cfg.layer.grf;
        separation = (x(:) - x) / g.length_scale;
        correlation = exp(-0.5 * separation.^2);
        % A small diagonal term stabilizes the nearly singular smooth kernel.
        factor = g.sigma * chol(correlation + 1e-12 * eye(Nx));
    end

    % ---- data set
    ds.cfg       = cfg;
    ds.ts        = ts;
    ds.out_dir   = run_dir;
    ds.x         = x;
    ds.z         = z;
    ds.XX        = XX;
    ds.ZZ        = ZZ;
    ds.rho_mg    = zeros(Nm, Nz, Nx);  % rho at grid sample locations
    ds.rho_layer = zeros(Nm, nL);      % rho of each layer, top -> bottom
    ds.size      = zeros(Nm, 2);       % xsize zsize
    ds.center    = zeros(Nm, 2);       % xc zc
    ds.zic       = zeros(Nm, nI);      % interface depth at x = xc
    ds.theta     = zeros(Nm, nI);      % interface tilt (deg)
    ds.slope     = zeros(Nm, nI);      % tan(theta)
    ds.model_elapsed_s = zeros(Nm, 1);
    if use_grf && nI > 0
        ds.interface_z = zeros(Nm, nI, Nx);
    end

    nr = 4;
    nc = 6;
    nPlot = min(Nm, nr * nc);
    make_overview = nPlot > 0 && (cfg.plot.show || cfg.out.save_fig);
    share_colorbar = ~isempty(cfg.plot.clim);
    if make_overview
        fig = figure('Name', ['Models (' cfg.name ')'], 'Units', 'pixels', ...
                     'Position', [100, 100, 1680, 1080], 'Visible', 'off');
        tiles = tiledlayout(fig, nr, nc, 'Padding', 'compact', 'TileSpacing', 'compact');
    end

    for ii = 1:Nm
        model_timer = tic;
        if is_sweep
            p = fixed_model;
            p.rho = rho_series(ii, :);
        else
            valid = false;
            for kk = 1:cfg.layer.max_tries
                p = sample_params(cfg);
                if use_grf && nI > 0
                    p.interface_x = x;
                    baseline = interface_geometry(p, x);
                    p.interface_z = baseline + randn(nI, Nx) * factor;
                end
                if check_constraints(p, cfg)
                    valid = true;
                    break
                end
            end
            if ~valid
                error('Failed to generate a valid model after %d attempts.', cfg.layer.max_tries);
            end
            fprintf('Model #%d: accepted after %d tries.\n', ii, kk);
        end

        [rho, region] = build_rho(p, XX, ZZ, cfg.anomalies);

        ds.rho_mg(ii, :, :)  = reshape(rho, [1, size(rho)]);
        ds.rho_layer(ii, :)  = p.rho;
        ds.size(ii, :)       = [p.xsize p.zsize];
        ds.center(ii, :)     = [p.xc p.zc];
        ds.zic(ii, :)        = p.zic;
        ds.theta(ii, :)      = p.theta;
        ds.slope(ii, :)      = p.m;
        if isfield(p, 'interface_z')
            ds.interface_z(ii, :, :) = reshape(p.interface_z, [1, nI, Nx]);
        end

        if make_overview && ii <= nPlot
            ax = nexttile(tiles, ii);
            plot_model(x, z, rho, p, cfg, ~share_colorbar);
            title(ax, sprintf('#%d', ii));
        end

        if cfg.out.save_png
            imwrite(rho2gray(rho, cfg.out.gray_range(1), cfg.out.gray_range(2)), ...
                    fullfile(run_dir, sprintf('rand_%dl_%s_%s_%d.png', nL, cfg.name, ts, ii)));
        end
        if save_layered
            name = sprintf('layered_%05d', ii);
            model_file = fullfile(model_dir, [name '.h5']);
            parameters = save_layered_h5(model_file, ii, ds, p, rho, region);
            [digest, tool_layer, clearance] = verify_layered_h5( ...
                model_file, ds, p, rho, region, parameters);
            manifest(ii) = struct('id', ii, 'file', ['h5/' name '.h5'], ...
                                  'parameters', parameters, 'sha256_Rh', digest);
            tool_layer2_count = tool_layer2_count + (tool_layer == 2);
            if cfg.out.save_fig && ii <= 3
                save_model_preview(fullfile(run_dir, [name '.png']), ...
                                   ii, ds, p, rho, tool_layer, clearance);
            end
        end
        if cfg.out.save_shubin_h5
            save_shubin_h5(fullfile(run_dir, sprintf('shubinCPPimg_%s_%d.h5', ts, ii)), ...
                           x, z, rho, isfield(cfg.grid, 'cell_centered') && cfg.grid.cell_centered);
        end
        ds.model_elapsed_s(ii) = toc(model_timer);
        fprintf('Model #%d elapsed: %.3f s.\n', ii, ds.model_elapsed_s(ii));
    end

    if make_overview
        if share_colorbar
            cb = colorbar(ax);
            cb.Layout.Tile = 'east';
            ylabel(cb, 'log_{10}\rho (\Omega m)');
        end
        if cfg.out.save_fig
            exportgraphics(tiles, fullfile(run_dir, ['all_models_' ts '.png']), 'Resolution', 150);
        end
        if cfg.plot.show
            fig.Visible = 'on';
        else
            close(fig);
        end
    end
    if cfg.out.save_ys_h5
        save_ys_h5(fullfile(run_dir, ['saved_models_' ts '.h5']), ds);
    end
    if cfg.out.save_mat
        save(fullfile(run_dir, ['models_' ts '.mat']), 'ds', '-v7.3');
    end
    if save_layered
        write_json(fullfile(run_dir, 'config.json'), modelset_config(cfg));
        write_json(fullfile(run_dir, 'manifest.json'), num2cell(manifest));
        verification = struct('status', 'PASS', 'geology', 'layered', 'count', Nm, ...
            'shape', [Nx Nz], 'tool_layer2_count', tool_layer2_count, ...
            'checks', 'Readback of resistivity, regions, parameters, axes, isotropy and tool metadata');
        write_json(fullfile(run_dir, 'verification.json'), verification);
    end
    ds.total_elapsed_s = toc(run_timer);
    fprintf('Done: %d model(s) in %.3f s. Outputs in %s (timestamp %s).\n', ...
            Nm, ds.total_elapsed_s, run_dir, ts);
end

function write_json(filename, data)
    [file, msg] = fopen(filename, 'w', 'n', 'UTF-8');
    if file < 0, error('Could not write %s: %s', filename, msg); end
    close_file = onCleanup(@() fclose(file));
    fprintf(file, '%s\n', jsonencode(data, 'PrettyPrint', true));
end
