# Expand a sparse annual time series to a complete sequence

Fills in any gaps in an annual series by carrying the most recent known
value forward (a rolling join) onto a complete sequence from the series'
own earliest to latest year. Used internally to turn a sparse land-use
change-point table into the annual sequence
[`new_socca()`](https://nerc-ceh.github.io/socca/reference/new_socca.md)
stores in `dt_landuse`.

## Usage

``` r
pad_data(dt, time_name = "year", v_dates = NULL)
```

## Arguments

- dt:

  A `data.table` with an integer year column named `time_name`.
  **Mutated in place** (via
  [`data.table::setDT()`](https://rdrr.io/pkg/data.table/man/setDT.html)/`setkeyv()`)
  as well as returned - callers that need to keep the original untouched
  should pass a
  [`data.table::copy()`](https://rdrr.io/pkg/data.table/man/copy.html).

- time_name:

  Name of the year column in `dt`. Default `"year"`.

- v_dates:

  Optional vector of years to pad to, instead of `dt`'s own year column.
  Default `NULL` (use `dt[[time_name]]`).

## Value

`dt`, expanded to one row per year from `min(v_dates)` to
`max(v_dates)`, with all other columns rolled forward from the most
recent earlier row.
