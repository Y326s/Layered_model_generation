function parameters = save_layered_h5(filename, model_id, ds, p, rho, region)
% SAVE_LAYERED_H5 Write one formation in the layered reference HDF5 layout.

    cfg = ds.cfg;
    nx = numel(ds.x);
    nz = numel(ds.z);
    tool = [p.xc p.zc];
    if isfield(cfg, 'tool_position')
        tool = cfg.tool_position;
    end
    [tool_depths, distances] = interface_geometry(p, tool(1), tool(2));
    tool_depths = tool_depths.';
    curved = isfield(p, 'interface_z');
    [model_type, names, units, values, bounds, paper_bounds] = ...
        model_parameters(p, cfg.layer, tool, tool_depths);
    parameters = cell2struct(num2cell(values), names, 2);
    chunk = min([nz nx], 32);

    file = H5F.create(filename, 'H5F_ACC_TRUNC', 'H5P_DEFAULT', 'H5P_DEFAULT');
    close_file = onCleanup(@() H5F.close(file));
    for group_name = {'grid', 'model', 'parameters', 'quality', 'tool'}
        group = H5G.create(file, group_name{1}, 'H5P_DEFAULT', 'H5P_DEFAULT', 'H5P_DEFAULT');
        H5G.close(group);
    end

    map_props = compressed_props(chunk, true);
    close_map_props = onCleanup(@() H5P.close(map_props));
    region_props = compressed_props(min([nz nx], [128 64]), false);
    close_region_props = onCleanup(@() H5P.close(region_props));

    put('/grid/Nx', int32(nx), 1);
    put('/grid/Nz', int32(nz), 1);
    put('/grid/x_vec', ds.x, [1 nx]);
    put('/grid/z_vec', ds.z, [1 nz]);
    put_map('/grid/x_grid', ds.XX, 'm');
    put_map('/grid/z_grid', ds.ZZ, 'm');
    put_map('/model/Rh', rho, 'ohm m');
    put_map('/model/Rv', rho, 'ohm m');
    put_map('/model/dip', zeros(size(rho)), 'degree');
    put('/model/region_id', region, [nz nx], region_props);
    if curved
        put('/model/interface_z_m', p.interface_z, [numel(p.zic) nx]);
        put_attr('/model/interface_z_m', 'axis_order', "x,interface");
    end

    put('/parameters/values', values, numel(values));
    put('/parameters/bounds', bounds.', [2 numel(values)]);
    put('/parameters/paper_bounds', paper_bounds.', [2 numel(values)]);
    put_text('/parameters/names', names);
    put_text('/parameters/units', units);
    put_attr('/parameters', 'distance_support', ...
        string('signed offsets relative to the tool; see conventions_json'));

    n_layers = numel(p.rho);
    fractions = accumarray(double(region(:)) + 1, 1, [n_layers 1]) / numel(region);
    put('/quality/region_fractions', fractions, n_layers);
    if n_layers > 1
        put('/quality/adjacency', int8([0:n_layers-2; 1:n_layers-1]), [2 n_layers-1]);
        ratio = p.rho(2:end) ./ p.rho(1:end-1);
        min_ratio = min(max(ratio, 1 ./ ratio));
        if curved
            clearance = min(distances);
        else
            clearance = min(abs(tool_depths - tool(2)) .* cosd(p.theta));
        end
    else
        put_empty_adjacency();
        min_ratio = NaN;
        clearance = NaN;
    end
    put_attr('/quality', 'min_adjacent_rho_ratio', min_ratio);

    put('/tool/position_xz_m', tool, 2);
    put_scalar('/tool/layer_id', uint8(1 + sum(tool(2) >= tool_depths)), 'H5T_STD_U8LE');
    put_scalar('/tool/interface_clearance_m', clearance, 'H5T_IEEE_F64LE');
    put_attr('/tool', 'layer_id_convention', ...
        string(sprintf('one-based: 1=rho1, %d=rho%d; background layers', n_layers, n_layers)));
    put_attr('/grid', 'units', "m");
    put_attr('/grid', 'z_positive', "down");
    location = "node";
    if isfield(cfg.grid, 'cell_centered') && cfg.grid.cell_centered
        location = "cell_center";
    end
    put_attr('/grid', 'coordinate_location', location);
    put_attr('/grid', 'tool_x', tool(1));
    put_attr('/grid', 'tool_z', tool(2));

    conventions = struct( ...
        'coordinates', 'x right; z positive down; geometry offsets use the tool as origin', ...
        'parallel', 's=x*sin(theta0)+z*cos(theta0); upper s=-d0; lower s=-d0+d1', ...
        'unparallel', 'upper x*sin(theta0)+z*cos(theta0)=-d0; lower x*sin(theta1)+z*cos(theta1)=d1', ...
        'layered', 'zc and theta are interface depth at the grid horizontal midpoint and CCW angle', ...
        'angles', 'degrees CCW from x in (x,-z)', ...
        'material', 'isotropic Rh=Rv; dip=0; region_id labels background layers from zero', ...
        'disk', 'model and 2D grid datasets axes=(x,z); z_vec ascending depth', ...
        'paper_bounds', 'NaN marks bounds unavailable from the supplied reference');
    if curved
        conventions.layered = ['zc and theta describe the baseline; actual depths are in ' ...
                               '/model/interface_z_m with linear interpolation along x'];
    end
    put_attr('/', 'schema_version', "fig3-model-v2-tool-bias");
    put_attr('/', 'model_type', string(model_type));
    put_attr('/', 'model_id', int64(model_id));
    seed = int64(-1);  % No explicit seed was supplied.
    if ~isempty(cfg.seed), seed = int64(cfg.seed); end
    put_attr('/', 'seed', seed);
    put_attr('/', 'config_json', string(jsonencode(modelset_config(cfg))));
    put_attr('/', 'conventions_json', string(jsonencode(conventions)));

    flag = H5T.enum_create('H5T_STD_I8LE');
    close_flag = onCleanup(@() H5T.close(flag));
    H5T.enum_insert(flag, 'FALSE', int8(0));
    H5T.enum_insert(flag, 'TRUE', int8(1));
    space = H5S.create('H5S_SCALAR');
    close_space = onCleanup(@() H5S.close(space));
    attr = H5A.create(file, 'complete', flag, space, 'H5P_DEFAULT');
    close_attr = onCleanup(@() H5A.close(attr));
    H5A.write(attr, flag, int8(1));
    fprintf('Saved %s\n', filename);

    function put(path, data, dims, props)
        if nargin < 4, props = 'H5P_DEFAULT'; end
        switch class(data)
            case 'int32', dtype = 'H5T_STD_I32LE';
            case 'int8', dtype = 'H5T_STD_I8LE';
            case 'uint8', dtype = 'H5T_STD_U8LE';
            otherwise, dtype = 'H5T_IEEE_F64LE';
        end
        data_space = H5S.create_simple(numel(dims), fliplr(dims), []);
        close_data_space = onCleanup(@() H5S.close(data_space));
        dataset = H5D.create(file, path, dtype, data_space, props);
        close_dataset = onCleanup(@() H5D.close(dataset));
        H5D.write(dataset, 'H5ML_DEFAULT', 'H5S_ALL', 'H5S_ALL', 'H5P_DEFAULT', data);
    end

    function put_map(path, data, unit)
        put(path, data, [nz nx], map_props);
        put_attr(path, 'axis_order', "x,z");
        put_attr(path, 'units', string(unit));
    end

    function put_attr(path, name, value)
        object = H5O.open(file, path, 'H5P_DEFAULT');
        close_object = onCleanup(@() H5O.close(object));
        attr_space = H5S.create('H5S_SCALAR');
        close_attr_space = onCleanup(@() H5S.close(attr_space));
        if isstring(value)
            attr_type = H5T.copy('H5T_C_S1');
            H5T.set_size(attr_type, 'H5T_VARIABLE');
            H5T.set_cset(attr_type, 'H5T_CSET_UTF8');
            value = {char(value)};
        elseif isa(value, 'int64')
            attr_type = H5T.copy('H5T_STD_I64LE');
        else
            attr_type = H5T.copy('H5T_IEEE_F64LE');
        end
        close_attr_type = onCleanup(@() H5T.close(attr_type));
        attribute = H5A.create(object, name, attr_type, attr_space, 'H5P_DEFAULT');
        close_attribute = onCleanup(@() H5A.close(attribute));
        H5A.write(attribute, 'H5ML_DEFAULT', value);
    end

    function put_text(path, entries)
        dtype = H5T.copy('H5T_C_S1');
        close_dtype = onCleanup(@() H5T.close(dtype));
        H5T.set_size(dtype, 16);
        str_space = H5S.create_simple(1, numel(entries), []);
        close_str_space = onCleanup(@() H5S.close(str_space));
        dataset = H5D.create(file, path, dtype, str_space, 'H5P_DEFAULT');
        close_dataset = onCleanup(@() H5D.close(dataset));
        packed = char(zeros(16, numel(entries)));
        for k = 1:numel(entries)
            packed(1:numel(entries{k}), k) = entries{k};
        end
        H5D.write(dataset, dtype, 'H5S_ALL', 'H5S_ALL', 'H5P_DEFAULT', packed);
    end

    function put_scalar(path, data, dtype)
        scalar_space = H5S.create('H5S_SCALAR');
        close_scalar_space = onCleanup(@() H5S.close(scalar_space));
        dataset = H5D.create(file, path, dtype, scalar_space, 'H5P_DEFAULT');
        close_dataset = onCleanup(@() H5D.close(dataset));
        H5D.write(dataset, 'H5ML_DEFAULT', 'H5S_ALL', 'H5S_ALL', 'H5P_DEFAULT', data);
    end

    function put_empty_adjacency()
        empty_space = H5S.create_simple(2, [0 2], []);
        close_empty_space = onCleanup(@() H5S.close(empty_space));
        dataset = H5D.create(file, '/quality/adjacency', 'H5T_STD_I8LE', ...
                             empty_space, 'H5P_DEFAULT');
        H5D.close(dataset);
    end
end

function props = compressed_props(chunk, shuffle)
    props = H5P.create('H5P_DATASET_CREATE');
    H5P.set_chunk(props, fliplr(chunk));
    if shuffle, H5P.set_shuffle(props); end
    H5P.set_deflate(props, 1);
end

function [kind, names, units, values, bounds, paper] = model_parameters(p, layer, tool, tool_depths)
    n_layers = numel(p.rho);
    n_interfaces = numel(p.zic);
    angles = -p.theta;
    angle_bounds = repmat(-fliplr(layer.theta_range), n_interfaces, 1);
    depth_bounds = repmat(layer.zc_range, n_interfaces, 1);
    rho_bounds = repmat(layer.rho_range, n_layers, 1);
    if ~isempty(layer.theta_fixed)
        fixed = ~isnan(layer.theta_fixed(:));
        angle_bounds(fixed, :) = repmat(angles(fixed).', 1, 2);
    end
    if ~isempty(layer.zc_fixed), depth_bounds = repmat(p.zic(:), 1, 2); end
    if ~isempty(layer.rho_fixed)
        fixed = ~isnan(layer.rho_fixed(:));
        rho_bounds(fixed, :) = repmat(p.rho(fixed).', 1, 2);
    end
    rho_names = arrayfun(@(i) sprintf('rho%d', i), 1:n_layers, 'UniformOutput', false);
    if n_layers == 3 && ~isfield(p, 'interface_z')
        offsets = (tool_depths - tool(2)) .* cosd(angles);
        radius = max(abs(depth_bounds(:) - tool(2))) + abs(tool(1) - p.xc);
        if angles(1) == angles(2)
            kind = 'parallel';
            names = {'d0', 'd1', 'theta0'};
            units = {'m', 'm', 'degree'};
            values = [-offsets(1), diff(offsets), angles(1)];
            bounds = [-radius radius; 0 2*radius; angle_bounds(1,:)];
            paper = [-30 30; 0 30; -60 60; repmat([0.1 200], 3, 1)];
        else
            kind = 'unparallel';
            names = {'d0', 'd1', 'theta0', 'theta1'};
            units = {'m', 'm', 'degree', 'degree'};
            values = [-offsets(1), offsets(2), angles];
            bounds = [-radius radius; -radius radius; angle_bounds];
            paper = NaN(7, 2);
        end
    else
        kind = 'layered';
        if isfield(p, 'interface_z'), kind = 'curved_grf'; end
        depth_names = arrayfun(@(i) sprintf('zc%d', i), 1:n_interfaces, 'UniformOutput', false);
        angle_names = arrayfun(@(i) sprintf('theta%d', i), 1:n_interfaces, 'UniformOutput', false);
        names = [depth_names angle_names];
        units = [repmat({'m'}, 1, n_interfaces), repmat({'degree'}, 1, n_interfaces)];
        values = [p.zic angles];
        bounds = [depth_bounds; angle_bounds];
        paper = NaN(numel(values) + n_layers, 2);
    end
    names = [names rho_names];
    units = [units repmat({'ohm m'}, 1, n_layers)];
    values = [values p.rho];
    bounds = [bounds; rho_bounds];
end
