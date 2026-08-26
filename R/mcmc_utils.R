#' Run MCMC, or read/extend a cached run
#'
#' Shared by [estimate_carbon_stock()] and [estimate_carbon_stock_change()]:
#' collapses the old `save_file`/`reread`/`label` triplet into one
#' `cache_file` path. If `cache_file` exists, read it (extending it via
#' `BayesianTools::runMCMC()` first if `restart = TRUE`); otherwise fit
#' fresh via `BayesianTools::runMCMC()`. Writes back to `cache_file`
#' whenever new sampling happened (a fresh fit, or an extension).
#'
#' @param loglik_fn a function of `v_theta` alone (see [make_loglik()]/
#'   [make_loglik_dSu()])
#' @param prior a `BayesianTools` prior object
#' @param n_iter,n_chains,thin passed to `BayesianTools::runMCMC()`'s
#'   `settings`
#' @param cache_file optional path to read from/write to. `NULL` neither
#'   reads nor writes.
#' @param restart if `TRUE` and `cache_file` exists, extend the loaded
#'   sampler by `n_iter` more iterations
#' @return the `BayesianTools` sampler output
#' @keywords internal
run_or_cache_mcmc <- function(
  loglik_fn,
  prior,
  n_iter,
  n_chains,
  thin,
  cache_file,
  restart
) {
  settings <- list(
    iterations = n_iter,
    thin = thin,
    nrChains = n_chains,
    message = FALSE
  )

  have_cache <- !is.null(cache_file) && file.exists(cache_file)
  did_new_sampling <- !have_cache || restart

  if (have_cache) {
    out <- readRDS(cache_file)
    if (restart) {
      out <- BayesianTools::runMCMC(bayesianSetup = out, settings = settings)
    }
  } else {
    setUp <- BayesianTools::createBayesianSetup(
      loglik_fn,
      prior = prior,
      parallel = FALSE
    )
    out <- BayesianTools::runMCMC(
      bayesianSetup = setUp,
      sampler = "DREAMzs",
      settings = settings
    )
  }

  if (!is.null(cache_file) && did_new_sampling) {
    saveRDS(out, file = cache_file)
  }
  out
}
