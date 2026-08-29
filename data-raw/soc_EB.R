# One-off script: builds the bundled soc_EB example - a real, single-site
# socca object for Easter Bush, used by tests/examples/(later) vignettes
# instead of re-deriving it from data-raw/dt_soilc_clean.rds every time.
# Run manually whenever data-raw/dt_soilc_clean.rds changes (regenerate it
# from dt_soilc.rds via data-raw/clean_dt_soilc.R first); not sourced at
# runtime.

library(data.table)
devtools::load_all(".")

dt_soilc <- readRDS("data-raw/dt_soilc_clean.rds")
dt_eb <- dt_soilc[site_id == "Easter Bush_EB"]

dt_obs <- dt_eb[,
  list(core_id, i, z, d, rho_fe, rho_c, f_obs, s_fei, S_fez, s_ci, S_cz, z2)
]
dt_core <- unique(
  dt_eb[, list(core_id, year, land_use, land_use_sub, u, loc_id)],
  by = "core_id"
)
dt_site <- unique(
  dt_eb[, list(site_id, site, study, region, lon, lat)],
  by = "site_id"
)[1]

# EB's land-use history, matching estimating_change.qmd's hand-typed
# dt_ts exactly: grass until 2010, crops after. The trailing 2009/2020
# rows aren't separate land-use changes - pad_data() only pads out to the
# *last given year*, so a row confirming "still crops as of 2020" (not
# just the 2010 transition itself) is what actually extends coverage that
# far; dropping it would silently cap dt_landuse at 2010.
dt_landuse <- data.table(
  year = c(2000, 2009, 2010, 2020),
  u = c("grass", "grass", "crops", "crops")
)

soc_EB <- socca(dt_obs, dt_core, dt_site, dt_landuse = dt_landuse)
print(soc_EB)

usethis::use_data(soc_EB, overwrite = TRUE)
