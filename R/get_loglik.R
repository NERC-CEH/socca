#' Build a closure computing the single-survey model's log-likelihood
#'
#' `BayesianTools::createBayesianSetup()` calls its likelihood function as
#' `function(v_theta)` alone, with no way to pass extra arguments - the
#' observations, `z1`, `sigma`, and the parameter-name-to-position mapping
#' have to be available some other way. This factory captures them in a
#' closure instead: the returned function has exactly the one-argument
#' shape `BayesianTools` requires, but can still see the values it was
#' built with. (The previous approach read these as bare free variables
#' resolved from `.GlobalEnv` - that only worked by the accident of the
#' likelihood function being `source()`d at a script's top level, and
#' cannot work once it lives in a package namespace.)
#'
#' @param dt observations, with columns `z`, `f_obs`, `rho_fe`
#' @param z1 the profile depth to consider, in m
#' @param sigma assumed sd of the carbon-fraction measurement error
#' @param v_names_p `v_theta`'s parameter names, in order (`c("log_S",
#'   "beta", "gamma")`)
#' @return a function of `v_theta` alone, suitable for
#'   `BayesianTools::createBayesianSetup()`
#' @keywords internal
make_loglik <- function(dt, z1, sigma, v_names_p) {
  function(v_theta) {
    dt <- data.table::copy(dt)

    log_S <- v_theta[match("log_S", v_names_p)]
    beta <- v_theta[match("beta", v_names_p)]
    # gamma represents a systematic (not random) measurement bias, assumed
    # fixed but unknown for this survey - a genuine, inferred parameter
    # with prior N(0, psi) (see get_priors()), not resampled inside the
    # likelihood
    gamma <- v_theta[match("gamma", v_names_p)]
    S <- exp(log_S)
    log_rho_z0 <- log((S * beta) / (exp(beta * z1) - 1))

    dt[, rho := exp(log_rho_z0 + beta * z)]
    dt[, f_pred := rho / rho_fe]
    dt[, f_pred := f_pred + gamma * f_pred]

    dt[, prob := stats::dnorm(f_obs, mean = f_pred, sd = sigma, log = TRUE)]
    loglik <- dt[, sum(prob)]
    # BayesianTools expects -Inf (not NA) to signal an invalid/rejected draw
    if (is.na(loglik)) {
      return(-Inf)
    }
    loglik
  }
}
