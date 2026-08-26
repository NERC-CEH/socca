#' Look up one land use's log(S) prior statistics
#'
#' Looks up one land use's log(S) prior statistics from the pre-computed
#' lookup table (see `data-raw/fit_priors_dSu.R`, bundled as
#' [dt_prior_stats_dSu]). Shared by [get_priors()] (single-survey model)
#' and [get_priors_dSu()], so the two models' stock priors cannot silently
#' drift apart.
#'
#' @param u canonical land-use code to look up (see [new_socca()])
#' @param dt_prior_stats pre-computed prior statistics, as produced by
#'   `data-raw/fit_priors_dSu.R` - defaults to the bundled
#'   [dt_prior_stats_dSu].
#' @param prior_type "u-specific" (default) looks up `u`'s own stock
#'   statistics, falling back to the pooled row if `u` is absent from the
#'   reference dataset; "weakly-informative" always returns the pooled
#'   row, regardless of `u`
#' @return a one-row data.table with columns `u`, `mean_logS`, `sd_logS`, ...
#' @export
get_logS_prior_stats <- function(
  u,
  dt_prior_stats = dt_prior_stats_dSu,
  prior_type = c("u-specific", "weakly-informative")
) {
  prior_type <- match.arg(prior_type)
  dt_logS_by_u <- dt_prior_stats$logS_by_u
  if (prior_type == "weakly-informative") {
    return(dt_logS_by_u[u == "pooled"])
  }
  this_u <- as.character(u)
  row <- dt_logS_by_u[u == this_u]
  if (nrow(row) == 0) {
    row <- dt_logS_by_u[u == "pooled"]
  }
  row
}
