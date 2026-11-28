function save_shubin_h5(h5_name, x, z, rho, cell_centered)
% SAVE_SHUBIN_H5  Write one model in the Shubin 2.5D C++ input format.
%
%   x, z are sample coordinates (m), rho is resistivity (ohm-m).
%   Center samples map directly to cells. For nodal input, each cell
%   takes its upper-left node's value. Isotropic: Rh = Rv, dip = 0.

    if exist(h5_name, 'file'), delete(h5_name); end

    if nargin >= 5 && cell_centered
        Rh = rho;
        x = cell_edges(x);
        z = cell_edges(z);
    else
        Rh = rho(1:end-1, 1:end-1);
    end
    Rv  = Rh;
    dip = zeros(size(Rh));
    nx  = numel(x) - 1;
    nz  = numel(z) - 1;

    % ---- model
    h5create(h5_name, '/model/Rh',  [nz, nx], 'Datatype', 'double');
    h5create(h5_name, '/model/Rv',  [nz, nx], 'Datatype', 'double');
    h5create(h5_name, '/model/dip', [nz, nx], 'Datatype', 'double');
    h5write(h5_name, '/model/Rh',  Rh);
    h5write(h5_name, '/model/Rv',  Rv);
    h5write(h5_name, '/model/dip', dip);

    % ---- grid
    dx = diff(x);
    dz = diff(z);
    h5create(h5_name, '/grid/x_nodes', size(x),  'Datatype', 'double');
    h5create(h5_name, '/grid/z_nodes', size(z),  'Datatype', 'double');
    h5create(h5_name, '/grid/dx',      size(dx), 'Datatype', 'double');
    h5create(h5_name, '/grid/dz',      size(dz), 'Datatype', 'double');
    h5create(h5_name, '/grid/Nx', 1, 'Datatype', 'int32');
    h5create(h5_name, '/grid/Nz', 1, 'Datatype', 'int32');
    h5write(h5_name, '/grid/x_nodes', x);
    h5write(h5_name, '/grid/z_nodes', z);
    h5write(h5_name, '/grid/dx', dx);
    h5write(h5_name, '/grid/dz', dz);
    h5write(h5_name, '/grid/Nx', int32(nx));
    h5write(h5_name, '/grid/Nz', int32(nz));

    % ---- metadata
    h5writeatt(h5_name, '/model/Rh',  'unit', 'ohm-m');
    h5writeatt(h5_name, '/model/Rv',  'unit', 'ohm-m');
    h5writeatt(h5_name, '/model/dip', 'unit', 'deg');
    fprintf('Saved %s\n', h5_name);
end

function edges = cell_edges(centers)
    half_step = diff(centers) / 2;
    edges = [centers(1) - half_step(1), ...
             centers(1:end-1) + half_step, centers(end) + half_step(end)];
end
