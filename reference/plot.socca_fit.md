# Plot diagnostic views of a `socca_fit`

Builds one diagnostic view on demand, rather than the fixed list of
pre-built `ggplot`s an earlier design eagerly computed for every fit.

## Usage

``` r
# S3 method for class 'socca_fit'
plot(
  x,
  type = c("trace", "posterior", "trajectory", "depth"),
  param = NULL,
  n_samples_to_plot = 50,
  ...
)
```

## Arguments

- x:

  a `socca_fit` object

- type:

  one of `"trace"` (`BayesianTools`'s own MCMC trace plot),
  `"posterior"` (density of one parameter - `param` names it, any column
  of `dt_mcmc`/`dt_change`, or e.g. `"S"` to get `exp(log_S)`
  automatically; defaults to
  `"log_S"`/[`exp()`](https://rdrr.io/r/base/Log.html)'d for the single
  model, `"dS"` for the change model), `"trajectory"` (the full
  stock-over-time reconstruction with land-use shading - change model
  only), or `"depth"` (carbon density vs. depth, with sampled fitted
  lines - `param` selects the year for the change model, default `t1`)

- param:

  see `type`

- n_samples_to_plot:

  for `type = "trajectory"`/`"depth"`, how many draws to sample for the
  individual lines

- ...:

  unused

## Value

a `ggplot` object (or, for `type = "trace"`, whatever
[`BayesianTools::plot.mcmcSampler()`](https://rdrr.io/pkg/BayesianTools/man/plot.mcmcSampler.html)
returns)
