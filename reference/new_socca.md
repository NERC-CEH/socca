# Create a new `socca` object

Internal constructor for `socca` objects, representing **a single
site's** soil organic carbon stock observations and metadata. Performs
no coercion beyond what defines the object itself (the canonical `u`
land-use factor, and padding `dt_landuse` to annual resolution - see
below) - most users should call
[`socca()`](https://nerc-ceh.github.io/socca/reference/socca.md)
instead.

## Usage

``` r
new_socca(dt_obs, dt_core, dt_site, dt_landuse = NULL, dt_methods = NULL)
```

## Arguments

- dt_obs:

  Depth-interval measurements, one row per depth interval per core:
  `core_id`, `i` (interval sequence), `z` (depth of the interval's
  *midpoint*, m - not its upper or lower edge, which raw data sometimes
  records instead; the depth-decay model this package fits is defined in
  terms of the midpoint), `d` (interval thickness, m), `rho_fe`
  (fine-earth density, kg/m^3), `rho_c` (carbon density, kg C/m^3),
  `f_obs` (carbon fraction), plus any derived interval/cumulative stock
  columns. Always in canonical units (kg C/m^3, m) - unit conversion is
  an ingestion-time concern, not handled here.

- dt_core:

  One row per core: `core_id`, `year` (the year this core was sampled),
  `survey_id` (identifies the sampling occasion - optional; if absent,
  derived as `as.character(year)`, the right default unless a site has
  more than one survey in the same year, e.g. a repeatability comparison
  between two methods), `land_use`, `land_use_sub`, `u` (canonical
  land-use code - one of "woods"/"crops"/"grass"/"rough", stored as a
  factor), `loc_id`.

- dt_site:

  Exactly one row, describing the site this object represents:
  `site_id`, `site` (name), `study` (the dataset/study this site's data
  comes from - distinct from a survey occasion), `region`, `lon`, `lat`.

- dt_landuse:

  Optional. The site's land-use *timeline*, as the sparse change-point
  history you'd naturally record ("land use changed to X in year Y"):
  `year`, `u`. Padded internally to a complete annual sequence (via
  [`pad_data()`](https://nerc-ceh.github.io/socca/reference/pad_data.md))
  before storage, with a chronological `i_u` added (order of first
  appearance of each `u` value at this site - used only to index
  equilibrium-stock parameters, not the same thing as `u` itself).
  `NULL` if not yet recorded.

- dt_methods:

  Optional. Field/lab methodology behind one survey (one sampling round
  at this site), keyed by `survey_id` - not `year`, since two surveys
  sharing a year (e.g. a repeatability comparison) need their own
  methodology rows. Expected to be sparse or entirely absent for most
  existing data. `NULL` if not recorded.

## Value

A `socca` object: a list of the tables with class `socca`.

## See also

[`socca()`](https://nerc-ceh.github.io/socca/reference/socca.md) for the
user-facing constructor.
