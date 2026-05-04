clear; clc;
mu0 = 4e-7*pi;
ep0 = 8.8541878128e-12;
ft2m = 0.3048;
in2m = ft2m/12;
m2ft = 1/ft2m;

ts = string(datetime('now','Format','MMddyy_ssmmHH'));
h5ii = 0;



allfig = figure('Name','Models', 'Units', 'pixels', 'Position', [100, 100, 1000, 600]);

% *z axis pointing downwards
Nm = 1;  % Number of models to be generated
Nx = 1001;  % Resolution in x direciton
Nz = 751;  % Resolution in z direciton

rho_mg_ds = zeros(Nm, Nz-1, Nx-1);
rho_ds = zeros(Nm, 3);  % rho for each layer along with z
size_ds = zeros(Nm, 2);  % x_size z_size
center_ds = zeros(Nm, 2);  % xc zc
lzc_ds = zeros(Nm, 2);  % z center of layer interface (x center at domain center)
slope_ds = zeros(Nm, 4);  % theta1 theta2 tan(theta1) tan(theta1)



for ii = 1:Nm
    maxTries = 1000;

    valid = false;
    for kk = 1:maxTries
        params = sample_params_hdd();
        if check_constraints(params)
            valid = true;
            break;
        end
    end
    if ~valid
        error('Failed to generate a valid model after %d attempts.', maxTries);
    else
        fprintf('Tried %d times to generate model #%d.\n', kk, ii);
    end

    % Grid
    x = linspace(params.xmin, params.xmax, Nx);
    z = linspace(params.zmin, params.zmax, Nz);
    [XX, ZZ] = meshgrid(x, z);
    
    % Interfaces
    z1 = params.z1c + params.m1*(XX - params.xc);
    z2 = params.z2c + params.m2*(XX - params.xc);
    
    % Resistivity model  % CAUTION!! Please use only < and >= to make cell
    % selection strategy consistent with the operation that delete the last
    % element in grid mesh (which means the cell index is using the index of
    % the vertex with smaller coordinate value in each dimension. That is 
    % the upperleft vertex in current configuration.)
    rho_temp = zeros(size(ZZ));
    rho_temp(ZZ < z1) = params.rho(1);
    rho_temp(ZZ >= z1 & ZZ < z2) = params.rho(2);
    rho_temp(ZZ >= z2) = params.rho(3);

    rho = rho_temp(1:end-1, 1:end-1);


    rho_mg_ds(ii,:,:) = reshape(rho, [1,size(rho)]);
    rho_ds(ii,:) = [params.rho(1) params.rho(2) params.rho(3)];
    size_ds(ii,:) = [params.xsize params.zsize];
    center_ds(ii,:) = [params.xc params.zc];
    lzc_ds(ii,:) = [params.z1c params.z2c];
    slope_ds(ii,:) = [params.theta1 params.theta2 params.m1 params.m2];


    subplot(1,1,ii)
    imagesc(x(1:end-1), z(1:end-1), log10(rho));
    set(gca, 'YDir', 'reverse');
    colorbar;
    xlabel('x (m)');
    ylabel('z (m)');
    title('#' + string(ii));
    
    hold on;
    plot(x, params.z1c + params.m1*(x - params.xc), 'k--', 'LineWidth', 2);
    plot(x, params.z2c + params.m2*(x - params.xc), 'k--', 'LineWidth', 2);
    hold off;
    axis tight equal;
    xlim([params.xmin params.xmax])
    ylim([params.zmin params.zmax])

end

saveas(allfig,"./output/all_models_" + ts + ".png");
return



%% Save h5 file (Shubin CPP intput format)
h5ii = h5ii + 1;
h5_name = "./output/shubinCPPimg_" + ts + "_" + h5ii + ".h5";   % name of HDF5 file

% ===== 网格 =====
xinv = x;  % grid coordinate
zinv = z;
nx = length(xinv) - 1;
nz = length(zinv) - 1;

Rh = rho;
Rv = rho;
dip = zeros(size(Rh));

% =========================
% ===== model ==========
% =========================
h5create(h5_name, '/model/Rh',  [nz, nx], 'Datatype','double');
h5create(h5_name, '/model/Rv',  [nz, nx], 'Datatype','double');
h5create(h5_name, '/model/dip', [nz, nx], 'Datatype','double');
h5write(h5_name, '/model/Rh', Rh);
h5write(h5_name, '/model/Rv', Rv);
h5write(h5_name, '/model/dip', dip);
% =========================
% ===== grid ===========
% =========================
h5create(h5_name, '/grid/x_nodes', size(xinv), 'Datatype','double');
h5create(h5_name, '/grid/z_nodes', size(zinv), 'Datatype','double');
h5write(h5_name, '/grid/x_nodes', xinv);
h5write(h5_name, '/grid/z_nodes', zinv);
% cell size
dx = diff(xinv);
dz = diff(zinv);
h5create(h5_name, '/grid/dx', size(dx), 'Datatype','double');
h5create(h5_name, '/grid/dz', size(dz), 'Datatype','double');
h5write(h5_name, '/grid/dx', dx);
h5write(h5_name, '/grid/dz', dz);
% grid size
h5create(h5_name, '/grid/Nx', 1, 'Datatype','int32');
h5create(h5_name, '/grid/Nz', 1, 'Datatype','int32');
h5write(h5_name, '/grid/Nx', int32(nx));
h5write(h5_name, '/grid/Nz', int32(nz));
% =========================
% ===== metadata ==========
% =========================
h5writeatt(h5_name, '/model/Rh',  'unit', 'ohm-m');
h5writeatt(h5_name, '/model/Rv',  'unit', 'ohm-m');
h5writeatt(h5_name, '/model/dip', 'unit', 'deg');
disp(['Saved HDF5 to: ', h5_name]);


%% Save png grey level image
% sltii = 1;
% 
% im_name = './output/rand_3l_YS_' + string(sltii) + "_" + ts + '.png'
% 
% rho_min = 1e-6;      % Ohm-m
% % rho_min = 20;      % Ohm-m
% rho_max = 1e4;   % Ohm-m
% 
% rho_slt = reshape(rho_mg_ds(sltii,:,:), size(rho));
% 
% gray_img = rho2gray(rho_slt, rho_min, rho_max);
% 
% imwrite(gray_img, im_name);


%% Save h5 file (YS version)
% h5ii = h5ii + 1;
% 
% h5_name = "./output/saved_models_" + ts + "_" + h5ii + ".h5";   % name of HDF5 file
% 
% h5create(h5_name, "/XX", size(XX));
% h5write(h5_name, "/XX", XX);
% h5create(h5_name, "/ZZ", size(ZZ));
% h5write(h5_name, "/ZZ", ZZ);
% 
% 
% h5create(h5_name, "/rho_mg_ds", size(rho_mg_ds));
% h5write(h5_name, "/rho_mg_ds", rho_mg_ds);
% 
% h5create(h5_name, "/rho_ds", size(rho_ds));
% h5write(h5_name, "/rho_ds", rho_ds);
% 
% h5create(h5_name, "/size_ds", size(size_ds));
% h5write(h5_name, "/size_ds", size_ds);
% 
% h5create(h5_name, "/center_ds", size(center_ds));
% h5write(h5_name, "/center_ds", center_ds);
% 
% 
% h5create(h5_name, "/slope_ds", size(slope_ds));
% h5write(h5_name, "/slope_ds", slope_ds);
% 
% h5create(h5_name, "/layer_Zcenter_ds", size(lzc_ds));
% h5write(h5_name, "/layer_Zcenter_ds", lzc_ds);
% 
% 
% h5writeatt(h5_name, "/", "N_model", Nm);
% h5writeatt(h5_name, "/", "N_x", Nx);
% h5writeatt(h5_name, "/", "N_z", Nz);

%% Save matlab variables
% save("./output/temp_" + ts + "_MATLAB.mat")