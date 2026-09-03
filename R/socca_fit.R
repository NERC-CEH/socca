#' Create a new `socca_fit` object
#'
#' Internal constructor for `socca_fit` objects, the result of
#' [estimate_carbon_stock()]/[estimate_carbon_stock_change()]. One shared
#' class for both, distinguished by `settings$model` - not a modified
#' `socca` object (fitting returns a new object referencing the data it
#' was fit from, the same convention `lm()`/`stan_fit`/`brms` use).
#'
#' Deliberately holds posterior draws rather than a fixed list of
#' pre-built `ggplot`s: MCMC output can be large, and most fits only ever
#' need a handful of diagnostic views, if any. [plot.socca_fit()] builds
#' each view on demand instead.
#'
#' @param out The raw `BayesianTools` sampler output.
#' @param dt_mcmc Posterior draws (not prior), one row per draw, named
#'   columns matching `settings$v_names_p`.
#' @param dt_change For the change model only: one row per draw, `S_from`,
#'   `S_to`, `dS`. `NULL` for the single-survey model.
#' @param settings A list recording what produced this fit: `model`
#'   (`"single"` or `"dSu"`), `site_id`, `t` (single-survey) or `t1`/`t2`
#'   (change), `psi`, `z1`, `sigma`, `prior_type`, `n_iter`, `n_chains`,
#'   `thin`, `start`, `v_names_p`, `prior` (the `BayesianTools` prior
#'   object - draws from it can be regenerated on demand rather than
#'   stored), `rhat` (Gelman diagnostic, cheap enough to compute eagerly).
#' @param soc_ref The `socca` object this was fit from.
#' @return A `socca_fit` object.
#' @keywords internal
new_socca_fit <- function(out, dt_mcmc, dt_change = NULL, settings, soc_ref) {
  x <- list(
    out = out,
    dt_mcmc = dt_mcmc,
    dt_change = dt_change,
    settings = settings,
    soc_ref = soc_ref
  )
  class(x) <- c("socca_fit", "list")
  x
}

#' @export
#' @method print socca_fit
print.socca_fit <- function(x, ...) {
  s <- x$settings
  cat("<socca_fit> object -", x$soc_ref$dt_site$site, "\n")
  if (s$model == "single") {
    cat("model: single-survey, year", s$t, "\n")
  } else {
    cat(
      "model: change,",
      s$t1,
      "->",
      s$t2,
      "(",
      length(s$v_survey_id),
      "survey(s) fitted jointly )\n"
    )
  }
  cat("psi =", s$psi, ", prior_type =", s$prior_type, "\n")
  cat(nrow(x$dt_mcmc), "posterior draws, rhat:\n")
  print(s$rhat)
  invisible(x)
}

#' @export
#' @method summary socca_fit
summary.socca_fit <- function(object, ...) {
  s <- object$settings
  cat("Summary of <socca_fit> object -", object$soc_ref$dt_site$site, "\n")
  cat("---------------------------------\n")
  if (s$model == "single") {
    cat("S at year", s$t, ":\n")
    print(summary(exp(object$dt_mcmc$log_S)))
  } else {
    cat("S at year", s$t1, ":\n")
    print(summary(object$dt_change$S_from))
    cat("\nS at year", s$t2, ":\n")
    print(summary(object$dt_change$S_to))
    cat("\ndS (", s$t1, "->", s$t2, "):\n")
    print(summary(object$dt_change$dS))
  }
  invisible(object)
}

# Resolves `param` to a plottable numeric vector: a direct dt_mcmc/dt_change
# column, or exp(log_<param>) if that log-scale column exists instead (so
# e.g. param = "S" finds "log_S" and exponentiates it).
get_fit_values <- function(x, param) {
  if (param %in% names(x$dt_mcmc)) {
    return(x$dt_mcmc[[param]])
  }
  if (!is.null(x$dt_change) && param %in% names(x$dt_change)) {
    return(x$dt_change[[param]])
  }
  log_param <- paste0("log_", param)
  if (log_param %in% names(x$dt_mcmc)) {
    return(exp(x$dt_mcmc[[log_param]]))
  }
  stop(
    "unknown param '",
    param,
    "' - not a column of dt_mcmc/dt_change, ",
    "and no log_",
    param,
    " to exponentiate",
    call. = FALSE
  )
}
