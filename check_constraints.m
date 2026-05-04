function valid = check_constraints(p)

    % Boundary depths
    z1_0 = p.z1c + p.m1*(p.xmin - p.xc);
    z1_L = p.z1c + p.m1*(p.xmax - p.xc);

    z2_0 = p.z2c + p.m2*(p.xmin - p.xc);
    z2_L = p.z2c + p.m2*(p.xmax - p.xc);

    % ---- Visibility ----
    visible1 = max([z1_0, z1_L]) >= p.zmin && ...
               min([z1_0, z1_L]) <= p.zmax;

    visible2 = max([z2_0, z2_L]) >= p.zmin && ...
               min([z2_0, z2_L]) <= p.zmax;

    % ---- Non-intersection ----
    ordered = (z1_0 + p.hmin < z2_0) && ...
              (z1_L + p.hmin < z2_L);

    valid = visible1 && visible2 && ordered;
end
