function save_ys_h5(h5_name, ds)
% SAVE_YS_H5  Write the whole model set (YS data-set format) to HDF5.
%
%   Datasets (lengths in m, angles in deg, rho in ohm-m):
%     /XX, /ZZ            Nz x Nx sample coordinates
%     /rho_mg_ds          Nm x Nz x Nx resistivity at those coordinates
%     /rho_ds             Nm x N_layers   layer resistivity (top -> bottom)
%     /size_ds            Nm x 2          [xsize zsize]
%     /center_ds          Nm x 2          [xc zc]
%     /layer_Zcenter_ds   Nm x (N_layers-1)  interface depth at x = xc
%     /slope_ds           Nm x 2(N_layers-1) [theta_1..theta_n, tan(theta_1)..tan(theta_n)]
%     /anomaly_ds         N_anom x 7 [type(1=circle,2=rect) xc zc r w h rho]  (if any)
%   For 3 layers this matches the original saved_models_*.h5 layout.

    if exist(h5_name, 'file'), delete(h5_name); end
    cfg = ds.cfg;

    put(h5_name, '/XX', ds.XX);
    put(h5_name, '/ZZ', ds.ZZ);
    put(h5_name, '/rho_mg_ds', ds.rho_mg);
    put(h5_name, '/rho_ds', ds.rho_layer);
    put(h5_name, '/size_ds', ds.size);
    put(h5_name, '/center_ds', ds.center);
    if cfg.layer.n_layers > 1
        put(h5_name, '/layer_Zcenter_ds', ds.zic);
        put(h5_name, '/slope_ds', [ds.theta ds.slope]);
    end

    if isfield(ds, 'interface_z')
        put(h5_name, '/interface_z_m', ds.interface_z);
    end

    nA = numel(cfg.anomalies);
    if nA > 0
        A = zeros(nA, 7);
        for k = 1:nA
            a = cfg.anomalies(k);
            A(k, :) = [find(strcmp(a.type, {'circle', 'rect'})) a.xc a.zc a.r a.w a.h a.rho];
        end
        put(h5_name, '/anomaly_ds', A);
    end

    h5writeatt(h5_name, '/', 'N_model', cfg.n_models);
    h5writeatt(h5_name, '/', 'N_x', cfg.grid.Nx);
    h5writeatt(h5_name, '/', 'N_z', cfg.grid.Nz);
    h5writeatt(h5_name, '/', 'N_layers', cfg.layer.n_layers);
    h5writeatt(h5_name, '/', 'preset', cfg.name);
    h5writeatt(h5_name, '/', 'length_unit', 'm');
    h5writeatt(h5_name, '/', 'input_length_unit', cfg.len_unit);
    if isfield(cfg.grid, 'cell_centered') && cfg.grid.cell_centered
        h5writeatt(h5_name, '/', 'grid_location', 'cell_center');
    else
        h5writeatt(h5_name, '/', 'grid_location', 'node');
    end
    fprintf('Saved %s\n', h5_name);
end

function put(h5_name, name, data)
    h5create(h5_name, name, size(data));
    h5write(h5_name, name, data);
end
