#' Stan model for dSu
#'
#' @param ... Arguments passed to `rstan::sampling`
#' @return An object of class `stanfit` returned by `rstan::sampling`
#'
stan_dSu <- function(soc, n_chains, n_iter, thin, ...) {
  standata <- simple_data_setup(soc)
  out <- rstan::sampling(stanmodels$dSu, data = standata,
                         cores=4, chains=n_chains, iter=n_iter, thin=thin,
                         ...)
  return(out)
}


# just for testing
simple_data_setup <- function(soc){

  sdat <- list()

  sdat$v_all_survey <- sort(unique(soc$dt_core$year))
  sdat$v_year <- intersect(sdat$v_all_survey, soc$dt_landuse$year)

  sdat$n_years <- nrow(soc$dt_landuse)

  sdat$n_u <- max(soc$dt_landuse$i_u)
  # canonical u for each chronological index i_u = 1..n_u, in order
  sdat$v_u <- soc$dt_landuse$u[match(seq_len(sdat$n_u), soc$dt_landuse$i_u)]

  # squish the data into a nice format
  dt <- socca:::get_survey_obs(soc, sdat$v_year)

  sdat$sigma <- mean(dt$f_obs, na.rm = TRUE) * 0.1

  sdat$z <- dt$z
  sdat$f_obs <- dt$f_obs
  sdat$rho_fe <- dt$rho_fe
  sdat$z1 <- 0.8

  # mappers
  sdat$iv_beta_expander <- match(dt$year, sdat$v_year)
  v_survey_id <- sort(unique(dt$survey_id))
  sdat$iv_gamma_expander <- match(dt$survey_id, v_survey_id)
  sdat$iv_obs_yr_expander <- match(dt$year, soc$dt_landuse$year)

  sdat$N <- length(sdat$iv_obs_yr_expander)
  sdat$n_year <- length(sdat$v_year)
  sdat$n_survey <- length(v_survey_id)

  sdat$n_landuse <- nrow(soc$dt_landuse)
  sdat$v_i_u <- soc$dt_landuse$i_u

  # the first chronological segment is held flat at S_t1 for its entire
  # duration: with no information about how long that land use had already
  # been in place before the record starts, there is no valid elapsed time
  # to apply the exponential-approach-to-equilibrium formula within this
  # segment
  sdat$seg1 <- rle(sdat$v_i_u)$length[1]

  # prior info
  sdat$prior_beta_mean <- dt_prior_stats_dSu$beta$mean
  sdat$prior_beta_sd <- dt_prior_stats_dSu$beta$sd
  sdat$k_mean <- 0.0167

  v_logS_stats <- lapply(
    sdat$v_u,
    get_logS_prior_stats,
    dt_prior_stats = dt_prior_stats_dSu) |>
    do.call(what=rbind)


  sdat$logS_mean <- v_logS_stats$mean_logS
  sdat$logS_sd <- v_logS_stats$sd_logS
  sdat$logS_t1_mean <- sdat$logS_mean[1]
  sdat$logS_t1_sd <- sdat$logS_sd[1]
  sdat$psi <- 0

  # bounds
  sdat$k_lower <-0
  sdat$k_upper <-0.1
  sdat$logS_lower <- 1
  sdat$logS_upper <- 5
  sdat$beta_lower <- -8
  sdat$beta_upper <- -1e-6
  # gamma > -1 is a real physical floor: f_pred * (1 + gamma) must stay
  # positive; 1 is generous relative to typical psi values (0-0.4)
  sdat$gamma_lower <- -1
  sdat$gamma_upper <- 1


  sdat
}


