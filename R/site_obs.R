#' Get a socca object's observations for one or more survey years
#'
#' Joins `soc$dt_obs` to `soc$dt_core` (by `core_id`) to pull `year` and
#' `survey_id` onto the observation rows, then filters to `years` -
#' replacing the manual `dt <- dt[site_id == ... & year == ...]` every
#' workflow used to do by hand. `survey_id` is needed by the change model
#' (multiple surveys can share a year); the single-survey model simply
#' doesn't use it.
#'
#' @param soc a `socca` object
#' @param years one or more survey years to keep
#' @return `soc$dt_obs`, filtered to `years`, with `year`/`survey_id`
#'   joined on
#' @keywords internal
get_survey_obs <- function(soc, years) {
  core_ids <- soc$dt_core[soc$dt_core$year %in% years, ]$core_id
  dt <- soc$dt_obs[soc$dt_obs$core_id %in% core_ids, ]
  dt <- merge(dt, soc$dt_core[, list(core_id, year, survey_id)], by = "core_id")
  dt
}
