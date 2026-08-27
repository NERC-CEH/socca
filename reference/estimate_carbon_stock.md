# Estimate carbon stock at a single survey

Fits the single-survey model: the posterior distribution of carbon stock
`S` at one year `t`, given that year's core observations at `soc`'s
site. Absorbs what was `get_posterior()` in `soccatoa_stats`, adapted to
take a `socca` object explicitly instead of relying on `.GlobalEnv` -
see
[`make_loglik()`](https://nerc-ceh.github.io/socca/reference/make_loglik.md)
for why that could not simply become more parameters.

## Usage

``` r
estimate_carbon_stock(
  soc,
  t,
  psi = 0,
  z1 = 0.8,
  sigma = NULL,
  prior_type = c("u-specific", "weakly-informative"),
  n_iter = 36000,
  n_chains = 1,
  thin = 1,
  start = 100,
  cache_file = NULL,
  restart = FALSE
)
```

## Arguments

- soc:

  a `socca` object

- t:

  survey year to estimate stock for - must be one of `soc$dt_core$year`

- psi:

  assumed sd of systematic error, a fraction (see
  [`get_priors()`](https://nerc-ceh.github.io/socca/reference/get_priors.md))

- z1:

  the profile depth to consider, in m

- sigma:

  assumed sd of the carbon-fraction measurement error. `NULL` (default)
  computes it as `mean(f_obs, na.rm = TRUE) * 0.1` from `t`'s own
  observations - deliberately computed *after* subsetting to this
  survey, not from a larger pooled dataset.

- prior_type:

  "u-specific" (default) or "weakly-informative" - see
  [`get_priors()`](https://nerc-ceh.github.io/socca/reference/get_priors.md)

- n_iter, n_chains, thin, start:

  MCMC sampling settings, passed to
  [`BayesianTools::runMCMC()`](https://rdrr.io/pkg/BayesianTools/man/runMCMC.html)/`getSample()`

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
