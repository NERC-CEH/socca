# Plot samples from the single-survey model's joint prior

Plot samples from the single-survey model's joint prior

## Usage

``` r
plot_priors(prior, v_names_p = c("log_S", "beta", "gamma"))
```

## Arguments

- prior:

  a prior object, as returned by
  [`get_priors()`](https://nerc-ceh.github.io/socca/reference/get_priors.md)

- v_names_p:

  parameter names, in `prior`'s own order

## Value

a `ggplot` object
