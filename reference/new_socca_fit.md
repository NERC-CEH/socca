# Create a new `socca_fit` object

Internal constructor for `socca_fit` objects, the result of
[`estimate_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock.md)/[`estimate_carbon_stock_change()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock_change.md).
One shared class for both, distinguished by `settings$model` - not a
modified `socca` object (fitting returns a new object referencing the
data it was fit from, the same convention
[`lm()`](https://rdrr.io/r/stats/lm.html)/`stan_fit`/`brms` use).

## Usage

``` r
new_socca_fit(out, dt_mcmc, dt_change = NULL, settings, soc_ref)
```

## Arguments

- out:

  The raw `BayesianTools` sampler output.

- dt_mcmc:

  Posterior draws (not prior), one row per draw, named columns matching
  `settings$v_names_p`.

- dt_change:

  For the change model only: one row per draw, `S_from`, `S_to`, `dS`.
  `NULL` for the single-survey model.

- settings:

  A list recording what produced this fit: `model` (`"single"` or
  `"dSu"`), `site_id`, `t` (single-survey) or `t1`/`t2` (change), `psi`,
  `z1`, `sigma`, `prior_type`, `n_iter`, `n_chains`, `thin`, `start`,
  `v_names_p`, `prior` (the `BayesianTools` prior object - draws from it
  can be regenerated on demand rather than stored), `rhat` (Gelman
  diagnostic, cheap enough to compute eagerly).

- soc_ref:

  The `socca` object this was fit from.

## Value

A `socca_fit` object.

## Details

Deliberately holds posterior draws rather than a fixed list of pre-built
`ggplot`s: MCMC output can be large, and most fits only ever need a
handful of diagnostic views, if any.
[`plot.socca_fit()`](https://nerc-ceh.github.io/socca/reference/plot.socca_fit.md)
builds each view on demand instead.
