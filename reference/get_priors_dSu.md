# Build the joint prior for the carbon-stock-change model

Builds the joint prior for the change model's parameter vector
(`log_S_t1`, `log_S_eq_u1..un`, `beta_t1..t{n_year}`,
`gamma_s1..s{n_survey}`, `k`). The stock prior (`log_S`) is
land-use-specific by default: it looks up pre-computed per-land-use
mean/sd statistics via
[`get_logS_prior_stats()`](https://nerc-ceh.github.io/socca/reference/get_logS_prior_stats.md)
(see `data-raw/fit_priors_dSu.R`) rather than fitting anything itself -
the same lookup
[`get_priors()`](https://nerc-ceh.github.io/socca/reference/get_priors.md)
(single-survey model) uses, so the two models' stock priors cannot
silently drift apart. `beta`'s prior is never land-use-specific and
always uses the pooled statistics from the same lookup table. `gamma`'s
prior is `N(0, psi)` for every survey, reflecting a systematic (not
random) measurement bias assumed unknown but bounded in magnitude by
`psi` - independently for each survey, not shared, since two surveys
sharing a year can still have different biases (see
[`make_loglik_dSu()`](https://nerc-ceh.github.io/socca/reference/make_loglik_dSu.md)).

## Usage

``` r
get_priors_dSu(
  v_u,
  n_year,
  n_survey,
  k = 0.0167,
  dt_prior_stats = dt_prior_stats_dSu,
  prior_type = c("u-specific", "weakly-informative"),
  psi,
  cache_file = NULL
)
```

## Arguments

- v_u:

  canonical land-use code for `i_u` = 1..n_u, in the same chronological
  order as a site's `dt_landuse$i_u` (see
  [`new_socca()`](https://nerc-ceh.github.io/socca/reference/new_socca.md))

- n_year:

  number of distinct years being fitted (`beta` dimension)

- n_survey:

  number of distinct survey_ids being fitted (`gamma` dimension) - may
  exceed `n_year` if any year has more than one survey

- k:

  prior mean for the equilibration rate k, 1/yr

- dt_prior_stats:

  pre-computed prior statistics - defaults to the bundled
  [dt_prior_stats_dSu](https://nerc-ceh.github.io/socca/reference/dt_prior_stats_dSu.md).

- prior_type:

  "u-specific" (default) looks up each land use's own stock statistics;
  "weakly-informative" uses the pooled row for every stock parameter
  regardless of land use, as if no land-use stratification had been
  done - useful for demonstrating sensitivity to this choice

- psi:

  assumed sd of systematic error, a fraction - the prior sd for every
  `gamma_s{j}`. When `psi` is exactly 0 ("no systematic bias"), a tiny
  epsilon is used instead of a literal 0, since a zero-sd normal prior
  has infinite density at its mean and BayesianTools errors on it

  - this keeps gamma a real (if extremely tightly constrained)
    parameter, so the parameter vector's length/shape never depends on
    `psi`.

- cache_file:

  optional path: if it already exists, read the prior from there instead
  of rebuilding it; otherwise build it and write it there. `NULL`
  (default) neither reads nor writes.

## Value

a `BayesianTools` prior object
