# Splits the flat, one-row-per-depth-interval dt_soilc_clean table (see
# data-raw/clean_dt_soilc.R) into the dt_obs/dt_core/dt_site shape a
# single-site `socca` object expects, for one site_id. Test-only
# convenience, not a real ingestion pipeline: even in the cleaned data,
# a site_id can still have real (benign) per-core GPS jitter in its
# lon/lat - "take the first row" exercises the constructor against
# realistic data, it isn't a claim that it resolves that. dt_landuse
# isn't derivable from dt_soilc at all (it has no land-use-change
# history) - callers supply it separately.
#
# `this_group_id`: filter to one `group_id` (`site_id` + `u`) - every
# `loc_id` at a site that shares one land use, however many there are. A
# `site_id` alone is often a coarser grouping than one homogeneous
# land-use location - it can span several `loc_id`s with genuinely
# different `u` values (real subplot heterogeneity, not a data error) -
# and `group_id` is the fix: it identifies the group directly, pooling
# every location that belongs in it rather than requiring the caller to
# already know how many there are. `this_loc_id` narrows further still,
# to one specific location within a group, when that's what's wanted
# instead of the pooled group. `this_site_id` is optional since
# `group_id` already implies it; passing it alone is enough for a site
# that's already single-land-use throughout.
split_dt_soilc_one_site <- function(
  dt,
  this_site_id = NULL,
  this_loc_id = NULL,
  this_group_id = NULL
) {
  if (!is.null(this_site_id)) {
    dt <- dt[site_id == this_site_id]
  }
  if (!is.null(this_group_id)) {
    dt <- dt[group_id == this_group_id]
  }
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
    dt[, list(site_id, site, study, region, lon, lat)],
    by = "site_id"
  )[1]

  list(dt_obs = dt_obs, dt_core = dt_core, dt_site = dt_site)
}
