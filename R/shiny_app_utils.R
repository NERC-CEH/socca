#' Unit choices offered for one `dt_obs` field
#'
#' Adapted from `soccatoa_app`'s `get_unit_choices()` - the socca Shiny
#' app's raw-data wizard offers these as a per-column dropdown when
#' mapping a user's file to `dt_obs`. The first choice listed for each
#' field is always socca's own canonical unit.
#'
#' @param this_field one of `dt_obs`'s field names (`z`, `d`, `rho_fe`,
#'   `rho_c`, `f_obs`)
#' @return a character vector of unit choices, or `character(0)` if
#'   `this_field` isn't one the app offers unit conversion for
#' @keywords internal
get_unit_choices <- function(this_field) {
  l_units_choices <- list(
    length = c("m", "cm", "mm"),
    density = c("kg/m^3", "g/cm^3"),
    carbon_fract = c("fraction", "percent", "g/kg")
  )
  l_field_to_category <- list(
    z = "length",
    d = "length",
    rho_fe = "density",
    rho_c = "density",
    f_obs = "carbon_fract"
  )
  this_category <- l_field_to_category[[this_field]]
  if (is.null(this_category) || !(this_category %in% names(l_units_choices))) {
    return(character(0))
  }
  l_units_choices[[this_category]]
}

#' Convert one column's values to socca's canonical unit
#'
#' Adapted from `soccatoa_app`'s `get_standard_unit()`, restructured to
#' operate on one column's values and one unit at a time (matching the
#' Shiny wizard's per-row layout) rather than a whole named list of
#' columns at once.
#'
#' @param v_values a numeric vector, in `this_unit`
#' @param this_unit one of the choices [get_unit_choices()] offers for
#'   the field `v_values` came from
#' @return `v_values` converted to socca's canonical unit for that field
#'   (m for length, kg/m^3 for density, a plain fraction for carbon
#'   fraction)
#' @keywords internal
convert_to_canonical <- function(v_values, this_unit) {
  switch(
    this_unit,
    "m" = v_values,
    "cm" = as.numeric(units::set_units(units::as_units(v_values, "cm"), "m")),
    "mm" = as.numeric(units::set_units(units::as_units(v_values, "mm"), "m")),
    "kg/m^3" = v_values,
    "g/cm^3" = as.numeric(units::set_units(
      units::as_units(v_values, "g/cm^3"),
      "kg/m^3"
    )),
    "fraction" = v_values,
    "percent" = v_values / 100,
    "g/kg" = v_values / 1000,
    stop("Unrecognized unit: ", this_unit, call. = FALSE)
  )
}

#' Derive the one `dt_obs` carbon-density field the user didn't map
#'
#' `rho_c` (carbon density), `rho_fe` (fine-earth bulk density) and
#' `f_obs` (carbon fraction) are related by `rho_c = f_obs * rho_fe` - a
#' raw file commonly reports only two of the three. Must be called
#' *after* [convert_to_canonical()], since the relationship only holds in
#' canonical units. Does nothing if all three (or fewer than two) are
#' present - the wizard itself requires at least two mapped before
#' reaching this point.
#'
#' @param dt_obs a data.table with canonical-unit columns for whichever
#'   of `rho_fe`/`rho_c`/`f_obs` were mapped
#' @param has_rho_fe,has_rho_c,has_f_obs whether each field was mapped
#' @return a list with `dt_obs` (the table, with the missing column
#'   added if exactly two were present) and `derived` (the name of the
#'   column that was derived, or `NULL` if all three/fewer than two were
#'   already present)
#' @keywords internal
derive_missing_obs_col <- function(dt_obs, has_rho_fe, has_rho_c, has_f_obs) {
  n_mapped <- sum(has_rho_fe, has_rho_c, has_f_obs)
  this_derived <- NULL

  if (n_mapped == 2) {
    if (!has_rho_fe) {
      dt_obs[, rho_fe := rho_c / f_obs]
      this_derived <- "rho_fe"
    } else if (!has_rho_c) {
      dt_obs[, rho_c := f_obs * rho_fe]
      this_derived <- "rho_c"
    } else if (!has_f_obs) {
      dt_obs[, f_obs := rho_c / rho_fe]
      this_derived <- "f_obs"
    }
  }

  list(dt_obs = dt_obs, derived = this_derived)
}
