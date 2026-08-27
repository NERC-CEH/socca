# Look up one land use's log(S) prior statistics

Looks up one land use's log(S) prior statistics from the pre-computed
lookup table (see `data-raw/fit_priors_dSu.R`, bundled as
[dt_prior_stats_dSu](https://nerc-ceh.github.io/socca/reference/dt_prior_stats_dSu.md)).
Shared by
[`get_priors()`](https://nerc-ceh.github.io/socca/reference/get_priors.md)
(single-survey model) and
[`get_priors_dSu()`](https://nerc-ceh.github.io/socca/reference/get_priors_dSu.md),
so the two models' stock priors cannot silently drift apart.

## Usage

``` r
get_logS_prior_stats(
  u,
  dt_prior_stats = dt_prior_stats_dSu,
  prior_type = c("u-specific", "weakly-informative")
)
```

## Arguments

- u:

  canonical land-use code to look up (see
  [`new_socca()`](https://nerc-ceh.github.io/socca/reference/new_socca.md))

- dt_prior_stats:

  pre-computed prior statistics, as produced by
  `data-raw/fit_priors_dSu.R` - defaults to the bundled
  [dt_prior_stats_dSu](https://nerc-ceh.github.io/socca/reference/dt_prior_stats_dSu.md).

- prior_type:

  "u-specific" (default) looks up `u`'s own stock statistics, falling
  back to the pooled row if `u` is absent from the reference dataset;
  "weakly-informative" always returns the pooled row, regardless of `u`

## Value

a one-row data.table with columns `u`, `mean_logS`, `sd_logS`, ...
