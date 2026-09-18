#' Estimate carbon stock change between two surveys
#'
#' Fits the change model and reports the change in stock between `t1` and
#' `t2`, read directly off the reconstructed stock trajectory rather than
#' a separate `delta_t` computation (an earlier version of this model took
#' an explicit elapsed time, which silently conflated "years since the
#' last survey" with "years since the last land-use change" - only the
#' same if the change happened exactly at `t1`). `t1`/`t2` need not be
#' exact survey years - only within `dt_landuse`'s coverage - since `S` is
#' always read off the continuous trajectory, supporting interpolation/
#' extrapolation to any covered year. Absorbs what was `get_posterior_dSu()`
#' in `soccatoa_stats`.
#'
#' @param soc a `socca` object, with a non-`NULL` `dt_landuse`
#' @param t1,t2 the two years to report the change in stock between - must
#'   fall within `soc$dt_landuse`'s coverage, but need not be exact survey
#'   years
#' @param use_years which years' observations to fit against. `NULL`
#'   (default) uses every one of `soc`'s survey years that falls within
#'   `dt_landuse`'s coverage (others are excluded with a `message()`, not
#'   a hard stop) - the richer, default behaviour. Supplied explicitly
#'   (e.g. `c(t1, t2)`), only those years are used, and each must have
#'   real core data (`stop()` if not).
#' @param psi assumed sd of systematic error, a fraction (see
#'   [get_priors_dSu()])
#' @param z1 the profile depth to consider, in m
#' @param sigma assumed sd of the carbon-fraction measurement error.
#'   `NULL` (default) computes it as `mean(f_obs, na.rm = TRUE) * 0.1`
#'   from `use_years`'s own observations.
#' @param prior_type "u-specific" (default) or "weakly-informative" - see
#'   [get_priors_dSu()]
#' @param n_iter,n_chains MCMC sampling settings
#' @param thin,start MCMC sampling settings, passed to
#' `BayesianTools::runMCMC()`/`getSample()`. `NULL` (default) computes both
#' from `n_iter`, the way `soccatoa_stats` previously did by hand before every
#' fit (`thin`: DREAMzs's iteration count per sub-chain divided down to about
#' 30000 total post-thinning samples; `start`: the first fifth of samples per
#' sub-chain, as burn-in). (only supported with `mcmc_backend="BayesianTools"`)
#' @param cache_file optional path: if it already exists, read the fit from
#' there instead of rerunning MCMC (extending it first if `restart = TRUE`);
#' otherwise fit and write the result there. `NULL` (default) neither reads nor
#' writes. (only supported with `mcmc_backend="BayesianTools"`)
#' @param restart if `TRUE` and `cache_file` exists, extend the loaded sampler
#' by `n_iter` more iterations rather than just reading it as-is (only
#' supported with `mcmc_backend="BayesianTools"`)
#' @param mcmc_backend `"BayesianTools"` (the deault) or `"rstan"` for Stan
#' @return a [new_socca_fit()] object
#' @export
estimate_carbon_stock_change <- function(
  soc,
  t1,
  t2,
  use_years = NULL,
  psi = 0,
  z1 = 0.8,
  sigma = NULL,
  prior_type = c("u-specific", "weakly-informative"),
  n_iter = 60000,
  n_chains = 1,
  thin = NULL,
  start = NULL,
  cache_file = NULL,
  restart = FALSE,
  mcmc_backend = "BayesianTools"
) {
  prior_type <- match.arg(prior_type)
  if (is.null(soc$dt_landuse)) {
    stop(
      "`soc` has no `dt_landuse` - estimate_carbon_stock_change() needs a land-use history",
      call. = FALSE
    )
  }

  # t1/t2 (what to report) are independent of use_years (what to fit with)
  # - only need to fall within dt_landuse's coverage, not be exact surveys
  for (t in c(t1, t2)) {
    if (!(t %in% soc$dt_landuse$year)) {
      stop(
        "t1/t2 must fall within `dt_landuse`'s coverage - year ",
        t,
        " does not (coverage: ",
        min(soc$dt_landuse$year),
        "-",
        max(soc$dt_landuse$year),
        ")",
        call. = FALSE
      )
    }
  }

  v_all_survey <- sort(unique(soc$dt_core$year))
  if (is.null(use_years)) {
    v_year <- intersect(v_all_survey, soc$dt_landuse$year)
    excluded <- setdiff(v_all_survey, v_year)
    if (length(excluded) > 0) {
      message(
        "estimate_carbon_stock_change(): excluding survey year(s) outside ",
        "`dt_landuse`'s coverage: ",
        paste(excluded, collapse = ", ")
      )
    }
  } else {
    v_year <- sort(unique(use_years))
    missing_core <- setdiff(v_year, v_all_survey)
    if (length(missing_core) > 0) {
      stop(
        "no core sampled at use_years value(s): ",
        paste(missing_core, collapse = ", "),
        call. = FALSE
      )
    }
    missing_coverage <- setdiff(v_year, soc$dt_landuse$year)
    if (length(missing_coverage) > 0) {
      stop(
        "use_years value(s) fall outside `dt_landuse`'s coverage: ",
        paste(missing_coverage, collapse = ", "),
        call. = FALSE
      )
    }
  }

  n_u <- max(soc$dt_landuse$i_u)
  # canonical u for each chronological index i_u = 1..n_u, in order
  v_u <- soc$dt_landuse$u[match(seq_len(n_u), soc$dt_landuse$i_u)]

  dt <- get_survey_obs(soc, v_year)
  v_survey_id <- sort(unique(dt$survey_id))
  n_year <- length(v_year)
  n_survey <- length(v_survey_id)

  if (is.null(sigma)) {
    sigma <- mean(dt$f_obs, na.rm = TRUE) * 0.1
  }

  v_names_p <- get_v_names_p_dSu(n_u, v_year, v_survey_id)
  v_names_eq_u <- v_names_p[2:(n_u + 1)]

  # find unsupported years
  v_unsupported_stock <- get_unsupported_stock_dSu(soc$dt_landuse, v_year, n_u)
  if (length(v_unsupported_stock) > 0) {
    message(
      "estimate_carbon_stock_change(): no survey directly informs ",
      paste(v_unsupported_stock, collapse = ", "),
      " given this land-use history - by design this is not an error; ",
      "these parameters' posteriors will track their priors."
    )
  }

  # run the model using BayesianTools
  if (mcmc_backend == "BayesianTools") {
    if (is.null(thin)) {
      thin <- round(max(1, n_iter / 30000))
    }
    if (is.null(start)) {
      n_subchain <- 3 # DREAMzs's own internal sub-chain default
      n_samples_subchain <- ceiling(ceiling(n_iter / n_subchain) / thin + 1)
      start <- floor(n_samples_subchain / 5)
    }

    this_prior <- get_priors_dSu(
      v_u = v_u,
      n_year = n_year,
      n_survey = n_survey,
      psi = psi,
      prior_type = prior_type
    )

    out <- run_or_cache_mcmc(
      loglik_fn = make_loglik_dSu(
        dt,
        soc$dt_landuse,
        z1 = z1,
        sigma = sigma,
        v_names_p = v_names_p,
        v_year = v_year,
        v_survey_id = v_survey_id
      ),
      prior = this_prior,
      n_iter = n_iter,
      n_chains = n_chains,
      thin = thin,
      cache_file = cache_file,
      restart = restart
    )

    m <- BayesianTools::getSample(out, start = start, thin = thin)

    # create a draws data.frame object compatible with posterior etc
    colnames(m) <- v_names_p
    draws <- posterior::as_draws_df(m)

    # extract logS_eq_u (matrix with n rows where n is the number of
    # logS_u values)
    m_logS_eq_u <- posterior::subset_draws(draws, variable = v_names_eq_u)
  } else if (mcmc_backend == "rstan") {
    priors <- get_priors_dSu_stan(
      v_u = v_u,
      n_year = n_year,
      n_survey = n_survey,
      psi = psi,
      prior_type = prior_type
    )

    out <- stan_dSu(
      n_chains,
      n_iter,
      thin,
      dt = dt,
      dt_landuse = soc$dt_landuse,
      z1 = z1,
      sigma = sigma,
      v_year = v_year,
      v_survey_id = v_survey_id,
      v_all_survey = v_all_survey,
      priors = priors
    )

    # create a draws data.frame object compatible with posterior etc
    draws <- posterior::as_draws_df(out)

    # extract logS_eq_u (matrix with n rows where n is the number of
    # logS_u values)
    m_logS_eq_u <- posterior::subset_draws(draws, variable = "v_logS_eq_u")
    colnames(m_logS_eq_u)[1:length(v_names_eq_u)] <- v_names_eq_u
  } else {
    stop("Unsupported MCMC backend.")
  }

  m_logS_eq_u <- as.matrix(posterior::as_draws_matrix(m_logS_eq_u))

  dt_traj <- get_S_tu_draws(
    soc$dt_landuse,
    draws$log_S_t1,
    m_logS_eq_u,
    draws$k
  )
  data.table::setkey(dt_traj, year)

  dt_change <- dt_traj[year == t1, list(draw, S_from = S)]
  dt_change <- merge(
    dt_change,
    dt_traj[year == t2, list(draw, S_to = S)],
    by = "draw"
  )
  dt_change[, dS := S_to - S_from]

  settings <- list(
    model = "dSu",
    site_id = soc$dt_site$site_id,
    t1 = t1,
    t2 = t2,
    v_year = v_year,
    v_survey_id = v_survey_id,
    psi = psi,
    z1 = z1,
    sigma = sigma,
    prior_type = prior_type,
    n_iter = n_iter,
    n_chains = n_chains,
    thin = thin,
    start = start,
    v_names_p = v_names_p,
    v_unsupported_stock = v_unsupported_stock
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
    settings$rhat <- out@.MISC$summary$rhat
    rownames(settings$rhat) <- rownames(out@.MISC$summary$msd)
    # drop lp__
    #    settings$rhat <- settings$rhat[-nrow(settings$rhat)]
  }

  new_socca_fit(
    out = out,
    draws = draws,
    dt_change = dt_change,
    settings = settings,
    soc_ref = soc
  )
}
