# Run MCMC, or read/extend a cached run

Shared by
[`estimate_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock.md)
and
[`estimate_carbon_stock_change()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock_change.md):
collapses the old `save_file`/`reread`/`label` triplet into one
`cache_file` path. If `cache_file` exists, read it (extending it via
[`BayesianTools::runMCMC()`](https://rdrr.io/pkg/BayesianTools/man/runMCMC.html)
first if `restart = TRUE`); otherwise fit fresh via
[`BayesianTools::runMCMC()`](https://rdrr.io/pkg/BayesianTools/man/runMCMC.html).
Writes back to `cache_file` whenever new sampling happened (a fresh fit,
or an extension).

## Usage

``` r
run_or_cache_mcmc(
  loglik_fn,
  prior,
  n_iter,
  n_chains,
  thin,
  cache_file,
  restart
)
```

## Arguments

- loglik_fn:

  a function of `v_theta` alone (see
  [`make_loglik()`](https://nerc-ceh.github.io/socca/reference/make_loglik.md)/
  [`make_loglik_dSu()`](https://nerc-ceh.github.io/socca/reference/make_loglik_dSu.md))

- prior:

  a `BayesianTools` prior object

- n_iter, n_chains, thin:

  passed to
  [`BayesianTools::runMCMC()`](https://rdrr.io/pkg/BayesianTools/man/runMCMC.html)'s
  `settings`

- cache_file:

  optional path to read from/write to. `NULL` neither reads nor writes.

- restart:

  if `TRUE` and `cache_file` exists, extend the loaded sampler by
  `n_iter` more iterations

## Value

the `BayesianTools` sampler output
