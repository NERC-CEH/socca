# Build the joint prior for the single-survey model

Builds the joint prior for the single-survey model's parameter vector
(`log_S`, `beta`, `gamma`). The stock prior (`log_S`) is
land-use-specific: it looks up pre-computed statistics for `u` via
[`get_logS_prior_stats()`](https://nerc-ceh.github.io/socca/reference/get_logS_prior_stats.md)
(see `data-raw/fit_priors_dSu.R`, which fits these from a multi-site
reference dataset) rather than fitting anything itself - the same lookup
[`get_priors_dSu()`](https://nerc-ceh.github.io/socca/reference/get_priors_dSu.md)
uses, so the two models' stock priors cannot silently drift apart.
`beta`'s prior is not land-use-specific and uses the pooled statistics
from the same lookup table.

## Usage

``` r
get_priors(
  u,
  psi,
  dt_prior_stats = dt_prior_stats_dSu,
  prior_type = c("u-specific", "weakly-informative"),
  cache_file = NULL
)
```

## Arguments

- u:

  canonical land-use code to build the stock prior for (e.g. `"grass"`)

- psi:

  assumed sd of systematic error, a fraction - the prior sd for gamma.
  When `psi` is exactly 0 ("no systematic bias"), a tiny epsilon is used
  instead of a literal 0, since a zero-sd normal prior has infinite
  density at its mean and BayesianTools errors on it.

- dt_prior_stats:

  pre-computed prior statistics - defaults to the bundled
  [dt_prior_stats_dSu](https://nerc-ceh.github.io/socca/reference/dt_prior_stats_dSu.md).

- prior_type:

  "u-specific" (default) looks up `u`'s own stock statistics;
  "weakly-informative" uses the pooled row instead, as if no land-use
  stratification had been done

- cache_file:

  optional path: if it already exists, read the prior from there instead
  of rebuilding it; otherwise build it and write it there. `NULL`
  (default) neither reads nor writes.

## Value

a `BayesianTools` prior object
