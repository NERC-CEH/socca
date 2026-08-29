# One-off script: pre-computes the prior statistics used by
# get_priors()/get_priors_dSu(), bundled as package data (dt_prior_stats_dSu).
# Run manually whenever data-raw/dt_soilc_clean.rds changes (regenerate it
# from dt_soilc.rds via data-raw/clean_dt_soilc.R first); not sourced at
# runtime.
#
# Fits a single hierarchical mixed model across all pooled raw depth-
# interval observations at once - log(rho_c) ~ z * u + (z | site_id/loc_id)
# - rather than fitting per-core OLS regressions and pooling the resulting
# point estimates (the previous approach). This mirrors the method (though
# not the code, nor the stock-integration convention) of the paper this
# whole depth-profile model comes from - Levy et al. 2024e's own analysis
# repo, "dsdz", fits exactly this model (see its R/dsdz.R, fit_model()).
# Land use enters as a fixed-effect interaction (so intercept and depth-
# decay slope are estimated per land use, jointly, in one model); site and
# location-within-site enter as nested random effects, so site-to-site and
# location-to-location variability in both intercept and slope becomes an
# explicit variance component, rather than being silently folded into (or
# lost from) the per-land-use spread the old per-core-then-pool approach
# produced.
#
# Output: dt_prior_stats_dSu, a list with
#   - logS_by_u: a data.table of per-land-use log(S) prior mean/sd, plus a
#     "pooled" row (all land uses combined) used as a fallback for any u
#     absent from this reference dataset
#   - beta: a list(mean, sd) for the pooled depth-decay slope prior (beta is
#     not stratified by land use)
#
# S itself is computed via socca's own existing stock formula (S =
# exp(log_rho_z0)/beta * (exp(beta*z1)-1), see e.g. R/plot_rho_by_z.R) at
# socca's own z1 = 0.8 m - *not* via dsdz's own z_m ~= 0.37 m / 1 m stock-
# to-1m convention. This is deliberate, not an oversight: the model's
# fitted intercept/slope describe a depth-decay *curve*, independent of
# any particular reference depth - dsdz's z_m is just a computational
# shortcut for *their own* reporting convention (a depth at which a single
# point-prediction happens to numerically match the mean density over
# 0-1m), not a property of the model itself, so there's no inconsistency
# in applying socca's own, different, exact reference depth to the same
# fitted curve.
#
# mean_logS/sd_logS represent a NEW site's predictive spread for this land
# use, not the precision of the fitted population-average curve: they
# combine the (tiny) fixed-effect sampling uncertainty with the site_id
# and site_id:loc_id random-effect variance components (how much true
# log(S) actually varies across different real sites/locations of this
# land use) - deliberately excluding the model's residual/observation-
# level variance, which represents measurement noise already accounted
# for separately by socca's own likelihood-level sigma parameter, not
# something that should also inflate this prior.
#
# The random-effects variance structure (site_id/site_id:loc_id) is shared
# across land uses in this model - only the per-land-use *mean* differs,
# not the spread, so sd_logS comes out nearly identical across land uses.
# This matches dsdz's own modelling choice, and is a deliberate decision
# (not an oversight) to stay consistent with dsdz for now, since there's
# no obvious right answer between this and fully independent per-land-use
# variances - revisit if land-use-specific variance ever turns out to
# matter. The resulting per-land-use S values line up well with dsdz's own
# published Figure 3, which is a reassuring check on this whole approach.
#
# beta stays pooled (not land-use-specific), matching get_priors()'s/
# get_priors_dSu()'s existing signature - the model *could* support a
# land-use-specific beta prior (z:u is already a fixed effect), a natural
# follow-up if ever wanted, deliberately out of scope for now.

library(data.table)
library(lme4)
library(MASS)

# must match the canonical u_levels in R/validate_socca.R
v_land_use_names <- c("woods", "crops", "grass", "rough")

z1 <- 0.8 # lower depth limit, m
n_sim <- 20000 # draws for propagating fixed + random-effect uncertainty into S
set.seed(586)

dt <- readRDS("data-raw/dt_soilc_clean.rds")
# exclude EB only, so the worked-example site doesn't inform its own prior
# - NOT "& year != 2023" as this used to read: Bradley's `year` is NA for
# every one of its 10,793 rows (a separate, unrelated data-quality issue),
# and `NA != 2023` is NA, which silently drops the row from a data.table
# filter - so that clause was excluding the entire Bradley survey (41% of
# the whole reference dataset) as an unintended side effect, not a
# deliberate exclusion
dt <- dt[site_id != "Easter Bush_EB"]
dt <- dt[!is.na(rho_c) & !is.na(z) & rho_c > 0]

ctrl <- lmerControl(optimizer = "bobyqa")
m_main <- lmer(
  log(rho_c) ~ z * u + (z | site_id / loc_id),
  data = dt,
  weights = d,
  control = ctrl
)
m_pooled <- lmer(
  log(rho_c) ~ z + (z | site_id / loc_id),
  data = dt,
  weights = d,
  control = ctrl
)

ref_level <- levels(factor(dt$u))[1]

# S = exp(log_rho_z0)/beta * (exp(beta*z1)-1) - socca's own stock formula,
# applied here at socca's own z1 (see header comment)
logS_from_draws <- function(intercept_draws, slope_draws) {
  S <- exp(intercept_draws) / slope_draws * (exp(slope_draws * z1) - 1)
  log(S)
}

# simulates a NEW site's own (intercept, slope) for this model: population-
# level fixed effect + a site-level random deviation + a location-within-
# site-level random deviation. Deliberately excludes residual/observation-
# level variance (see header comment)
simulate_new_site_coefs <- function(m, fx_idx_intercept, fx_idx_slope) {
  fx <- fixef(m)
  vc <- as.matrix(vcov(m))
  fx_draws <- MASS::mvrnorm(n_sim, mu = fx, Sigma = vc)
  intercept_fx <- rowSums(fx_draws[, fx_idx_intercept, drop = FALSE])
  slope_fx <- rowSums(fx_draws[, fx_idx_slope, drop = FALSE])

  vcorr <- VarCorr(m)
  site_re <- MASS::mvrnorm(n_sim, mu = c(0, 0), Sigma = vcorr$site_id)
  loc_re <- MASS::mvrnorm(
    n_sim,
    mu = c(0, 0),
    Sigma = vcorr[["loc_id:site_id"]]
  )

  list(
    intercept = intercept_fx + site_re[, 1] + loc_re[, 1],
    slope = slope_fx + site_re[, 2] + loc_re[, 2]
  )
}

fit_logS_row <- function(this_u, m, fx_idx_intercept, fx_idx_slope) {
  coefs <- simulate_new_site_coefs(m, fx_idx_intercept, fx_idx_slope)
  log_S_draws <- logS_from_draws(coefs$intercept, coefs$slope)
  dt_u <- if (this_u == "pooled") dt else dt[u == this_u]
  data.table(
    u = this_u,
    mean_logS = mean(log_S_draws),
    sd_logS = sd(log_S_draws),
    n_rows_used = nrow(dt_u),
    n_groups_used = data.table::uniqueN(dt_u[, paste(site_id, loc_id)])
  )
}

v_row <- lapply(v_land_use_names, function(this_u) {
  if (this_u == ref_level) {
    intercept_idx <- "(Intercept)"
    slope_idx <- "z"
  } else {
    intercept_idx <- c("(Intercept)", paste0("u", this_u))
    slope_idx <- c("z", paste0("z:u", this_u))
  }
  fit_logS_row(this_u, m_main, intercept_idx, slope_idx)
})

row_pooled <- fit_logS_row("pooled", m_pooled, "(Intercept)", "z")

dt_logS_by_u <- rbindlist(c(v_row, list(row_pooled)))
dt_logS_by_u

beta_mean <- fixef(m_pooled)[["z"]]
vcorr_pooled <- VarCorr(m_pooled)
beta_sd <- sqrt(
  vcov(m_pooled)["z", "z"] +
    vcorr_pooled$site_id["z", "z"] +
    vcorr_pooled[["loc_id:site_id"]]["z", "z"]
)

dt_prior_stats_dSu <- list(
  logS_by_u = dt_logS_by_u,
  beta = list(mean = beta_mean, sd = beta_sd)
)
dt_prior_stats_dSu

usethis::use_data(dt_prior_stats_dSu, overwrite = TRUE)
