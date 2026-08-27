# Get a socca object's observations for one or more survey years

Joins `soc$dt_obs` to `soc$dt_core` (by `core_id`) to pull `year` and
`survey_id` onto the observation rows, then filters to `years` -
replacing the manual `dt <- dt[site_id == ... & year == ...]` every
workflow used to do by hand. `survey_id` is needed by the change model
(multiple surveys can share a year); the single-survey model simply
doesn't use it.

## Usage

``` r
get_survey_obs(soc, years)
```

## Arguments

- soc:

  a `socca` object

- years:

  one or more survey years to keep

## Value

`soc$dt_obs`, filtered to `years`, with `year`/`survey_id` joined on
