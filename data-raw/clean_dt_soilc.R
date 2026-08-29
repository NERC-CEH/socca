# One-off script: produces a cleaned copy of data-raw/dt_soilc.rds.
# Run manually whenever dt_soilc.rds is refreshed from upstream; not sourced
# at runtime. Reads data-raw/dt_soilc.rds and writes
# data-raw/dt_soilc_clean.rds - it does not touch the original file or any
# consumer of it (soc_EB.R, fit_priors_dSu.R, dt_soilc_examples.R,
# helper-dt_soilc.R, the vignettes). Migrating those to the new file/schema
# is deliberately a separate, later piece of work.
#
# Every step below fixes a specific, verified defect in the raw file (see
# the data-hygiene plan for the full audit this was derived from):
#
#  1. 110 core_ids (all survey "CS") have one row byte-for-byte duplicated -
#     a copy-paste artifact. S_cz/S_fez were evidently computed *before*
#     this duplication was introduced, so most of their downstream
#     cumulative-sum errors trace back to this alone.
#  2. 8 core_ids (all survey "RAC") are genuine key collisions: two
#     different depth profiles interleaved under one core_id (confirmed by
#     inspection - each collided core_id has exactly two rows at each of
#     its two nominal depths, first-occurrence/second-occurrence forming
#     two internally consistent series; land use differs between the two
#     series in 5 of the 8 cases).
#  3. region ("" for all 1,137 CS rows) and land_use_sub ("" for all 10,793
#     Bradley rows) use "" instead of NA for missingness, unlike every
#     other column.
#  4. land_use_sub has 20 case-inconsistent duplicate groups (e.g.
#     "Arable"/"arable") - collapsed to whichever casing is more common.
#  5. 12 land_use_sub values appear under more than one land_use (e.g.
#     "Ley" mostly under improved grassland but also under crops) - too
#     small-scale and dependent on field knowledge to silently reassign, so
#     these are flagged (land_use_sub_flag) rather than corrected.
#  6. site_id is not globally unique: 286 site_ids collide between Bradley
#     (which reuses small sequential integers as its own zone IDs) and
#     unrelated surveys that independently assigned the same numbers.
#     loc_id has the same problem one level down (67 of 8,551 loc_ids
#     appear under more than one site_id) - confirmed to be small,
#     reused sequential numbers (e.g. loc_id "1"), not genuine ambiguity.
#     Prefixing each ID with its parent's own (already-disambiguated) ID
#     resolves both directly. A new group_id (site_id + u) identifies every
#     distinct (site, land use) combination, spanning as many loc_ids as
#     share that land use within the site - e.g. E. Drayton's three
#     separate "woods" locations (loc_ids E_Drayton_3/4/5) get one shared
#     group_id, so they can be analysed together rather than one at a
#     time. Guaranteed single-land-use by construction (u is part of the
#     key), directly answering the brief: "locations within sites with the
#     same land use." Some of the
#     raw values these new IDs are built from carry characters that are
#     bad practice in an identifier - spaces (study "Easter Bush", site_id
#     "E. Drayton"), and parentheses/slashes from road-name site labels
#     (e.g. "A452 (M42)", "E_of_Hampton/Arden") - silently breaking
#     anything that assumes an "_id" column is safe to use unquoted. Every
#     "_id" column has any non-alphanumeric/underscore/period character
#     replaced with an underscore as a last step (`make.names()` would do
#     the same job, but replaces with "." rather than the more
#     conventional "_", and periods are left alone since they're already
#     valid in an R name); display columns (study, site, land_use,
#     land_use_sub, region) keep their normal human-readable form.
#  7. The raw "survey" column is renamed to "study", matching dt_site$study
#     and removing the need for every consumer to rename it by hand.
#  8. Bradley's rows are zone-composite estimates broadcast across many
#     nominal records (only ~4,422 distinct rho_c values across its 10,793
#     rows), not individual soil cores - flagged via core_type rather than
#     left indistinguishable from real core measurements.
#  9. s_fei is systematically off for Bradley (median ratio to rho_fe*d of
#     1.225 vs 1.0 everywhere else), was never computed at all for Ward
#     (NA on every one of its 1,965 rows despite rho_fe being present), and
#     S_fez/S_cz inherited the duplicate-row contamination from #1 - all
#     three are recomputed fresh from rho_fe/rho_c/d, post-dedup, ordered
#     by depth. Cumulative sums propagate NA (not treat missing layers as
#     zero) wherever rho_fe/rho_c itself is NA, matching plain cumsum()
#     semantics.
# 10. Character columns are materialized via a fwrite/fread round-trip as a
#     defensive guard against ALTREP string serialization issues (not
#     currently present in this file, but a known historical fragility).

library(data.table)

dt <- readRDS("data-raw/dt_soilc.rds")
n_orig <- nrow(dt)

# --- 1. drop exact duplicate rows -------------------------------------
dt <- unique(dt)

# --- 2. resolve RAC core_id collisions ---------------------------------
# within a genuinely collided core_id, each nominal depth (z) appears more
# than once; first occurrence at each depth belongs to one series, second
# occurrence to the other
dt[, .occurrence := seq_len(.N), .(core_id, z)]
collided_cores <- unique(dt[.occurrence > 1, core_id])
dt[
  core_id %in% collided_cores,
  core_id := paste(core_id, letters[.occurrence], sep = "_")
]
dt[, .occurrence := NULL]

# --- 3. standardize missingness -----------------------------------------
dt[region == "", region := NA_character_]
dt[land_use_sub == "", land_use_sub := NA_character_]

# --- 4. normalize land_use_sub casing ------------------------------------
lu_sub_counts <- dt[
  !is.na(land_use_sub),
  .N,
  .(land_use_sub, key = tolower(trimws(land_use_sub)))
]
canonical <- lu_sub_counts[order(-N)][, .SD[1], key]
lookup <- setNames(canonical$land_use_sub, canonical$key)
dt[
  !is.na(land_use_sub),
  land_use_sub := lookup[tolower(trimws(land_use_sub))]
]

# --- 5. flag land_use_sub values inconsistent with the majority land_use
#        for that value, rather than silently reassigning them -----------
majority_lu <- dt[
  !is.na(land_use_sub),
  .N,
  .(land_use_sub, land_use)
][order(-N)][, .SD[1], land_use_sub]
lu_lookup <- setNames(majority_lu$land_use, majority_lu$land_use_sub)
dt[,
  land_use_sub_flag := !is.na(land_use_sub) &
    land_use != lu_lookup[land_use_sub]
]

# --- 7. rename survey -> study, then 6. rebuild IDs on top of it --------
setnames(dt, "survey", "study")
dt[, site_id := paste(study, site_id, sep = "_")]
dt[, loc_id := paste(site_id, loc_id, sep = "_")]
dt[, group_id := paste(site_id, u, sep = "_")]

# non-alphanumeric characters (spaces, parentheses, slashes, ...) in an
# "_id" column are bad practice - strip them from the ID columns only,
# leaving display columns (study, site, land_use, ...) with their normal
# punctuation and spacing
id_cols <- c("site_id", "loc_id", "group_id", "core_id")
dt[,
  (id_cols) := lapply(.SD, function(x) gsub("[^A-Za-z0-9_.]", "_", x)),
  .SDcols = id_cols
]

# --- 8. flag Bradley's zone-composite rows -------------------------------
dt[, core_type := fifelse(study == "Bradley", "zone_composite", "core")]

# --- 9. recompute stock columns fresh, post-dedup/post-collision-fix ----
dt[, s_fei := rho_fe * d]
dt[, s_ci := rho_c * d]
setorder(dt, core_id, z)
dt[, S_fez := cumsum(s_fei), core_id]
dt[, S_cz := cumsum(s_ci), core_id]

# --- 10. materialize character columns (defensive ALTREP guard) ---------
tmp_csv <- tempfile(fileext = ".csv")
fwrite(dt, tmp_csv, na = "NA")
dt <- fread(tmp_csv, na.strings = "NA")
file.remove(tmp_csv)

saveRDS(dt, "data-raw/dt_soilc_clean.rds")

cat(sprintf(
  "dt_soilc_clean.rds: %d rows (was %d), %d cols\n",
  nrow(dt),
  n_orig,
  ncol(dt)
))
