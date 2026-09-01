#' Build a closure computing the change model's log-likelihood
#'
#' Same factory pattern as [make_loglik()], for the multi-survey,
#' land-use-change-aware model. `beta` is indexed by year (shared across
#' any surveys that fall in the same year); `gamma` is indexed by survey
#' (`survey_id`), since it represents each survey's own systematic bias,
#' not a property of the true stock/profile shape.
#'
#' @param dt observations, with columns `year`, `survey_id`, `z`, `f_obs`,
#'   `rho_fe`
#' @param dt_landuse a `socca` object's `dt_landuse` table (`year`, `u`,
#'   `i_u`)
#' @param z1 the profile depth to consider, in m
#' @param sigma assumed sd of the carbon-fraction measurement error
#' @param v_names_p `v_theta`'s parameter names, in order (see
#'   [get_v_names_p_dSu()])
#' @param v_year distinct years being fitted, in the order `v_names_p`'s
#'   `beta_t*` entries follow
#' @param v_survey_id distinct survey_ids being fitted, in the order
#'   `v_names_p`'s `gamma_s*` entries follow
#' @return a function of `v_theta` alone, suitable for
#'   `BayesianTools::createBayesianSetup()`
#' @keywords internal
make_loglik_dSu <- function(
  dt,
  dt_landuse,
  z1,
  sigma,
  v_names_p,
  v_year,
  v_survey_id
) {
  n_u <- max(dt_landuse$i_u)
  n_year <- length(v_year)
  n_survey <- length(v_survey_id)

  # dt$year/dt$survey_id, dt_landuse$year, v_year and v_survey_id are all
  # fixed for the lifetime of this closure - only v_theta's values change
  # between calls - so which row of dt_S/v_beta_yr/v_gamma_svy each
  # observation maps to can be resolved once here, rather than re-matched
  # on every call. This includes dt_S$year (get_S_tu()'s own output
  # below): it's always dt_landuse$year unchanged - get_S_tu() reads
  # dt_landuse$year straight through, and its own setkey() is a no-op
  # re-sort since dt_landuse is already sorted by year (guaranteed by
  # pad_data()) - dt_S$S is what actually changes between calls, not
  # which year each row is.
  i_dt_in_landuseyear <- match(dt$year, dt_landuse$year)
  i_dt_in_vyear <- match(dt$year, v_year)
  i_dt_in_vsurvey <- match(dt$survey_id, v_survey_id)

  function(v_theta) {
    # reference by position, not name - the number (and so names) of
    # parameters depends on n_u/n_year/n_survey
    # first element is log_S_t1: the stock at the very first chronological
    # segment, decoupled from any land-use's equilibrium
    log_S_t1 <- v_theta[1]
    # next n_u elements are the per-land-use-category equilibrium log
    # stocks, one genuine value per category (i_u = 1..n_u), including
    # whichever category is chronologically first
    v_logS_eq_u <- v_theta[2:(n_u + 1)]
    # next are beta values, one per distinct year
    v_beta_yr <- v_theta[(n_u + 2):(n_u + 1 + n_year)]
    # next are gamma values, one per distinct survey - may outnumber
    # beta's years if any year has more than one survey
    v_gamma_svy <- v_theta[(n_u + 2 + n_year):(n_u + 1 + n_year + n_survey)]
    # k is the last element
    k <- v_theta[length(v_theta)]

    dt_S <- get_S_tu(
      dt_landuse = dt_landuse,
      log_S_t1 = log_S_t1,
      v_logS_eq_u = v_logS_eq_u,
      k = k
    )
    # predicted S for each obs row's year (dt_S$S is the only part of
    # this that actually changes between calls - see the precomputed
    # index above)
    v_S <- dt_S$S[i_dt_in_landuseyear]

    # beta by year (shared across co-located surveys); gamma by survey
    v_beta <- v_beta_yr[i_dt_in_vyear]
    v_gamma <- v_gamma_svy[i_dt_in_vsurvey]

    v_log_rho_z0 <- log((v_S * v_beta) / (exp(v_beta * z1) - 1))
    v_rho <- exp(v_log_rho_z0 + v_beta * dt$z)
    v_f_pred <- v_rho / dt$rho_fe
    v_f_pred <- v_f_pred + v_gamma * v_f_pred

    v_prob <- stats::dnorm(dt$f_obs, mean = v_f_pred, sd = sigma, log = TRUE)
    loglik <- sum(v_prob)
    # BayesianTools expects -Inf (not NA) to signal an invalid/rejected
    # draw - e.g. an unmatched year/survey_id in the lookups above would
    # otherwise poison the whole log-likelihood with NA
    if (is.na(loglik)) {
      return(-Inf)
    }
    loglik
  }
}
