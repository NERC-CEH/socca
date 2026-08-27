# Identify stock parameters with no directly-informing survey

Identifies which
[`get_S_tu()`](https://nerc-ceh.github.io/socca/reference/get_S_tu.md)-family
stock parameters (`log_S_t1`, and each land-use category's
`log_S_eq_u{j}`) have zero directly-informing surveys, given the real
land-use segment structure in `dt_landuse` and the actual survey years -
a necessary (not sufficient) identifiability diagnostic. Not an error:
an unsupported parameter's posterior will simply track its prior (e.g. a
rare/non-recurring land use never itself surveyed while active, or no
survey inside the very first segment). A survey landing in the first
segment supports `log_S_t1` only, not that segment's category's own
equilibrium - the first segment never reads `v_logS_eq_u`/`m_logS_eq_u`
at all (see
[`get_S_tu()`](https://nerc-ceh.github.io/socca/reference/get_S_tu.md)/[`get_S_tu_draws()`](https://nerc-ceh.github.io/socca/reference/get_S_tu_draws.md)).

## Usage

``` r
get_unsupported_stock_dSu(dt_landuse, v_year_survey, n_u)
```

## Arguments

- dt_landuse:

  a `socca` object's `dt_landuse` table (`year`, `i_u`)

- v_year_survey:

  sorted vector of unique survey years

- n_u:

  number of land-use categories

## Value

character vector of unsupported parameter names, `character(0)` if every
stock parameter has at least one supporting survey
