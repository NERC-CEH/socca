# Columns each table must have for it to be usable at all (missing any of
# these is structurally fatal, not a data-completeness issue). Columns
# omitted here (e.g. dt_core$land_use_sub, dt_obs's derived stock columns)
# are recognised but only checked at the warning level, if at all.
.socca_required_cols <- list(
  dt_obs = c("core_id", "z", "d", "rho_c", "f_obs"),
  dt_core = c("core_id", "site_id", "year", "u"),
  dt_site = c("site_id", "site", "study"),
  dt_landuse = c("site_id", "year", "name_u"),
  dt_methods = c("site_id", "year")
)

check_required_cols <- function(dt, table_name) {
  missing_cols <- setdiff(.socca_required_cols[[table_name]], names(dt))
  if (length(missing_cols) > 0) {
    stop(
      table_name,
      " is missing required column(s): ",
      paste(missing_cols, collapse = ", "),
      call. = FALSE
    )
  }
}

check_fk <- function(
  child,
  child_key,
  child_name,
  parent,
  parent_key,
  parent_name
) {
  orphans <- unique(child[[child_key]][
    !child[[child_key]] %in% parent[[parent_key]]
  ])
  if (length(orphans) > 0) {
    stop(
      child_name,
      "$",
      child_key,
      " has value(s) not present in ",
      parent_name,
      "$",
      parent_key,
      ": ",
      paste(utils::head(orphans, 5), collapse = ", "),
      if (length(orphans) > 5) ", ..." else "",
      call. = FALSE
    )
  }
}

#' Validate the five tables of a `socca` object
#'
#' Structural checks (wrong type, missing required columns, broken
#' cross-table references) raise an error. Completeness gaps that are a
#' normal, expected feature of real soil carbon data (no `dt_landuse` yet
#' recorded for a site, no `dt_methods` at all, a blank `land_use_sub`)
#' raise a warning instead, since they don't corrupt anything downstream.
#'
#' @inheritParams new_socca
#' @return `TRUE`, invisibly, if no error was raised.
#' @keywords internal
validate_socca <- function(dt_obs, dt_core, dt_site, dt_landuse, dt_methods) {
  # --- structural: type ---
  if (!data.table::is.data.table(dt_obs)) {
    stop("`dt_obs` must be a data table", call. = FALSE)
  }
  if (!data.table::is.data.table(dt_core)) {
    stop("`dt_core` must be a data table", call. = FALSE)
  }
  if (!data.table::is.data.table(dt_site)) {
    stop("`dt_site` must be a data table", call. = FALSE)
  }
  if (!is.null(dt_landuse) && !data.table::is.data.table(dt_landuse)) {
    stop("`dt_landuse` must be a data table or NULL", call. = FALSE)
  }
  if (!is.null(dt_methods) && !data.table::is.data.table(dt_methods)) {
    stop("`dt_methods` must be a data table or NULL", call. = FALSE)
  }

  # --- structural: required columns ---
  check_required_cols(dt_obs, "dt_obs")
  check_required_cols(dt_core, "dt_core")
  check_required_cols(dt_site, "dt_site")
  if (!is.null(dt_landuse)) {
    check_required_cols(dt_landuse, "dt_landuse")
  }
  if (!is.null(dt_methods)) {
    check_required_cols(dt_methods, "dt_methods")
  }

  # --- referential integrity (stop) ---
  check_fk(dt_obs, "core_id", "dt_obs", dt_core, "core_id", "dt_core")
  check_fk(dt_core, "site_id", "dt_core", dt_site, "site_id", "dt_site")
  if (!is.null(dt_landuse)) {
    check_fk(dt_landuse, "site_id", "dt_landuse", dt_site, "site_id", "dt_site")
  }
  if (!is.null(dt_methods)) {
    check_fk(dt_methods, "site_id", "dt_methods", dt_site, "site_id", "dt_site")
  }

  # --- completeness (warn) ---
  if (is.null(dt_landuse) || nrow(dt_landuse) == 0) {
    warning(
      "no `dt_landuse` provided - land-use timelines are unavailable",
      call. = FALSE
    )
  } else {
    missing_sites <- setdiff(dt_site$site_id, dt_landuse$site_id)
    if (length(missing_sites) > 0) {
      warning(
        length(missing_sites),
        " site(s) have no `dt_landuse` entries: ",
        paste(utils::head(missing_sites, 5), collapse = ", "),
        if (length(missing_sites) > 5) ", ..." else "",
        call. = FALSE
      )
    }
  }

  if (is.null(dt_methods) || nrow(dt_methods) == 0) {
    warning(
      "no `dt_methods` provided - field/lab methodology is unavailable",
      call. = FALSE
    )
  } else {
    missing_sites <- setdiff(dt_core$site_id, dt_methods$site_id)
    if (length(missing_sites) > 0) {
      warning(
        length(missing_sites),
        " site(s) sampled in `dt_core` have no `dt_methods` entries: ",
        paste(utils::head(missing_sites, 5), collapse = ", "),
        if (length(missing_sites) > 5) ", ..." else "",
        call. = FALSE
      )
    }
  }

  if ("land_use_sub" %in% names(dt_core)) {
    n_blank <- sum(is.na(dt_core$land_use_sub) | dt_core$land_use_sub == "")
    if (n_blank > 0) {
      warning(n_blank, " core(s) have a missing `land_use_sub`", call. = FALSE)
    }
  }

  invisible(TRUE)
}
