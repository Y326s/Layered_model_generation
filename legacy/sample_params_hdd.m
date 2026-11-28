function params = sample_params_hdd()

    ft2m = 0.3048;

    params.xsize = 40*ft2m;
    params.xc    = 0;
    params.zmin  = -15*ft2m;
    params.zmax  = 10*ft2m;
    params.hmin  = 0;  % minimum vertical distance between two layers (measured at x=0, for z1c and z2c)

    % Angles (degrees)
    % params.theta1 = 0 + 30 * (rand-0.5)*2;
    % params.theta2 = 0 + 30 * (rand-0.5)*2;
    params.theta1 = 0;
    params.theta2 = 0;

    params.m1 = tand(params.theta1);
    params.m2 = tand(params.theta2);

    % Center depths
    % params.z1c = 250 + 400*rand;
    % params.z2c = params.z1c + params.hmin + 200*rand;
    params.z1c = 0*ft2m;
    params.z2c = 9*ft2m;


    % Resistivities
    params.rho = [10000, 10, 10];
    % params.rho = [100, 100, 100];


    params.zc    = (params.zmax + params.zmin)/2;
    params.zsize = params.zmax - params.zmin;

    params.xmin = params.xc - params.xsize/2;
    params.xmax = params.xc + params.xsize/2;


end
