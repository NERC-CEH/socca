# Canonical land-use categories. Single place to extend this vocabulary -
# referenced here and by data-raw/fit_priors_dSu.R.
u_levels <- c("woods", "crops", "grass", "rough")

# Columns each table must have for it to be usable at all (missing any of
# these is structurally fatal, not a data-completeness issue). `dt_landuse`
# here describes the *sparse* change-point input new_socca() receives,
# before build_dt_landuse() pads it to annual resolution.
.socca_required_cols <- list(
  dt_obs = c("core_id", "z", "d", "rho_c", "f_obs"),
  dt_core = c("core_id", "year", "u"),
  dt_site = c("site_id", "site", "study"),
  dt_landuse = c("year", "u"),
  dt_methods = c("survey_id")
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

# Validates u's values are within the canonical vocabulary (stop() if not -
# factor()'s own silent NA-on-unknown-level behaviour is exactly the kind
# of quiet failure this checks for) and returns it as a proper factor.
to_u_factor <- function(u, table_name) {
  bad <- setdiff(unique(as.character(u)), u_levels)
  if (length(bad) > 0) {
    stop(
      table_name,
      "$u has value(s) outside the canonical land-use levels (",
      paste(u_levels, collapse = ", "),
      "): ",
      paste(bad, collapse = ", "),
      call. = FALSE
    )
  }
  factor(as.character(u), levels = u_levels)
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

#' Build the annual `dt_landuse` table from a sparse change-point input
#'
#' Validates the sparse input (structure, canonical `u` levels) and pads
#' it to a complete annual sequence via [pad_data()], adding `i_u` - the
#' chronological first-appearance order of each `u` value at this site.
#' `i_u` indexes equilibrium-stock parameters (`log_S_eq_u{i_u}`) - it is
#' not the canonical land-use code, which is `u` itself.
#'
#' @param dt_landuse The sparse change-point table (`year`, `u`, one row
#'   per land-use change), or `NULL`.
#' @return The annual `dt_landuse` table (`year`, `u`, `i_u`), or `NULL` if
#'   `dt_landuse` is `NULL`.
#' @keywords internal
build_dt_landuse <- function(dt_landuse) {
  if (is.null(dt_landuse)) {
    return(NULL)
  }
  if (!data.table::is.data.table(dt_landuse)) {
    stop("`dt_landuse` must be a data table or NULL", call. = FALSE)
  }
  check_required_cols(dt_landuse, "dt_landuse")

  dt_landuse <- data.table::copy(dt_landuse)
  dt_landuse[, u := to_u_factor(u, "dt_landuse")]
  dt_landuse <- pad_data(dt_landuse, time_name = "year")

  u_chronological <- unique(dt_landuse[order(year), u])
  dt_landuse[, i_u := match(u, u_chronological)]
  dt_landuse[]
}

#' Validate the tables of a `socca` object
#'
#' Structural checks (wrong type, missing required columns, a broken
#' `core_id` reference, more than one site) raise an error. Completeness
#' gaps that are a normal, expected feature of real soil carbon data (no
#' land-use history recorded, no `dt_methods` at all, a blank
#' `land_use_sub`) raise a warning instead, since they don't corrupt
#' anything downstream.
#'
#' @inheritParams new_socca
#' @param dt_landuse The already-built annual table (see
#'   [build_dt_landuse()]), not the sparse constructor input.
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
  if (!is.null(dt_methods) && !data.table::is.data.table(dt_methods)) {
    stop("`dt_methods` must be a data table or NULL", call. = FALSE)
  }

  # --- structural: required columns ---
  check_required_cols(dt_obs, "dt_obs")
  check_required_cols(dt_core, "dt_core")
  check_required_cols(dt_site, "dt_site")
  if (!is.null(dt_methods)) {
    check_required_cols(dt_methods, "dt_methods")
  }

  # --- structural: single site ---
  if (nrow(dt_site) != 1) {
    stop(
      "`dt_site` must have exactly one row - a `socca` object represents a single site",
      call. = FALSE
    )
  }

  # --- referential integrity (stop) ---
  check_fk(dt_obs, "core_id", "dt_obs", dt_core, "core_id", "dt_core")
  if (!is.null(dt_methods)) {
    check_fk(
      dt_methods,
      "survey_id",
      "dt_methods",
      dt_core,
      "survey_id",
      "dt_core"
    )
  }

  # --- structural: survey_id maps to exactly one year ---
  n_years_by_survey <- dt_core[,
    list(n_year = data.table::uniqueN(year)),
    by = survey_id
  ]
  bad_survey <- n_years_by_survey[n_years_by_survey$n_year > 1, ]$survey_id
  if (length(bad_survey) > 0) {
    stop(
      "survey_id value(s) span more than one year, which shouldn't happen: ",
      paste(bad_survey, collapse = ", "),
      call. = FALSE
    )
  }

  # --- completeness (warn) ---
  if (is.null(dt_landuse)) {
    warning(
      "no `dt_landuse` provided - land-use history is unavailable",
      call. = FALSE
    )
  } else {
    missing_years <- setdiff(dt_core$year, dt_landuse$year)
    if (length(missing_years) > 0) {
      warning(
        length(missing_years),
        " survey year(s) in `dt_core` fall outside `dt_landuse`'s coverage: ",
        paste(sort(missing_years), collapse = ", "),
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
    missing_survey <- setdiff(dt_core$survey_id, dt_methods$survey_id)
    if (length(missing_survey) > 0) {
      warning(
        length(missing_survey),
        " survey(s) in `dt_core` have no `dt_methods` entries: ",
        paste(sort(missing_survey), collapse = ", "),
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
