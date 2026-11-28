function a = make_anomaly(type, varargin)
% MAKE_ANOMALY  Build one isolated-anomaly entry for cfg.anomalies.
%
%   a = make_anomaly()                       -> empty 0x0 struct array
%   a = make_anomaly('circle', 'xc',xc, 'zc',zc, 'r',r, 'rho',rho)
%   a = make_anomaly('rect',   'xc',xc, 'zc',zc, 'w',w, 'h',h, 'rho',rho)
%
%   Lengths are in cfg.len_unit (converted by finalize_config).
%   'rect' covers xc-w/2 <= x < xc+w/2 and zc-h/2 <= z < zc+h/2.

    fields = {'type','xc','zc','r','w','h','rho'};
    if nargin == 0
        a = cell2struct(cell(numel(fields), 0), fields, 1);
        a = reshape(a, 0, 0);
        return
    end

    a = cell2struct(repmat({NaN}, numel(fields), 1), fields, 1);
    a.type = lower(type);
    for k = 1:2:numel(varargin)
        name = lower(varargin{k});
        if ~ismember(name, fields(2:end))
            error('make_anomaly: unknown field "%s".', name);
        end
        a.(name) = varargin{k+1};
    end

    switch a.type
        case 'circle', need = {'xc','zc','r','rho'};
        case 'rect',   need = {'xc','zc','w','h','rho'};
        otherwise, error('make_anomaly: unknown type "%s".', a.type);
    end
    for k = 1:numel(need)
        if isnan(a.(need{k}))
            error('make_anomaly: "%s" requires field "%s".', a.type, need{k});
        end
    end
end
