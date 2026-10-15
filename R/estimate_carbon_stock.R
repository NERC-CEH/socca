#' Estimate carbon stock at a single survey
#'
#' Fits the single-survey model: the posterior distribution of carbon
#' stock `S` at one year `t`, given that year's core observations at
#' `soc`'s site. Absorbs what was `get_posterior()` in `soccatoa_stats`,
#' adapted to take a `socca` object explicitly instead of relying on
#' `.GlobalEnv` - see [make_loglik()] for why that could not simply become
#' more parameters.
#'
#' @param soc a `socca` object
#' @param t survey year to estimate stock for - must be one of
#'   `soc$dt_core$year`
#' @param psi assumed sd of systematic error, a fraction (see
#'   [get_priors()])
#' @param z1 the profile depth to consider, in m
#' @param sigma assumed sd of the carbon-fraction measurement error.
#'   `NULL` (default) computes it as `mean(f_obs, na.rm = TRUE) * 0.1`
#'   from `t`'s own observations - deliberately computed *after*
#'   subsetting to this survey, not from a larger pooled dataset.
#' @param prior_type "u-specific" (default) or "weakly-informative" - see
#'   [get_priors()]
#' @param n_iter,n_chains,thin,start MCMC sampling settings, passed to
#'   `BayesianTools::runMCMC()`/`getSample()`
#' @param cache_file optional path: if it already exists, read the fit
#'   from there instead of rerunning MCMC (extending it first if
#'   `restart = TRUE`); otherwise fit and write the result there. `NULL`
#'   (default) neither reads nor writes.
#' @param restart if `TRUE` and `cache_file` exists, extend the loaded
#'   sampler by `n_iter` more iterations rather than just reading it as-is
#' @return a [new_socca_fit()] object
#' @importFrom posterior summarise_draws
#' @export
estimate_carbon_stock <- function(
  soc,
  t,
  psi = 0,
  z1 = 0.8,
  sigma = NULL,
  prior_type = c("u-specific", "weakly-informative"),
  n_iter = 36000,
  n_chains = 1,
  thin = 1,
  start = 100,
  cache_file = NULL,
  restart = FALSE,
  mcmc_backend = "BayesianTools"
) {
  prior_type <- match.arg(prior_type)
  if (!(t %in% soc$dt_core$year)) {
    stop(
      "no core sampled at year ",
      t,
      " (survey years: ",
      paste(sort(unique(soc$dt_core$year)), collapse = ", "),
      ")",
      call. = FALSE
    )
  }

  dt <- get_survey_obs(soc, t)

  v_u <- unique(soc$dt_core[soc$dt_core$year == t, ]$u)
  if (length(v_u) > 1) {
    stop(
      "year ",
      t,
      " has more than one land use across cores (",
      paste(v_u, collapse = ", "),
      ") - estimate_carbon_stock() expects one",
      call. = FALSE
    )
  }

  if (is.null(sigma)) {
    sigma <- mean(dt$f_obs, na.rm = TRUE) * 0.1
  }

  v_names_p <- c("log_S", "beta", "gamma")

  if (mcmc_backend == "BayesianTools") {
    this_prior <- get_priors(u = v_u, psi = psi, prior_type = prior_type)

    out <- run_or_cache_mcmc(
      loglik_fn = make_loglik(
        dt,
        z1 = z1,
        sigma = sigma,
        v_names_p = v_names_p
      ),
      prior = this_prior,
      n_iter = n_iter,
      n_chains = n_chains,
      thin = thin,
      cache_file = cache_file,
      restart = restart
    )

    m <- BayesianTools::getSample(out, start = start, thin = thin)

    colnames(m) <- v_names_p
    draws <- posterior::as_draws_df(m)
  } else if (mcmc_backend == "rstan") {
    priors <- get_priors_stan(
      u = v_u,
      psi = psi,
      prior_type = prior_type
    )

    out <- stan_stock(
      n_chains,
      n_iter,
      thin,
      dt = dt,
      z1 = z1,
      sigma = sigma,
      priors = priors
    )

    # create a draws data.frame object compatible with posterior etc
    draws <- posterior::as_draws_df(out)
    draws[["beta"]] <- draws[["s_beta"]]
    draws[["s_beta"]] <- NULL
    draws[["gamma"]] <- draws[["s_gamma"]]
    draws[["s_gamma"]] <- NULL
  } else {
    stop("Unsupported MCMC backend.")
  }

  settings <- list(
    model = "single",
    site_id = soc$dt_site$site_id,
    t = t,
    psi = psi,
    z1 = z1,
    sigma = sigma,
    prior_type = prior_type,
    n_iter = n_iter,
    n_chains = n_chains,
    thin = thin,
    start = start,
    v_names_p = v_names_p
  )

  if (mcmc_backend == "BayesianTools") {
    settings$prior <- this_prior
    settings$rhat <- BayesianTools::gelmanDiagnostics(
      out,
      plot = FALSE,
      start = start
    )
  } else if (mcmc_backend == "rstan") {
    # TODO: encode prior information
    # put rhats
    settings$rhat <- as.data.frame(posterior::summarise_draws(draws, "rhat"))
    # drop lp__
    settings$rhat <- settings$rhat[settings$rhat$variable != "lp__", ]
  }

  new_socca_fit(
    out = out,
    draws = draws,
    settings = settings,
    soc_ref = soc
  )
}

#' Estimate carbon stock at the first survey
#'
#' A thin wrapper over [estimate_carbon_stock()], using the earliest year
#' in `soc$dt_core$year` as `t`.
#'
#' @inheritParams estimate_carbon_stock
#' @param ... passed on to [estimate_carbon_stock()]
#' @return a [new_socca_fit()] object
#' @export
estimate_baseline_carbon_stock <- function(soc, ...) {
  t <- min(soc$dt_core$year)
  estimate_carbon_stock(soc, t, ...)
}
