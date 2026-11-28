function [rho, region] = build_rho(p, XX, ZZ, anomalies)
% BUILD_RHO  Resistivity at the grid sample locations (XX, ZZ) for model p.

    rho = p.rho(1) * ones(size(ZZ));
    region = zeros(size(ZZ), 'uint8');
    for k = 1:numel(p.zic)
        zk = p.zic(k) + p.m(k) * (XX - p.xc);
        below = ZZ >= zk;
        rho(below) = p.rho(k+1);
        region(below) = k;
    end

    for k = 1:numel(anomalies)
        a = anomalies(k);
        switch a.type
            case 'circle'
                mask = (XX - a.xc).^2 + (ZZ - a.zc).^2 <= a.r^2;
            case 'rect'
                mask = XX >= a.xc - a.w/2 & XX < a.xc + a.w/2 & ...
                       ZZ >= a.zc - a.h/2 & ZZ < a.zc + a.h/2;
        end
        rho(mask) = a.rho;
    end
end
