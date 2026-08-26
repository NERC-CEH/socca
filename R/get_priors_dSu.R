#' Build the joint prior for the carbon-stock-change model
#'
#' Builds the joint prior for the change model's parameter vector
#' (`log_S_t1`, `log_S_eq_u1..un`, `beta_t1..t{n_year}`,
#' `gamma_s1..s{n_survey}`, `k`). The stock prior (`log_S`) is
#' land-use-specific by default: it looks up pre-computed per-land-use
#' mean/sd statistics via [get_logS_prior_stats()] (see
#' `data-raw/fit_priors_dSu.R`) rather than fitting anything itself - the
#' same lookup [get_priors()] (single-survey model) uses, so the two
#' models' stock priors cannot silently drift apart. `beta`'s prior is
#' never land-use-specific and always uses the pooled statistics from the
#' same lookup table. `gamma`'s prior is `N(0, psi)` for every survey,
#' reflecting a systematic (not random) measurement bias assumed unknown
#' but bounded in magnitude by `psi` - independently for each survey, not
#' shared, since two surveys sharing a year can still have different
#' biases (see [make_loglik_dSu()]).
#'
#' @param v_u canonical land-use code for `i_u` = 1..n_u, in the same
#'   chronological order as a site's `dt_landuse$i_u` (see [new_socca()])
#' @param n_year number of distinct years being fitted (`beta` dimension)
#' @param n_survey number of distinct survey_ids being fitted (`gamma`
#'   dimension) - may exceed `n_year` if any year has more than one survey
#' @param k prior mean for the equilibration rate k, 1/yr
#' @param dt_prior_stats pre-computed prior statistics - defaults to the
#'   bundled [dt_prior_stats_dSu].
#' @param prior_type "u-specific" (default) looks up each land use's own
#'   stock statistics; "weakly-informative" uses the pooled row for every
#'   stock parameter regardless of land use, as if no land-use
#'   stratification had been done - useful for demonstrating sensitivity
#'   to this choice
#' @param psi assumed sd of systematic error, a fraction - the prior sd for
#'   every `gamma_s{j}`. When `psi` is exactly 0 ("no systematic bias"), a
#'   tiny epsilon is used instead of a literal 0, since a zero-sd normal
#'   prior has infinite density at its mean and BayesianTools errors on it
#'   - this keeps gamma a real (if extremely tightly constrained)
#'   parameter, so the parameter vector's length/shape never depends on
#'   `psi`.
#' @param cache_file optional path: if it already exists, read the prior
#'   from there instead of rebuilding it; otherwise build it and write it
#'   there. `NULL` (default) neither reads nor writes.
#' @return a `BayesianTools` prior object
#' @export
get_priors_dSu <- function(
  v_u,
  n_year,
  n_survey,
  k = 0.0167,
  dt_prior_stats = dt_prior_stats_dSu,
  prior_type = c("u-specific", "weakly-informative"),
  psi,
  cache_file = NULL
) {
  if (!is.null(cache_file) && file.exists(cache_file)) {
    return(readRDS(cache_file))
  }
  prior_type <- match.arg(prior_type)
  n_u <- length(v_u)

  # look up each land use's log(S) prior stats - see get_logS_prior_stats(),
  # shared with get_priors() (single-survey model) so the two models' stock
  # priors cannot silently drift apart
  v_logS_stats <- lapply(
    v_u,
    get_logS_prior_stats,
    dt_prior_stats = dt_prior_stats,
    prior_type = prior_type
  )
  v_mean_logS_u <- vapply(v_logS_stats, function(x) x$mean_logS, numeric(1))
  v_sd_logS_u <- vapply(v_logS_stats, function(x) x$sd_logS, numeric(1))

  # log_S_t1's prior comes from the same land use as log_S_eq_u1 (the
  # chronologically-first land use), matching the design rationale that the
  # baseline stock is informed by, not forced to, its land use's equilibrium
  v_mean_logS <- c(v_mean_logS_u[1], v_mean_logS_u)
  v_sd_logS <- c(v_sd_logS_u[1], v_sd_logS_u)

  mean_beta <- dt_prior_stats$beta$mean
  sd_beta <- dt_prior_stats$beta$sd

  # gamma's prior is N(0, psi) for every survey - a literal psi = 0 gives a
  # degenerate (infinite-density) prior, so floor the sd at a tiny epsilon
  # instead; this keeps gamma a real parameter regardless of psi's value
  sd_gamma <- max(psi, 1e-6)

  v_theta <- c(
    v_mean_logS,
    rep(mean_beta, n_year),
    rep(0, n_survey)
  )
  v_theta_sd <- c(
    v_sd_logS,
    rep(sd_beta, n_year),
    rep(sd_gamma, n_survey)
  )
  # add k to vector, guessing CV of 5 %
  v_theta <- c(v_theta, k)
  v_theta_sd <- c(v_theta_sd, k * 0.05)

  # set truncation bounds on normal prior distributions
  lower_logS <- 1
  upper_logS <- 5
  lower_beta <- -8
  upper_beta <- 0
  # gamma > -1 is a real physical floor: f_pred * (1 + gamma) must stay
  # positive; 1 is generous relative to typical psi values (0-0.4)
  lower_gamma <- -1
  upper_gamma <- 1
  lower_k <- 0
  upper_k <- 0.1

  prior <- BayesianTools::createTruncatedNormalPrior(
    mean = v_theta,
    sd = v_theta_sd,
    lower = c(
      rep(lower_logS, n_u + 1),
      rep(lower_beta, n_year),
      rep(lower_gamma, n_survey),
      lower_k
    ),
    upper = c(
      rep(upper_logS, n_u + 1),
      rep(upper_beta, n_year),
      rep(upper_gamma, n_survey),
      upper_k
    )
  )
  if (!is.null(cache_file)) {
    saveRDS(prior, file = cache_file)
  }
  prior
}

#' Plot samples from the change model's joint prior
#'
#' Plots samples from the change model's joint prior, one facet per
#' parameter. Each stock parameter's facet is labelled with the land use
#' whose statistics informed it (see [get_priors_dSu()]), so the
#' land-use-specific stock prior is visible at a glance.
#'
#' @param prior a change-model prior object, as returned by
#'   [get_priors_dSu()]
#' @param v_u canonical land-use code for `i_u` = 1..n_u, in the same order
#'   passed to [get_priors_dSu()]
#' @param v_year distinct years, in the order passed to [get_priors_dSu()]
#' @param v_survey_id distinct survey_ids, in the order passed to
#'   [get_priors_dSu()]
#' @return a `ggplot` object
#' @export
plot_priors_dSu <- function(prior, v_u, v_year, v_survey_id) {
  n_u <- length(v_u)
  v_names_p <- get_v_names_p_dSu(n_u, v_year, v_survey_id)

  dt_prior <- data.table::as.data.table(prior$sampler(10000))
  names(dt_prior) <- v_names_p

  # log_S_t1 shares log_S_eq_u1's land use - both are informed by the same
  # looked-up statistics in get_priors_dSu()
  v_names_logS <- c("log_S_t1", paste0("log_S_eq_u", seq_len(n_u)))
  v_u_by_logS <- c(v_u[1], v_u)
  dt_prior[,
    (v_names_logS) := lapply(.SD, exp),
    .SDcols = v_names_logS
  ]
  data.table::setnames(
    dt_prior,
    v_names_logS,
    paste0(v_names_logS, " (", v_u_by_logS, ")")
  )

  dt_prior <- data.table::melt(
    dt_prior,
    measure.vars = names(dt_prior),
    variable.name = "parameter"
  )

  p <- ggplot2::ggplot(dt_prior, ggplot2::aes(value, fill = parameter))
  p <- p + ggplot2::geom_density()
  p <- p + ggplot2::facet_wrap(~parameter, scale = "free")
  p <- p + ggplot2::guides(fill = "none")
  p
}
