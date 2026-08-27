# Build the annual `dt_landuse` table from a sparse change-point input

Validates the sparse input (structure, canonical `u` levels) and pads it
to a complete annual sequence via
[`pad_data()`](https://nerc-ceh.github.io/socca/reference/pad_data.md),
adding `i_u` - the chronological first-appearance order of each `u`
value at this site. `i_u` indexes equilibrium-stock parameters
(`log_S_eq_u{i_u}`) - it is not the canonical land-use code, which is
`u` itself.

## Usage

``` r
build_dt_landuse(dt_landuse)
```

## Arguments

- dt_landuse:

  The sparse change-point table (`year`, `u`, one row per land-use
  change), or `NULL`.

## Value

The annual `dt_landuse` table (`year`, `u`, `i_u`), or `NULL` if
`dt_landuse` is `NULL`.
