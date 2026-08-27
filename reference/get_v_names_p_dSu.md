# Build the log-likelihood parameter-name vector for the change model

The single source of truth for
[`estimate_carbon_stock_change()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock_change.md)'s
`v_theta` naming/ordering, shared with
[`make_loglik_dSu()`](https://nerc-ceh.github.io/socca/reference/make_loglik_dSu.md)
so they cannot drift apart. `beta` is indexed by year (shared across any
surveys that fall in the same year); `gamma` is indexed by survey
(`survey_id`), since it represents each survey's own systematic
measurement bias, not a property of the true stock or profile shape -
two surveys sharing a year get independent `gamma`s. Names use the
actual year/`survey_id` label, sanitized with
[`make.names()`](https://rdrr.io/r/base/make.names.html), rather than a
positional index, since `gamma` can genuinely outnumber `beta` and
`survey_id`s aren't a clean sequence.

## Usage

``` r
get_v_names_p_dSu(n_u, v_year, v_survey_id)
```

## Arguments

- n_u:

  number of distinct canonical land-use categories at this site

- v_year:

  distinct years used for fitting (indexes `beta`)

- v_survey_id:

  distinct survey_ids used for fitting (indexes `gamma`)
