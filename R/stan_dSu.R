#' Stan model for dSu
#'
#' @param ... Arguments passed to `rstan::sampling`
#' @param dt `socca` object
#' @param n_chains number of chains
#' @param n_iter number of iterations to run
#' @param thin thinning to use
#' @return An object of class `stanfit` returned by `rstan::sampling`
#'
stan_dSu <- function(n_chains, n_iter, thin,
        dt=dt,
        dt_landuse,
        z1 = z1,
        sigma = sigma,
        v_year = v_year,
        v_survey_id = v_survey_id,
        v_all_survey = v_all_survey,
                     ...) {

  # set-up the data to pass to stan
  standata <- dSu_stan_data(
        dt=dt,
        dt_landuse=dt_landuse,
        z1 = z1,
        sigma = sigma,
        v_year = v_year,
        v_survey_id = v_survey_id,
        v_all_survey = v_all_survey)

  priors <- dSu_stan_priors(standata)

  # now sample from the model
  out <- rstan::sampling(stanmodels$dSu, data = c(standata, priors),
                         cores=4, chains=n_chains, iter=n_iter, thin=thin,
                         ...)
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
        v_all_survey){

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



dSu_stan_priors <- function(sdat){

  pdat <- list()
  # prior info
  pdat$prior_beta_mean <- dt_prior_stats_dSu$beta$mean
  pdat$prior_beta_sd <- dt_prior_stats_dSu$beta$sd
  pdat$k_mean <- 0.0167

  v_logS_stats <- lapply(
    sdat$v_u,
    get_logS_prior_stats,
    dt_prior_stats = dt_prior_stats_dSu) |>
    do.call(what=rbind)


  pdat$logS_mean <- v_logS_stats$mean_logS
  pdat$logS_sd <- v_logS_stats$sd_logS
  pdat$logS_t1_mean <- pdat$logS_mean[1]
  pdat$logS_t1_sd <- pdat$logS_sd[1]
  pdat$psi <- 0

  # bounds
  pdat$k_lower <-0
  pdat$k_upper <-0.1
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


