#' Build the joint prior for the single-survey model
#'
#' Builds the joint prior for the single-survey model's parameter vector
#' (`log_S`, `beta`, `gamma`). The stock prior (`log_S`) is land-use-specific:
#' it looks up pre-computed statistics for `u` via [get_logS_prior_stats()]
#' (see `data-raw/fit_priors_dSu.R`, which fits these from a multi-site
#' reference dataset) rather than fitting anything itself - the same lookup
#' [get_priors_dSu()] uses, so the two models' stock priors cannot silently
#' drift apart. `beta`'s prior is not land-use-specific and uses the pooled
#' statistics from the same lookup table.
#'
#' @param u canonical land-use code to build the stock prior for (e.g.
#'   `"grass"`)
#' @param psi assumed sd of systematic error, a fraction - the prior sd for
#'   gamma. When `psi` is exactly 0 ("no systematic bias"), a tiny epsilon
#'   is used instead of a literal 0, since a zero-sd normal prior has
#'   infinite density at its mean and BayesianTools errors on it.
#' @param dt_prior_stats pre-computed prior statistics - defaults to the
#'   bundled [dt_prior_stats_dSu].
#' @param prior_type "u-specific" (default) looks up `u`'s own stock
#'   statistics; "weakly-informative" uses the pooled row instead, as if no
#'   land-use stratification had been done
#' @param cache_file optional path: if it already exists, read the prior
#'   from there instead of rebuilding it; otherwise build it and write it
#'   there. `NULL` (default) neither reads nor writes.
#' @return a `BayesianTools` prior object
#' @export
get_priors <- function(
  u,
  psi,
  dt_prior_stats = dt_prior_stats_dSu,
  prior_type = c("u-specific", "weakly-informative"),
  cache_file = NULL
) {
  if (!is.null(cache_file) && file.exists(cache_file)) {
    return(readRDS(cache_file))
  }
  prior_type <- match.arg(prior_type)
  logS_stats <- get_logS_prior_stats(u, dt_prior_stats, prior_type)
  mean_beta <- dt_prior_stats$beta$mean
  sd_beta <- dt_prior_stats$beta$sd

  # gamma's prior is N(0, psi); floor the sd at a tiny epsilon when psi = 0,
  # so gamma stays a real (if extremely tightly constrained) parameter
  # rather than a literal zero-sd (infinite-density) prior
  sd_gamma <- max(psi, 1e-6)

  v_theta <- c(logS_stats$mean_logS, mean_beta, 0)
  v_theta_sd <- c(logS_stats$sd_logS, sd_beta, sd_gamma)

  # gamma > -1 is a real physical floor: f_pred * (1 + gamma) must stay
  # positive; 1 is generous relative to typical psi values (0-0.4)
  prior <- BayesianTools::createTruncatedNormalPrior(
    mean = v_theta,
    sd = v_theta_sd,
    lower = c(1, -8, -1),
    upper = c(5, 0, 1)
  )
  if (!is.null(cache_file)) {
    saveRDS(prior, file = cache_file)
  }
  prior
}

#' Plot samples from the single-survey model's joint prior
#'
#' @param prior a prior object, as returned by [get_priors()]
#' @param v_names_p parameter names, in `prior`'s own order
#' @return a `ggplot` object
#' @export
plot_priors <- function(prior, v_names_p = c("log_S", "beta", "gamma")) {
  dt_prior <- data.table::as.data.table(prior$sampler(10000))
  names(dt_prior) <- v_names_p
  dt_prior[, source := "prior"]
  dt_prior[, S := exp(log_S)]
  dt_prior[, log_S := NULL]
  dt_prior <- data.table::melt(
    dt_prior,
    id.vars = c("source"),
    variable.name = "parameter"
  )

  p <- ggplot2::ggplot(dt_prior, ggplot2::aes(value, fill = parameter))
  p <- p + ggplot2::geom_density()
  p <- p + ggplot2::facet_wrap(~parameter, scale = "free")
  p
}
