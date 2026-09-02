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
  # v_names_p is fixed for the lifetime of this closure - only v_theta's
  # values change between calls - so which position each named parameter
  # sits at can be resolved once here, rather than by name on every call
  i_log_S <- match("log_S", v_names_p)
  i_beta <- match("beta", v_names_p)
  i_gamma <- match("gamma", v_names_p)

  function(v_theta) {
    log_S <- v_theta[i_log_S]
    beta <- v_theta[i_beta]
    # gamma represents a systematic (not random) measurement bias, assumed
    # fixed but unknown for this survey - a genuine, inferred parameter
    # with prior N(0, psi) (see get_priors()), not resampled inside the
    # likelihood
    gamma <- v_theta[i_gamma]
    S <- exp(log_S)
    log_rho_z0 <- log((S * beta) / (exp(beta * z1) - 1))

    # plain vectors, not data.table `:=` - dt is only ever read here, never
    # mutated (matching make_loglik_dSu()), so this closure never needs to
    # copy() its captured dt on every call, and stays safe to reuse even if
    # BayesianTools is ever run with parallel = TRUE in the future
    v_rho <- exp(log_rho_z0 + beta * dt$z)
    v_f_pred <- v_rho / dt$rho_fe
    v_f_pred <- v_f_pred + gamma * v_f_pred

    v_prob <- stats::dnorm(dt$f_obs, mean = v_f_pred, sd = sigma, log = TRUE)
    loglik <- sum(v_prob)
    # BayesianTools expects -Inf (not NA) to signal an invalid/rejected draw
    if (is.na(loglik)) {
      return(-Inf)
    }
    loglik
  }
}
