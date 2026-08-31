#' Create a new `socca` object
#'
#' Internal constructor for `socca` objects, representing **a single site's**
#' soil organic carbon stock observations and metadata. Performs no coercion
#' beyond what defines the object itself (the canonical `u` land-use factor,
#' and padding `dt_landuse` to annual resolution - see below) - most users
#' should call [socca()] instead.
#'
#' @param dt_obs Depth-interval measurements, one row per depth interval per
#'   core: `core_id`, `i` (interval sequence), `z` (depth of the interval's
#'   *midpoint*, m - not its upper or lower edge, which raw data sometimes
#'   records instead; the depth-decay model this package fits is defined in
#'   terms of the midpoint), `d` (interval thickness, m), `rho_fe`
#'   (fine-earth density, kg/m^3), `rho_c` (carbon density, kg C/m^3),
#'   `f_obs` (carbon fraction), plus any derived interval/cumulative stock
#'   columns. Always in canonical units (kg C/m^3, m) - unit conversion is
#'   an ingestion-time concern, not handled here.
#' @param dt_core One row per core: `core_id`, `year` (the year this core was
#'   sampled), `survey_id` (identifies the sampling occasion - optional; if
#'   absent, derived as `as.character(year)`, the right default unless a
#'   site has more than one survey in the same year, e.g. a repeatability
#'   comparison between two methods), `land_use`, `land_use_sub`, `u`
#'   (canonical land-use code - one of "woods"/"crops"/"grass"/"rough",
#'   stored as a factor), `loc_id`.
#' @param dt_site Exactly one row, describing the site this object
#'   represents: `site_id`, `site` (name), `study` (the dataset/study this
#'   site's data comes from - distinct from a survey occasion), `region`,
#'   `lon`, `lat`.
#' @param dt_landuse Optional. The site's land-use *timeline*, as the sparse
#'   change-point history you'd naturally record ("land use changed to X in
#'   year Y"): `year`, `u`. Padded internally to a complete annual sequence
#'   (via [pad_data()]) before storage, with a chronological `i_u` added
#'   (order of first appearance of each `u` value at this site - used only
#'   to index equilibrium-stock parameters, not the same thing as `u`
#'   itself). `NULL` if not yet recorded.
#' @param dt_methods Optional. Field/lab methodology behind one survey (one
#'   sampling round at this site), keyed by `survey_id` - not `year`, since
#'   two surveys sharing a year (e.g. a repeatability comparison) need their
#'   own methodology rows. Expected to be sparse or entirely absent for most
#'   existing data. `NULL` if not recorded.
#'
#' @return A `socca` object: a list of the tables with class `socca`.
#' @seealso [socca()] for the user-facing constructor.
#' @keywords internal
new_socca <- function(
  dt_obs,
  dt_core,
  dt_site,
  dt_landuse = NULL,
  dt_methods = NULL
) {
  if (!data.table::is.data.table(dt_core)) {
    stop("`dt_core` must be a data table", call. = FALSE)
  }
  check_required_cols(dt_core, "dt_core")

  dt_core <- data.table::copy(dt_core)
  dt_core[, u := to_u_factor(u, "dt_core")]
  if (!("survey_id" %in% names(dt_core))) {
    dt_core[, survey_id := as.character(year)]
  }

  dt_landuse <- build_dt_landuse(dt_landuse)

  validate_socca(dt_obs, dt_core, dt_site, dt_landuse, dt_methods)

  x <- list(
    dt_obs = dt_obs,
    dt_core = dt_core,
    dt_site = dt_site,
    dt_landuse = dt_landuse,
    dt_methods = dt_methods
  )
  class(x) <- c("socca", "list")
  x
}

#' Create a `socca` object
#'
#' Constructor for `socca` objects, the data structure `socca` functions use
#' to represent soil organic carbon stock observations and
#' metadata. A `socca` object is a list of `data.table`s - see [new_socca()]
#' for what each one holds.
#'
#' `data.frame` inputs are converted to `data.table` automatically; this is
#' a generic function so that reading directly from files can be added later
#' without changing this interface.
#'
#' @inheritParams new_socca
#' @param ... Passed on to methods.
#'
#' @return A `socca` object.
#' @seealso [new_socca()] for the table schemas and validation rules.
#' @examples
#' dt_obs <- data.table::data.table(
#'   core_id = "c1", i = 1, z = 0.1, d = 0.1, rho_fe = 1200, rho_c = 30,
#'   f_obs = 0.025
#' )
#' dt_core <- data.table::data.table(
#'   core_id = "c1", year = 2020, u = "grass"
#' )
#' dt_site <- data.table::data.table(
#'   site_id = "s1", site = "Example site", study = "example"
#' )
#' soc <- socca(dt_obs, dt_core, dt_site)
#' @export
socca <- function(dt_obs, ...) {
  UseMethod("socca")
}

#' @rdname socca
#' @export
socca.default <- function(dt_obs, ...) {
  stop("Unsupported input type for `dt_obs`: ", class(dt_obs)[1], call. = FALSE)
}

#' @rdname socca
#' @export
socca.data.frame <- function(
  dt_obs,
  dt_core,
  dt_site,
  dt_landuse = NULL,
  dt_methods = NULL,
  ...
) {
  data.table::setDT(dt_obs)
  data.table::setDT(dt_core)
  data.table::setDT(dt_site)
  if (!is.null(dt_landuse)) {
    data.table::setDT(dt_landuse)
  }
  if (!is.null(dt_methods)) {
    data.table::setDT(dt_methods)
  }
  new_socca(dt_obs, dt_core, dt_site, dt_landuse, dt_methods)
}

#' @rdname socca
#' @export
socca.data.table <- socca.data.frame

#' @export
#' @method print socca
print.socca <- function(x, ...) {
  cat("<socca> object -", x$dt_site$site, "(", x$dt_site$site_id, ")\n")
  cat(nrow(x$dt_obs), "observations,", nrow(x$dt_core), "cores\n")
  cat("\ndt_obs:\n")
  print(utils::head(x$dt_obs))
  cat("\ndt_core:\n")
  print(utils::head(x$dt_core))
  cat("\ndt_site:\n")
  print(x$dt_site)
  cat("\ndt_landuse: ")
  if (is.null(x$dt_landuse)) {
    cat("(not provided)\n")
  } else {
    cat(nrow(x$dt_landuse), "year(s)\n")
    print(utils::head(x$dt_landuse))
  }
  cat("\ndt_methods: ")
  if (is.null(x$dt_methods)) {
    cat("(not provided)\n")
  } else {
    cat(nrow(x$dt_methods), "row(s)\n")
    print(utils::head(x$dt_methods))
  }
  invisible(x)
}

#' @export
#' @method summary socca
summary.socca <- function(object, ...) {
  cat("Summary of <socca> object -", object$dt_site$site, "\n")
  cat("--------------------------\n")
  cat(nrow(object$dt_core), "core(s), ")
  cat(nrow(object$dt_obs), "observation(s)\n")
  cat(
    "dt_landuse:",
    if (is.null(object$dt_landuse)) {
      "not provided"
    } else {
      paste(nrow(object$dt_landuse), "year(s)")
    },
    "\n"
  )
  cat(
    "dt_methods:",
    if (is.null(object$dt_methods)) {
      "not provided"
    } else {
      paste(nrow(object$dt_methods), "row(s)")
    },
    "\n"
  )
  cat("\nLand use (dt_core$u):\n")
  print(summary(object$dt_core$u))
  invisible(object)
}
