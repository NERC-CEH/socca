#' Pre-computed stock-prior statistics by canonical land use
#'
#' Per-land-use `log(S)` prior mean/sd, plus a pooled `beta` prior, fitted
#' from a multi-site reference dataset by `data-raw/fit_priors_dSu.R` -
#' one hierarchical mixed model (`log(rho_c) ~ z * u + (z |
#' site_id/loc_id)`) across all pooled raw depth observations, mirroring
#' the method of Levy et al. 2024e's own analysis repo. `mean_logS`/
#' `sd_logS` reflect a *new* site's predictive spread for that land use
#' (population-level estimate plus site/location random-effect variance),
#' not just the fitted curve's own precision. Used by
#' [get_priors()]/[get_priors_dSu()] (via [get_logS_prior_stats()]) as the
#' default `dt_prior_stats`.
#'
#' @format A list with two elements:
#' \describe{
#'   \item{logS_by_u}{A data.table with one row per canonical land use, plus
#'     a `"pooled"` fallback row: `u`, `mean_logS`, `sd_logS`,
#'     `n_rows_used`, `n_groups_used` (distinct `site_id`:`loc_id`
#'     combinations).}
#'   \item{beta}{A list with `mean`/`sd` for the pooled depth-decay slope
#'     prior (not stratified by land use).}
#' }
#' @source `data-raw/fit_priors_dSu.R`
"dt_prior_stats_dSu"

#' A real, single-site example `socca` object (Easter Bush)
#'
#' Easter Bush's real observations from `data-raw/dt_soilc_clean.rds`, with a
#' hand-built land-use history matching what `soccatoa_stats`'s
#' `estimating_change.qmd` has long used (grass until 2010, crops after).
#' Used by tests and examples in place of re-deriving a `socca` object
#' from raw data every time.
#'
#' @format A [socca()] object.
#' @source `data-raw/soc_EB.R`
"soc_EB"

#' Raw multi-site example data for building `socca` objects
#'
#' A slice of `data-raw/dt_soilc_clean.rds` (itself not bundled - see
#' `data-raw/dt_soilc_examples.R`) for four real site_ids, kept in the
#' same flat, one-row-per-depth-interval-per-core shape the full
#' reference table has - not pre-split into `dt_obs`/`dt_core`/
#' `dt_site`, and not pre-filtered to a single `loc_id` per site, so
#' reshaping it is real content for `vignette("building-a-socca-object")`
#' rather than already done. Deliberately structurally varied in
#' realistic ways: Chimney Meadows (Ward study) has a single `loc_id`
#' and land use; GREEN's (ELUM study) two `loc_id`s happen to share one
#' land use; E. Drayton's and Aber's (both ELUM study) `loc_id`s each
#' span more than one land use - real subplot heterogeneity, not a data
#' error. `group_id` (`site_id` + `u`) identifies each distinct
#' (site, land use) combination, spanning as many `loc_id`s as share
#' that land use within the site - e.g. E. Drayton's three separate
#' "woods" locations all share one `group_id`, so they can be analysed
#' together rather than one `loc_id` at a time. See
#' `split_dt_soilc_one_site()` in `tests/testthat/helper-dt_soilc.R` for
#' the same splitting logic in test form.
#'
#' @format A data.table, one row per depth interval per core: `site_id`,
#'   `site`, `study`, `region`, `lon`, `lat`, `loc_id`, `group_id`,
#'   `core_id`, `core_type`, `year`, `land_use`, `land_use_sub`,
#'   `land_use_sub_flag`, `u`, `i`, `z`, `d`, `rho_fe`, `rho_c`, `f_obs`,
#'   plus derived cumulative-stock columns (`s_fei`, `S_fez`, `s_ci`,
#'   `S_cz`, `z2`).
#' @source `data-raw/dt_soilc_examples.R`
"dt_soilc_examples"
