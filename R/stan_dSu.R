#' Stan model for dSu
#'
#' @param n_chains number of chains
#' @param n_iter number of iterations to run
#' @param thin thinning to use
#' @param dt `socca` object
#' @param dt_landuse a `socca` object's `dt_landuse` table (`year`, `u`,
#'   `i_u`)
#' @param z1 the profile depth to consider, in m
#' @param sigma assumed sd of the carbon-fraction measurement error
#' @param v_year distinct years being fitted, in the order `v_names_p`'s
#'   `beta_t*` entries follow
#' @param v_survey_id distinct survey_ids being fitted, in the order
#'   `v_names_p`'s `gamma_s*` entries follow
#' @param v_all_survey suvey years in order
#' @param priors prior parameter specifications
#' @param ... Arguments passed to `rstan::sampling`
#' @return An object of class `stanfit` returned by `rstan::sampling`
stan_dSu <- function(
  n_chains,
  n_iter,
  thin,
  dt = dt,
  dt_landuse,
  z1,
  sigma,
  v_year,
  v_survey_id,
  v_all_survey,
  priors,
  ...
) {
  # set-up the data to pass to stan
  standata <- dSu_stan_data(
    dt = dt,
    dt_landuse = dt_landuse,
    z1 = z1,
    sigma = sigma,
    v_year = v_year,
    v_survey_id = v_survey_id,
    v_all_survey = v_all_survey
  )

  # now sample from the model
  out <- rstan::sampling(
    stanmodels$dSu,
    data = c(standata, priors),
    cores = 4,
    chains = n_chains,
    iter = n_iter,
    thin = thin,
    ...
  )
  return(out)
}


# setup the stan data
dSu_stan_data <- function(
  dt,
  dt_landuse,
  z1,
  sigma,
  v_year,
  v_survey_id,
  v_all_survey
) {
  sdat <- list()
  sdat$sigma <- sigma
  sdat$z1 <- z1
  sdat$v_all_survey <- v_all_survey
  sdat$v_year <- v_year

  sdat$n_years <- nrow(dt_landuse)

  sdat$n_u <- max(dt_landuse$i_u)

  # canonical u for each chronological index i_u = 1..n_u, in order
  sdat$v_u <- dt_landuse$u[match(seq_len(sdat$n_u), dt_landuse$i_u)]

  sdat$z <- dt$z
  sdat$f_obs <- dt$f_obs
  sdat$rho_fe <- dt$rho_fe

  # mappers (index vectors to map between different vector lengths)
  sdat$iv_beta_expander <- match(dt$year, sdat$v_year)
  v_survey_id <- sort(unique(dt$survey_id))
  sdat$iv_gamma_expander <- match(dt$survey_id, v_survey_id)
  sdat$iv_obs_yr_expander <- match(dt$year, dt_landuse$year)

  sdat$N <- length(sdat$iv_obs_yr_expander)
  sdat$n_year <- length(sdat$v_year)
  sdat$n_survey <- length(v_survey_id)

  sdat$n_landuse <- nrow(dt_landuse)
  sdat$v_i_u <- dt_landuse$i_u

  # the first chronological segment is held flat at S_t1 for its entire
  # duration: with no information about how long that land use had already
  # been in place before the record starts, there is no valid elapsed time
  # to apply the exponential-approach-to-equilibrium formula within this
  # segment
  sdat$seg1 <- rle(sdat$v_i_u)$length[1]
  sdat
}

#' Stan prior for the carbon-stock-change model
#'
# Builds the joint prior for the change model's parameter vector
# (`log_S_t1`, `log_S_eq_u1..un`, `beta_t1..t{n_year}`,
# `gamma_s1..s{n_survey}`, `k`). The stock prior (`log_S`) is
# land-use-specific by default: it looks up pre-computed per-land-use
# mean/sd statistics via [get_logS_prior_stats()] (see
# `data-raw/fit_priors_dSu.R`) rather than fitting anything itself - the
# same lookup [get_priors()] (single-survey model) uses, so the two
# models' stock priors cannot silently drift apart. `beta`'s prior is
# never land-use-specific and always uses the pooled statistics from the
# same lookup table. `gamma`'s prior is `N(0, psi)` for every survey,
# reflecting a systematic (not random) measurement bias assumed unknown
# but bounded in magnitude by `psi` - independently for each survey, not
# shared, since two surveys sharing a year can still have different
# biases (see [make_loglik_dSu()]).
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
#' @param cache_file (unused, kept for compatibility with [get_priors_dSu()]
#' @return a list of prior parameters
#' @export
get_priors_dSu_stan <- function(
  v_u,
  n_year,
  n_survey,
  k = 0.0167,
  dt_prior_stats = dt_prior_stats_dSu,
  prior_type = c("u-specific", "weakly-informative"),
  psi,
  cache_file = NULL
) {
  # container
  pdat <- list()

  prior_type <- match.arg(prior_type)
  n_u <- length(v_u)

  # look up each land use's log(S) prior stats - see get_logS_prior_stats()
  v_logS_stats <- lapply(
    v_u,
    get_logS_prior_stats,
    dt_prior_stats = dt_prior_stats,
    prior_type = prior_type
  )

  pdat$logS_mean <- vapply(v_logS_stats, function(x) x$mean_logS, numeric(1))
  pdat$logS_sd <- vapply(v_logS_stats, function(x) x$sd_logS, numeric(1))
  pdat$logS_t1_mean <- pdat$logS_mean[1]
  pdat$logS_t1_sd <- pdat$logS_sd[1]

  # beta
  pdat$prior_beta_mean <- dt_prior_stats$beta$mean
  pdat$prior_beta_sd <- dt_prior_stats$beta$sd

  # k, guessing CV of 5 %
  pdat$k_mean <- k
  pdat$k_sd <- k * 0.05

  # gamma's prior is N(0, psi) for every survey
  # unlike with BayesianTools, we can set psi=0 and the model will work
  pdat$psi <- psi

  # set truncation bounds on normal prior distributions
  pdat$k_lower <- 0
  pdat$k_upper <- 0.1
  pdat$logS_lower <- 1
  pdat$logS_upper <- 5
  pdat$beta_lower <- -8
  pdat$beta_upper <- -1e-6
  # gamma > -1 is a real physical floor: f_pred * (1 + gamma) must stay
  # positive; 1 is generous relative to typical psi values (0-0.4)
  pdat$gamma_lower <- -1
  pdat$gamma_upper <- 1

  pdat
}
