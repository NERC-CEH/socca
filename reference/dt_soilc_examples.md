# Raw multi-site example data for building `socca` objects

A slice of `data-raw/dt_soilc.rds` (itself not bundled - see
`data-raw/dt_soilc_examples.R`) for four real site_ids, kept in the same
flat, one-row-per-depth-interval-per-core shape the full reference table
has - not pre-split into `dt_obs`/`dt_core`/ `dt_site`, and not
pre-filtered to a single `loc_id` per site, so reshaping it is real
content for
[`vignette("building-a-socca-object")`](https://nerc-ceh.github.io/socca/articles/building-a-socca-object.md)
rather than already done. Deliberately structurally varied in realistic
ways: Chimney Meadows (Ward survey) has a single `loc_id` and land use;
GREEN's (ELUM survey) two `loc_id`s happen to share one land use; E.
Drayton's and Aber's (both ELUM survey) `loc_id`s each span more than
one land use - real subplot heterogeneity, not a data error. See
`split_dt_soilc_one_site()` in `tests/testthat/helper-dt_soilc.R` for
the same splitting logic in test form.

## Usage

``` r
dt_soilc_examples
```

## Format

A data.table, one row per depth interval per core: `site_id`, `site`,
`survey`, `region`, `lon`, `lat`, `loc_id`, `core_id`, `year`,
`land_use`, `land_use_sub`, `u`, `i`, `z`, `d`, `rho_fe`, `rho_c`,
`f_obs`, plus derived cumulative-stock columns (`s_fei`, `S_fez`,
`s_ci`, `S_cz`, `z2`).

## Source

`data-raw/dt_soilc_examples.R`
