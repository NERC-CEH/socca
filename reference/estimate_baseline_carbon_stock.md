# Estimate carbon stock at the first survey

A thin wrapper over
[`estimate_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock.md),
using the earliest year in `soc$dt_core$year` as `t`.

## Usage

``` r
estimate_baseline_carbon_stock(soc, ...)
```

## Arguments

- soc:

  a `socca` object

- ...:

  passed on to
  [`estimate_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock.md)

## Value

a
[`new_socca_fit()`](https://nerc-ceh.github.io/socca/reference/new_socca_fit.md)
object
