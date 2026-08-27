# Plot samples from the change model's joint prior

Plots samples from the change model's joint prior, one facet per
parameter. Each stock parameter's facet is labelled with the land use
whose statistics informed it (see
[`get_priors_dSu()`](https://nerc-ceh.github.io/socca/reference/get_priors_dSu.md)),
so the land-use-specific stock prior is visible at a glance.

## Usage

``` r
plot_priors_dSu(prior, v_u, v_year, v_survey_id)
```

## Arguments

- prior:

  a change-model prior object, as returned by
  [`get_priors_dSu()`](https://nerc-ceh.github.io/socca/reference/get_priors_dSu.md)

- v_u:

  canonical land-use code for `i_u` = 1..n_u, in the same order passed
  to
  [`get_priors_dSu()`](https://nerc-ceh.github.io/socca/reference/get_priors_dSu.md)

- v_year:

  distinct years, in the order passed to
  [`get_priors_dSu()`](https://nerc-ceh.github.io/socca/reference/get_priors_dSu.md)

- v_survey_id:

  distinct survey_ids, in the order passed to
  [`get_priors_dSu()`](https://nerc-ceh.github.io/socca/reference/get_priors_dSu.md)

## Value

a `ggplot` object
