# Pre-computed stock-prior statistics by canonical land use

Per-land-use `log(S)` prior mean/sd, plus a pooled `beta` prior, fitted
from a multi-site reference dataset by `data-raw/fit_priors_dSu.R` - one
hierarchical mixed model (`log(rho_c) ~ z * u + (z | site_id/loc_id)`)
across all pooled raw depth observations, mirroring the method of Levy
et al. 2024e's own analysis repo. `mean_logS`/ `sd_logS` reflect a *new*
site's predictive spread for that land use (population-level estimate
plus site/location random-effect variance), not just the fitted curve's
own precision. Used by
[`get_priors()`](https://nerc-ceh.github.io/socca/reference/get_priors.md)/[`get_priors_dSu()`](https://nerc-ceh.github.io/socca/reference/get_priors_dSu.md)
(via
[`get_logS_prior_stats()`](https://nerc-ceh.github.io/socca/reference/get_logS_prior_stats.md))
as the default `dt_prior_stats`.

## Usage

``` r
dt_prior_stats_dSu
```

## Format

A list with two elements:

- logS_by_u:

  A data.table with one row per canonical land use, plus a `"pooled"`
  fallback row: `u`, `mean_logS`, `sd_logS`, `n_rows_used`,
  `n_groups_used` (distinct `site_id`:`loc_id` combinations).

- beta:

  A list with `mean`/`sd` for the pooled depth-decay slope prior (not
  stratified by land use).

## Source

`data-raw/fit_priors_dSu.R`
