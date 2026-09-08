#' @keywords internal
#' @importFrom data.table := .BY .EACHI .GRP .I .N .NGRP .SD
#' @import Rcpp
#' @import methods
#' @importFrom rstan sampling
#' @importFrom rstantools rstan_config
#' @importFrom RcppParallel RcppParallelLibs
#' @useDynLib socca, .registration = TRUE
"_PACKAGE"

# Bare column/aesthetic names used in data.table [i, j]/:= and ggplot2 NSE,
# plus dt_prior_stats_dSu (bundled lazy-loaded data, referenced as a bare
# default argument) - collected here in one place after devtools::check(),
# rather than fixed at each call site.
utils::globalVariables(c(
  "u",
  "year",
  "i_u",
  ".data",
  "S",
  "S_from",
  "S_to",
  "core_id",
  "dS",
  "density",
  "draw",
  "dt_prior_stats_dSu",
  "f",
  "f_obs",
  "f_pred",
  "log_S",
  "log_rho_z0",
  "parameter",
  "prob",
  "rho",
  "rho_c",
  "rho_fe",
  "seg",
  "survey_id",
  "value",
  "year_from",
  "year_to",
  "z"
))


