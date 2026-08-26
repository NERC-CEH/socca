#' Create a new `socca` object
#'
#' Internal constructor for `socca` objects. Performs no coercion - all five
#' arguments must already be `data.table`s (or `NULL`, for the two optional
#' ones) - and runs the full structural and referential-integrity validation
#' in [validate_socca()]. Most users should call [socca()] instead.
#'
#' @param dt_obs Depth-interval measurements, one row per depth interval per
#'   core: `core_id`, `i` (interval sequence), `z` (depth at bottom of
#'   interval, m), `d` (interval thickness, m), `rho_fe` (fine-earth density,
#'   kg/m^3), `rho_c` (carbon density, kg C/m^3), `f_obs` (carbon fraction),
#'   plus any derived interval/cumulative stock columns. Always in canonical
#'   units (kg C/m^3, m) - unit conversion is an ingestion-time concern, not
#'   handled here.
#' @param dt_core One row per core: `core_id`, `site_id`, `year` (the year
#'   this core was sampled), `land_use`, `land_use_sub`, `u` (canonical
#'   4-category land-use code), `loc_id`.
#' @param dt_site One row per site: `site_id`, `site` (name), `study` (the
#'   dataset/study this site's data comes from - distinct from a survey
#'   occasion), `region`, `lon`, `lat`.
#' @param dt_landuse Optional. A site's land-use *timeline*, independent of
#'   which years happen to have soil samples: `site_id`, `year` (a land-use
#'   change year), `name_u`. `NULL` if not yet recorded.
#' @param dt_methods Optional. Field/lab methodology behind one survey (one
#'   sampling round at one site), keyed by `site_id` + `year`. Expected to be
#'   sparse or entirely absent for most existing data. `NULL` if not
#'   recorded.
#'
#' @return A `socca` object: a list of the five tables with class `socca`.
#' @seealso [socca()] for the user-facing constructor.
#' @keywords internal
new_socca <- function(
  dt_obs,
  dt_core,
  dt_site,
  dt_landuse = NULL,
  dt_methods = NULL
) {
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
#' to represent soil organic carbon stock observations and their metadata.
#' A `socca` object is a list of five `data.table`s - see [new_socca()] for
#' what each one holds.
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
#'   core_id = "c1", site_id = "s1", year = 2020, u = "grass"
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
  cat("<socca> object\n")
  cat(
    nrow(x$dt_obs),
    "observations,",
    nrow(x$dt_core),
    "cores,",
    nrow(x$dt_site),
    "sites\n"
  )
  cat("\ndt_obs:\n")
  print(utils::head(x$dt_obs))
  cat("\ndt_core:\n")
  print(utils::head(x$dt_core))
  cat("\ndt_site:\n")
  print(utils::head(x$dt_site))
  cat("\ndt_landuse: ")
  if (is.null(x$dt_landuse)) {
    cat("(not provided)\n")
  } else {
    cat(nrow(x$dt_landuse), "row(s)\n")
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
  cat("Summary of <socca> object\n")
  cat("--------------------------\n")
  cat(nrow(object$dt_site), "site(s), ")
  cat(nrow(object$dt_core), "core(s), ")
  cat(nrow(object$dt_obs), "observation(s)\n")
  cat(
    "dt_landuse:",
    if (is.null(object$dt_landuse)) {
      "not provided"
    } else {
      paste(nrow(object$dt_landuse), "row(s)")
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
  print(summary(as.factor(object$dt_core$u)))
  invisible(object)
}
