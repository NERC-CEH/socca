#' Expand a sparse annual time series to a complete sequence
#'
#' Fills in any gaps in an annual series by carrying the most recent known
#' value forward (a rolling join) onto a complete sequence from the
#' series' own earliest to latest year. Used internally to turn a sparse
#' land-use change-point table into the annual sequence [new_socca()]
#' stores in `dt_landuse`.
#'
#' @param dt A `data.table` with an integer year column named `time_name`.
#'   **Mutated in place** (via `data.table::setDT()`/`setkeyv()`) as well as
#'   returned - callers that need to keep the original untouched should pass
#'   a `data.table::copy()`.
#' @param time_name Name of the year column in `dt`. Default `"year"`.
#' @param v_dates Optional vector of years to pad to, instead of `dt`'s own
#'   year column. Default `NULL` (use `dt[[time_name]]`).
#'
#' @return `dt`, expanded to one row per year from `min(v_dates)` to
#'   `max(v_dates)`, with all other columns rolled forward from the most
#'   recent earlier row.
#' @keywords internal
pad_data <- function(dt, time_name = "year", v_dates = NULL) {
  data.table::setDT(dt)
  if (is.null(v_dates)) {
    v_dates <- dt[[time_name]]
  }

  first <- min(v_dates, na.rm = TRUE)
  last <- max(v_dates, na.rm = TRUE)
  dt_date <- data.table::data.table(year = first:last)

  data.table::setnames(dt_date, "year", time_name)
  data.table::setkeyv(dt_date, time_name)
  data.table::setkeyv(dt, time_name)

  dt[dt_date, roll = TRUE]
}
