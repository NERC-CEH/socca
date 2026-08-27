# Splits the flat, one-row-per-depth-interval `dt_soilc` table (as
# currently produced by soccatoa_stats) into the dt_obs/dt_core/dt_site
# shape a single-site `socca` object expects, for one site_id. Test-only
# convenience, not a real ingestion pipeline: real dt_soilc data has some
# genuine inconsistency in the site-level columns for a handful of
# site_ids (mostly GPS jitter, but a few real site/region mismatches) and
# a handful of core_ids - "take the first row" exercises the constructor
# against realistic data, it isn't a claim that it resolves those
# conflicts correctly. dt_landuse isn't derivable from dt_soilc at all
# (it has no land-use-change history) - callers supply it separately.
#
# `this_loc_id`: optional further filter to one `loc_id` within the site.
# A `site_id` here is often a coarser grouping than one homogeneous
# land-use location - `site_id` alone can span several `loc_id`s with
# genuinely different `u` values (real subplot heterogeneity, not a data
# error), so picking a single clean land use for a fitting test sometimes
# needs this narrower filter; `site_id` alone is enough for most sites.
split_dt_soilc_one_site <- function(dt, this_site_id, this_loc_id = NULL) {
  dt <- dt[site_id == this_site_id]
  if (!is.null(this_loc_id)) {
    dt <- dt[loc_id == this_loc_id]
  }

  dt_obs <- dt[,
    list(core_id, i, z, d, rho_fe, rho_c, f_obs, s_fei, S_fez, s_ci, S_cz, z2)
  ]

  dt_core <- unique(
    dt[, list(core_id, year, land_use, land_use_sub, u, loc_id)],
    by = "core_id"
  )

  dt_site <- unique(
    dt[, list(site_id, site, study = survey, region, lon, lat)],
    by = "site_id"
  )[1]

  list(dt_obs = dt_obs, dt_core = dt_core, dt_site = dt_site)
}
