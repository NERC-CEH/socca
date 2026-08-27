# Collapse an annual land-use series into contiguous same-land-use runs

Collapses `dt_landuse` (one row per year) into one row per contiguous
same-land-use run ("segment"), giving the year range and land-use
identity of each. Used to draw a background per land-use period on a
stock-over-time plot.

## Usage

``` r
get_u_segments(dt_landuse)
```

## Arguments

- dt_landuse:

  a `socca` object's `dt_landuse` table (`year`, `u`, `i_u`)

## Value

a data table with columns `seg`, `u`, `i_u`, `year_from`, `year_to`
