function [digest, tool_layer, clearance] = verify_layered_h5(filename, ds, p, rho, region, parameters)
% VERIFY_LAYERED_H5 Check the saved formation and hash its Rh payload.

    file = H5F.open(filename, 'H5F_ACC_RDONLY', 'H5P_DEFAULT');
    close_file = onCleanup(@() H5F.close(file));
    Rh = read('/model/Rh');
    assert(isequal(Rh, rho) && isequal(read('/model/Rv'), Rh) && ...
           all(read('/model/dip') == 0, 'all'), 'Resistivity readback failed for %s.', filename);
    assert(isequal(read('/model/region_id'), region) && ...
           isequal(read('/grid/x_grid'), ds.XX) && isequal(read('/grid/z_grid'), ds.ZZ) && ...
           isequal(read('/grid/x_vec'), ds.x) && isequal(read('/grid/z_vec'), ds.z), ...
           'Grid or regions readback failed for %s.', filename);

    values = read('/parameters/values');
    assert(isequal(values(:), cell2mat(struct2cell(parameters))), ...
           'Parameter readback failed for %s.', filename);

    tool = [p.xc p.zc];
    if isfield(ds.cfg, 'tool_position'), tool = ds.cfg.tool_position; end
    if isfield(p, 'interface_z')
        assert(isequal(read('/model/interface_z_m'), p.interface_z), ...
               'Interface profile readback failed for %s.', filename);
    end
    [tool_depths, distances] = interface_geometry(p, tool(1), tool(2));
    interface_offsets = tool_depths - tool(2);
    expected_clearance = NaN;
    if ~isempty(interface_offsets)
        expected_clearance = min(distances);
    end
    tool_layer = double(read('/tool/layer_id'));
    clearance = read('/tool/interface_clearance_m');
    position = read('/tool/position_xz_m');
    assert(isequal(position(:).', tool) && tool_layer == 1 + sum(interface_offsets <= 0) && ...
           (isequaln(clearance, expected_clearance) || ...
            abs(clearance - expected_clearance) <= 8*eps(expected_clearance)), ...
           'Tool metadata readback failed for %s.', filename);

    % MATLAB's column-major bytes for this array are the disk (x,z) C-order bytes.
    [~, ~, endian] = computer;
    if endian == 'B', Rh = swapbytes(Rh); end
    sha = java.security.MessageDigest.getInstance('SHA-256');
    sha.update(typecast(Rh(:), 'int8'));
    digest = lower(reshape(dec2hex(typecast(sha.digest(), 'uint8'), 2).', 1, []));

    function data = read(path)
        dataset = H5D.open(file, path);
        close_dataset = onCleanup(@() H5D.close(dataset));
        data = H5D.read(dataset);
    end
end
