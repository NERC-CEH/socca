# Build a closure computing the change model's log-likelihood

Same factory pattern as
[`make_loglik()`](https://nerc-ceh.github.io/socca/reference/make_loglik.md),
for the multi-survey, land-use-change-aware model. `beta` is indexed by
year (shared across any surveys that fall in the same year); `gamma` is
indexed by survey (`survey_id`), since it represents each survey's own
systematic bias, not a property of the true stock/profile shape.

## Usage

``` r
make_loglik_dSu(dt, dt_landuse, z1, sigma, v_names_p, v_year, v_survey_id)
```

## Arguments

- dt:

  observations, with columns `year`, `survey_id`, `z`, `f_obs`, `rho_fe`

- dt_landuse:

  a `socca` object's `dt_landuse` table (`year`, `u`, `i_u`)

- z1:

  the profile depth to consider, in m

- sigma:

  assumed sd of the carbon-fraction measurement error

- v_names_p:

  `v_theta`'s parameter names, in order (see
  [`get_v_names_p_dSu()`](https://nerc-ceh.github.io/socca/reference/get_v_names_p_dSu.md))

- v_year:

  distinct years being fitted, in the order `v_names_p`'s `beta_t*`
  entries follow

- v_survey_id:

  distinct survey_ids being fitted, in the order `v_names_p`'s
  `gamma_s*` entries follow

## Value

a function of `v_theta` alone, suitable for
[`BayesianTools::createBayesianSetup()`](https://rdrr.io/pkg/BayesianTools/man/createBayesianSetup.html)
