# Estimate carbon stock change between two surveys

Fits the change model and reports the change in stock between `t1` and
`t2`, read directly off the reconstructed stock trajectory rather than a
separate `delta_t` computation (an earlier version of this model took an
explicit elapsed time, which silently conflated "years since the last
survey" with "years since the last land-use change" - only the same if
the change happened exactly at `t1`). `t1`/`t2` need not be exact survey
years - only within `dt_landuse`'s coverage - since `S` is always read
off the continuous trajectory, supporting interpolation/ extrapolation
to any covered year. Absorbs what was `get_posterior_dSu()` in
`soccatoa_stats`.

## Usage

``` r
estimate_carbon_stock_change(
  soc,
  t1,
  t2,
  use_years = NULL,
  psi = 0,
  z1 = 0.8,
  sigma = NULL,
  prior_type = c("u-specific", "weakly-informative"),
  n_iter = 60000,
  n_chains = 1,
  thin = NULL,
  start = NULL,
  cache_file = NULL,
  restart = FALSE
)
```

## Arguments

- soc:

  a `socca` object, with a non-`NULL` `dt_landuse`

- t1, t2:

  the two years to report the change in stock between - must fall within
  `soc$dt_landuse`'s coverage, but need not be exact survey years

- use_years:

  which years' observations to fit against. `NULL` (default) uses every
  one of `soc`'s survey years that falls within `dt_landuse`'s coverage
  (others are excluded with a
  [`message()`](https://rdrr.io/r/base/message.html), not a hard stop) -
  the richer, default behaviour. Supplied explicitly (e.g. `c(t1, t2)`),
  only those years are used, and each must have real core data
  ([`stop()`](https://rdrr.io/r/base/stop.html) if not).

- psi:

  assumed sd of systematic error, a fraction (see
  [`get_priors_dSu()`](https://nerc-ceh.github.io/socca/reference/get_priors_dSu.md))

- z1:

  the profile depth to consider, in m

- sigma:

  assumed sd of the carbon-fraction measurement error. `NULL` (default)
  computes it as `mean(f_obs, na.rm = TRUE) * 0.1` from `use_years`'s
  own observations.

- prior_type:

  "u-specific" (default) or "weakly-informative" - see
  [`get_priors_dSu()`](https://nerc-ceh.github.io/socca/reference/get_priors_dSu.md)

- n_iter, n_chains:

  MCMC sampling settings, passed to
  [`BayesianTools::runMCMC()`](https://rdrr.io/pkg/BayesianTools/man/runMCMC.html)

- thin, start:

  MCMC sampling settings, passed to
  [`BayesianTools::runMCMC()`](https://rdrr.io/pkg/BayesianTools/man/runMCMC.html)/`getSample()`.
  `NULL` (default) computes both from `n_iter`, the way `soccatoa_stats`
  previously did by hand before every fit (`thin`: DREAMzs's iteration
  count per sub-chain divided down to about 30000 total post-thinning
  samples; `start`: the first fifth of samples per sub-chain, as
  burn-in).

- cache_file:

  optional path: if it already exists, read the fit from there instead
  of rerunning MCMC (extending it first if `restart = TRUE`); otherwise
  fit and write the result there. `NULL` (default) neither reads nor
  writes.

- restart:

  if `TRUE` and `cache_file` exists, extend the loaded sampler by
  `n_iter` more iterations rather than just reading it as-is

## Value

a
[`new_socca_fit()`](https://nerc-ceh.github.io/socca/reference/new_socca_fit.md)
object
