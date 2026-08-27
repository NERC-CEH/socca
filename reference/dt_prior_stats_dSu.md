# Pre-computed stock-prior statistics by canonical land use

Per-land-use `log(S)` prior mean/sd, plus a pooled `beta` prior, fitted
from a multi-site reference dataset by `data-raw/fit_priors_dSu.R`. Used
by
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
  fallback row: `u`, `mean_logS`, `sd_logS`, `n_cores_used`,
  `min_depths_used`.

- beta:

  A list with `mean`/`sd` for the pooled depth-decay slope prior (not
  stratified by land use).

## Source

`data-raw/fit_priors_dSu.R`
