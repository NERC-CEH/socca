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
#' Easter Bush's real observations from `data-raw/dt_soilc.rds`, with a
#' hand-built land-use history matching what `soccatoa_stats`'s
#' `estimating_change.qmd` has long used (grass until 2010, crops after).
#' Used by tests and examples in place of re-deriving a `socca` object
#' from raw data every time.
#'
#' @format A [socca()] object.
#' @source `data-raw/soc_EB.R`
"soc_EB"
