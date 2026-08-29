# Raw multi-site example data for building `socca` objects

A slice of `data-raw/dt_soilc_clean.rds` (itself not bundled - see
`data-raw/dt_soilc_examples.R`) for four real site_ids, kept in the same
flat, one-row-per-depth-interval-per-core shape the full reference table
has - not pre-split into `dt_obs`/`dt_core`/ `dt_site`, and not
pre-filtered to a single `loc_id` per site, so reshaping it is real
content for
[`vignette("building-a-socca-object")`](https://nerc-ceh.github.io/socca/articles/building-a-socca-object.md)
rather than already done. Deliberately structurally varied in realistic
ways: Chimney Meadows (Ward study) has a single `loc_id` and land use;
GREEN's (ELUM study) two `loc_id`s happen to share one land use; E.
Drayton's and Aber's (both ELUM study) `loc_id`s each span more than one
land use - real subplot heterogeneity, not a data error. `group_id`
(`site_id` + `u`) identifies each distinct (site, land use) combination,
spanning as many `loc_id`s as share that land use within the site - e.g.
E. Drayton's three separate "woods" locations all share one `group_id`,
so they can be analysed together rather than one `loc_id` at a time. See
`split_dt_soilc_one_site()` in `tests/testthat/helper-dt_soilc.R` for
the same splitting logic in test form.

## Usage

``` r
dt_soilc_examples
```

## Format

A data.table, one row per depth interval per core: `site_id`, `site`,
`study`, `region`, `lon`, `lat`, `loc_id`, `group_id`, `core_id`,
`core_type`, `year`, `land_use`, `land_use_sub`, `land_use_sub_flag`,
`u`, `i`, `z`, `d`, `rho_fe`, `rho_c`, `f_obs`, plus derived
cumulative-stock columns (`s_fei`, `S_fez`, `s_ci`, `S_cz`, `z2`).

## Source

`data-raw/dt_soilc_examples.R`
