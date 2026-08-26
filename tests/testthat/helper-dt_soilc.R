# Splits the flat, one-row-per-depth-interval `dt_soilc` table (as currently
# produced by soccatoa_stats) into the dt_obs/dt_core/dt_site shape a
# `socca` object expects. Test-only convenience, not a real ingestion
# pipeline: real dt_soilc data has some genuine inconsistency in the
# site-level columns for a handful of site_ids (766 of 2117 - mostly GPS
# jitter, but some real site/region mismatches) and 6 of 15889 core_ids -
# "take the first row" exercises the constructor against realistic data,
# it isn't a claim that it resolves those conflicts correctly.
split_dt_soilc <- function(dt) {
  dt <- data.table::copy(dt)

  dt_obs <- dt[,
    list(core_id, i, z, d, rho_fe, rho_c, f_obs, s_fei, S_fez, s_ci, S_cz, z2)
  ]

  dt_core <- unique(
    dt[, list(core_id, site_id, year, land_use, land_use_sub, u, loc_id)],
    by = "core_id"
  )

  dt_site <- unique(
    dt[, list(site_id, site, study = survey, region, lon, lat)],
    by = "site_id"
  )

  list(dt_obs = dt_obs, dt_core = dt_core, dt_site = dt_site)
}
