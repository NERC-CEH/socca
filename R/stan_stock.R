#' Stan model for stock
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
stan_stock <- function(
  n_chains,
  n_iter,
  thin,
  dt,
  z1,
  sigma,
  priors,
  ...
) {
  # set-up the data to pass to stan
  standata <- stock_stan_data(
    dt = dt,
    z1 = z1,
    sigma = sigma
  )

  # now sample from the model
  out <- rstan::sampling(
    stanmodels$stock,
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
stock_stan_data <- function(
  dt,
  z1,
  sigma
) {
  sdat <- list()
  sdat$sigma <- sigma
  sdat$z1 <- z1

  sdat$z <- dt$z
  sdat$f_obs <- dt$f_obs
  sdat$rho_fe <- dt$rho_fe

  sdat$N <- length(dt$z)

  sdat
}

#' Stan prior for the single-survey model
#'
#' Builds the Stan prior for the single-survey model's parameter vector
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
#'   every `gamma_s{j}`. When `psi` is exactly 0 ("no systematic bias"), a
#'   psi is removed from the model by Stan to avoid errors
#' @param dt_prior_stats pre-computed prior statistics - defaults to the
#'   bundled [dt_prior_stats_dSu].
#' @param prior_type "u-specific" (default) looks up `u`'s own stock
#'   statistics; "weakly-informative" uses the pooled row instead, as if no
#'   land-use stratification had been done
#' @param cache_file (unused, kept for compatibility with [get_priors_dSu()]
#' @return a list of prior parameters
#' @export
get_priors_stan <- function(
  u,
  psi,
  dt_prior_stats = dt_prior_stats_dSu,
  prior_type = c("u-specific", "weakly-informative"),
  cache_file = NULL
) {
  # container
  pdat <- list()

  prior_type <- match.arg(prior_type)
  logS_stats <- get_logS_prior_stats(u, dt_prior_stats, prior_type)

  pdat$logS_mean <- logS_stats$mean_logS
  pdat$logS_sd <- logS_stats$sd_logS

  # beta
  pdat$prior_beta_mean <- dt_prior_stats$beta$mean
  pdat$prior_beta_sd <- dt_prior_stats$beta$sd

  # gamma's prior is N(0, psi) for every survey
  # unlike with BayesianTools, we can set psi=0 and the model will work
  pdat$psi <- psi

  # set truncation bounds on normal prior distributions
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
