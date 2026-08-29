# One-off script: builds dt_soilc_examples, a small real multi-site slice
# used by vignettes/building-a-socca-object.qmd. data-raw/dt_soilc_clean.rds
# itself isn't bundled (it's .Rbuildignore'd) and isn't reachable at
# vignette-build time, so a real subset needs to ship as package data
# instead. Run manually whenever data-raw/dt_soilc_clean.rds changes
# (regenerate it from dt_soilc.rds via data-raw/clean_dt_soilc.R first);
# not sourced at runtime.
#
# Four sites, chosen to walk through real raw-data wrinkles from simplest
# to most complex (see the vignette for the full narrative):
#   - Chimney Meadows (Ward study, site_id "Ward_22"): one loc_id, one land
#     use - nothing to filter at all.
#   - ELUM_GREEN: two loc_ids that happen to share one land use (crops) -
#     site_id alone is enough, but only checking confirms that.
#   - ELUM_E._Drayton: site_id alone spans 5 loc_ids across 3 land uses -
#     real subplot heterogeneity, not a data error. The vignette filters
#     to loc_id "ELUM_E._Drayton_E_Drayton_3" (woods).
#   - ELUM_Aber: the same pattern, smaller (2 loc_ids, 2 land uses). The
#     vignette filters to loc_id "ELUM_Aber_Aber_24C" (grass).
#
# Rows are kept unfiltered by loc_id/year for all four site_ids - the
# vignette's own splitting/filtering is real content, not pre-done here.

library(data.table)

dt_soilc <- readRDS("data-raw/dt_soilc_clean.rds")

dt_soilc_examples <- dt_soilc[
  site_id %in% c("ELUM_GREEN", "ELUM_E._Drayton", "ELUM_Aber", "Ward_22")
]

dt_soilc_examples[, .N, by = .(study, site_id)]

usethis::use_data(dt_soilc_examples, overwrite = TRUE)
