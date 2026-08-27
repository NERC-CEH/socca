# One-off script: pre-computes the prior statistics used by
# get_priors()/get_priors_dSu(), bundled as package data (dt_prior_stats_dSu).
# Run manually whenever data-raw/dt_soilc.rds changes; not sourced at
# runtime. Output: dt_prior_stats_dSu, a list with
#   - logS_by_u: a data.table of per-land-use log(S) prior mean/sd, plus a
#     "pooled" row (all land uses combined) used as a fallback for any u
#     absent from this reference dataset
#   - beta: a list(mean, sd) for the pooled depth-decay slope prior (beta is
#     not stratified by land use)
#
# Uses the pooled, multi-site raw dt_soilc-shaped snapshot in data-raw/, not
# any single-site socca object - fitting these priors is inherently a
# pooled-across-sites operation, upstream of any one site's socca object.

library(data.table)
library(fitdistrplus)

# must match the canonical u_levels in R/validate_socca.R
v_land_use_names <- c("woods", "crops", "grass", "rough")

z1 <- 0.8 # lower depth limit, m
# minimum qualifying cores for a stable per-land-use fit; below this, the
# depth-count threshold is lowered from 3 to 2 for that land use only
min_cores_for_lu_fit <- 20

dt <- readRDS("data-raw/dt_soilc.rds")
# exclude EB only, so the worked-example site doesn't inform its own prior
# - NOT "& year != 2023" as this used to read: Bradley's `year` is NA for
# every one of its 10,793 rows (a separate, unrelated data-quality issue),
# and `NA != 2023` is NA, which silently drops the row from a data.table
# filter - so that clause was excluding the entire Bradley survey (41% of
# the whole reference dataset) as an unintended side effect, not a
# deliberate exclusion
dt <- dt[site_id != "EB"]
dt[, n := .N, by = core_id]

# fits log(S) (and beta, for the pooled case) from cores with at least
# min_depths depth intervals; returns NULL if no core qualifies
fit_logS <- function(dt_sub, min_depths, z1) {
  dt_fit <- copy(dt_sub[n >= min_depths])
  if (nrow(dt_fit) == 0) {
    return(NULL)
  }
  dt_fit[,
    log_rho_z0 := coef(lm(log(rho_c) ~ z, w = d, data = .SD))[1],
    by = core_id
  ]
  dt_fit[,
    beta := coef(lm(log(rho_c) ~ z, w = d, data = .SD))[2],
    by = core_id
  ]
  dt_fit[, S := exp(log_rho_z0) / beta * (exp(beta * z1) - 1)]
  dt_fit
}

# pooled fit (today's existing behaviour): all land uses combined, n >= 3
dt_pooled <- fit_logS(dt, min_depths = 3, z1 = z1)
fitn_S_pooled <- fitdist(dt_pooled[!is.na(S), log(S)], "norm")
fitn_beta_pooled <- fitdist(dt_pooled[!is.na(beta), beta], "norm")

dt_pooled_row <- data.table(
  u = "pooled",
  mean_logS = unname(fitn_S_pooled$estimate[1]),
  sd_logS = unname(fitn_S_pooled$estimate[2]),
  n_cores_used = length(unique(dt_pooled$core_id)),
  min_depths_used = 3
)

# per-land-use fits, with a depth-count cascade for sparse categories: try
# n >= 3 first; if that leaves fewer than min_cores_for_lu_fit cores with a
# usable (finite, non-NA) S estimate, lower the threshold to n >= 2 for that
# land use only. The qualifying count is based on usable S values, not raw
# row/core counts, because a core can have >= 2 depth *records* that are
# actually duplicates at the same depth (seen in this dataset for rough
# grazing) - lm() can't fit a slope from a single distinct depth, so those
# rows produce NA S despite passing a naive row-count filter
v_row <- lapply(v_land_use_names, function(this_u) {
  dt_u <- dt[u == this_u]
  n_valid_S <- 0
  for (min_depths in c(3, 2)) {
    dt_fit <- fit_logS(dt_u, min_depths = min_depths, z1 = z1)
    n_valid_S <- if (is.null(dt_fit)) {
      0
    } else {
      sum(!is.na(dt_fit$S) & is.finite(dt_fit$S))
    }
    if (n_valid_S >= min_cores_for_lu_fit) {
      break
    }
  }
  if (n_valid_S < 2) {
    # not enough usable S estimates to fit a distribution at any depth-count
    # threshold for this land use - leave it out; get_logS_prior_stats()
    # falls back to the "pooled" row at runtime
    return(NULL)
  }
  fitn_S <- fitdist(dt_fit[!is.na(S) & is.finite(S), log(S)], "norm")
  data.table(
    u = this_u,
    mean_logS = unname(fitn_S$estimate[1]),
    sd_logS = unname(fitn_S$estimate[2]),
    n_cores_used = length(unique(dt_fit[!is.na(S) & is.finite(S), core_id])),
    min_depths_used = min_depths
  )
})

dt_logS_by_u <- rbindlist(c(v_row, list(dt_pooled_row)))
dt_logS_by_u

dt_prior_stats_dSu <- list(
  logS_by_u = dt_logS_by_u,
  beta = list(
    mean = unname(fitn_beta_pooled$estimate[1]),
    sd = unname(fitn_beta_pooled$estimate[2])
  )
)
dt_prior_stats_dSu

usethis::use_data(dt_prior_stats_dSu, overwrite = TRUE)
