# Layered_model_generation

MATLAB generator for 2D layered resistivity models (N layers with straight,
tilted interfaces or GRF-curved interfaces) with optional isolated anomalies. Outputs are written in
a per-model layered HDF5 format by default, with optional YS data-set HDF5 and Shubin 2.5D C++ exports.

## Quick start

### Random models

Open `main_generate.m`, set `preset` (`'default'` or `'hdd'`), set
`cfg.n_models` to the desired count, and run it.

```matlab
cfg = config_default();          % or config_hdd()
cfg.layer.n_layers = 4;          % lengths are in cfg.len_unit
cfg = finalize_config(cfg);      % validate + convert lengths to m
ds  = generate_models(cfg);
```

### Curved interfaces with a Gaussian random field

Run `main_generate_grf.m` to generate curved layered models. Each interface
is a tilted baseline plus an independent one-dimensional Gaussian random field
with squared-exponential covariance. Set `cfg.layer.grf.sigma` for the prior
standard deviation and `cfg.layer.grf.length_scale` for the horizontal
correlation length. Both use `cfg.len_unit`. The default seed makes runs
reproducible. Use a grid that resolves the chosen correlation length.

The generator represents each profile by linear interpolation between grid
columns. It rejects geometries that violate minimum vertical spacing, visibility
when enabled, or minimum distance from the model center. These constraints
affect the distribution of accepted profiles.

The usual model set includes resistivity maps and previews. For curved models,
the per-model HDF5 type is `curved_grf` and `/model/interface_z_m` stores the
actual depths on the `/grid/x_vec` coordinates in disk order `(x, interface)`.
In MATLAB, `ds.interface_z` and the optional YS HDF5 dataset
`/interface_z_m` use model-by-interface-by-column order. The existing depth
and tilt parameters describe the baselines. GRF settings are also saved in the
configuration metadata.

### Fixed-geometry resistivity sweep

Open and run `main_resistivity_sweep.m`. Set `cfg.layer.zc_fixed` to the
interface depths at `x = xc` in `cfg.len_unit`, ordered from top to bottom.
Set `cfg.layer.theta_fixed` to the corresponding dips in degrees. Positive
dip deepens the interface to the right. Use one depth and dip per interface.

Edit `rho_top`, `rho_middle`, and `rho_bottom` in Ω·m. All layer lists must
have the same length. Model `i` takes entry `i` from each list. For example,
`[5 10]`, `[20 20]`, and `[100 150]` produce models with layer resistivities
`[5 20 100]` and `[10 20 150]`. To change the layer count, update
`rho_lists` and supply one fewer interface than layer lists.

### Run folders

Both scripts use the same output formats and write to
`output/modelset_MMddyy_HHmmss_<seed>/`. An empty `cfg.seed` is recorded as
`-1`. A collision adds a numeric suffix.

## Presets

| | `config_default` | `config_hdd` |
|---|---|---|
| Input length unit | m (SI) | ft (converted to m) |
| Domain | x and z: −30 to 30 m between outermost centers | x: −20–20 ft, z: −15–10 ft |
| Models / grid | 1000 / 128 × 128 cell centers | 1 / 1001 × 751 nodes |
| Layers | 3, random depth and tilt (±30°), minimum vertical gap 3 m | 3, interfaces fixed at 0 ft and 9 ft, flat |
| Resistivity | log-uniform in 0.1–1000 Ω·m | air fixed at 1e4; soil sampled 0.1–1000 Ω·m |
| Anomalies | none | 2 pipes (ρ = 1e-6): circle r = 3 in, rect 8 × 12 in |

## Main parameters (`cfg.layer`)

| Field | Meaning |
|---|---|
| `n_layers` | number of layers N (N−1 interfaces) |
| `hmin` | minimum vertical separation between adjacent interfaces |
| `min_center_clearance` | minimum perpendicular distance from the model center to any interface, in the preset's input length unit. Defaults to 0.5 m for `default` and 0 ft for the fixed-geometry HDD preset. |
| `zc_range` / `zc_fixed` | interface depth at x = xc: sampling range, or fixed values |
| `theta_range` / `theta_fixed` | interface tilt (deg); NaN entries in `theta_fixed` are sampled |
| `rho_range`, `rho_dist` | layer resistivity range (Ω·m), `'log'` or `'linear'` sampling |
| `rho_fixed` | fixed layer resistivities; NaN entries are sampled |
| `require_visible`, `max_tries` | rejection-sampling options |

Anomalies are added with `make_anomaly` and painted on top of the layers in order:

```matlab
cfg.anomalies(end+1) = make_anomaly('circle', 'xc',0, 'zc',10, 'r',2, 'rho',1e-6);
cfg.anomalies(end+1) = make_anomaly('rect', 'xc',-10, 'zc',5, 'w',4, 'h',2, 'rho',1e3);
```

## Outputs (`cfg.out`)

- `h5/layered_00001.h5`, `h5/layered_00002.h5`, …: one formation per file in the
  reference layout, with `/grid`, `/model`, `/parameters`, `/quality`, and
  `/tool` groups. On disk, 2D arrays use axis order `(x,z)`. The tool position
  defaults to the grid midpoint and can be overridden with `cfg.tool_position`
  in the preset's input length unit. Parallel models have one angle parameter
  and models with different interface tilts have two. Unavailable historical
  paper bounds are stored as `NaN`; `/parameters/bounds` describes the current
  generator's parameter limits.
  The root `seed` attribute stores `cfg.seed` as an integer, with `-1`
  indicating that no seed was specified. Random generation then uses MATLAB's
  current random state.
- `config.json`: generation settings, also embedded in each HDF5 file.
- `manifest.json`: model IDs, relative HDF5 paths, model parameters, and
  SHA-256 hashes of the `/model/Rh` arrays in on-disk `(x,z)` order.
- `verification.json`: readback status, model count, grid shape, and tool-layer count.
- `layered_00001.png` through `layered_00003.png`: individual previews of up
  to the first three models, saved when `cfg.out.save_fig` is enabled.
- `all_models_<ts>.png`: 4 × 6 overview of the first 24 models. Runs with
  fewer models leave the remaining slots empty. Per-model grayscale PNGs and a MATLAB
  workspace dump are optional.
- `saved_models_<ts>.h5`: all models at the coordinates in `/XX` and `/ZZ`, plus parameters (`rho_ds`,
  `layer_Zcenter_ds`, `slope_ds` = [theta…, tan(theta)…], `anomaly_ds`, …), in m. Optional.
- `shubinCPPimg_<ts>_<i>.h5`: optional legacy file per model. `/model/Rh,Rv,dip` on
  128 × 128 cells for the default preset, using the center values directly.
  The exported cell edges extend half a grid step beyond the outermost centers.
  With the HDD preset, each of the (Nz−1) × (Nx−1) cells uses its upper-left node.

## Files

`main_generate.m` (random entry), `main_resistivity_sweep.m` (sweep entry), `config_default.m`, `config_hdd.m`, `finalize_config.m`,
`generate_models.m`, `sample_params.m`, `check_constraints.m`, `build_rho.m`,
`make_anomaly.m`, `plot_model.m`, `save_layered_h5.m`, `save_ys_h5.m`,
`save_shubin_h5.m`, `rho2gray.m`.
`legacy/` holds the pre-merge scripts, kept for reference.
