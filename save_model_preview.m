function save_model_preview(filename, model_id, ds, p, rho, tool_layer, clearance)
% SAVE_MODEL_PREVIEW Export a small annotated preview of one formation.

    cfg = ds.cfg;
    tool = [p.xc p.zc];
    if isfield(cfg, 'tool_position'), tool = cfg.tool_position; end
    fig = figure('Visible', 'off', 'Position', [100 100 600 320], 'Color', 'w');
    close_fig = onCleanup(@() close(fig));
    ax = axes(fig);
    plot_model(ds.x, ds.z, rho, p, cfg);
    hold(ax, 'on');
    plot(ax, tool(1)/cfg.len2m, tool(2)/cfg.len2m, 'ws', ...
         'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'k');
    hold(ax, 'off');
    title(ax, {sprintf('Model %05d', model_id), ...
               sprintf('Tool layer %d, interface clearance %.2f m', tool_layer, clearance)});
    exportgraphics(fig, filename, 'Resolution', 96);
end
