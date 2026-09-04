
# socca

<!-- badges: start -->
[![R-CMD-check](https://github.com/NERC-CEH/socca/actions/workflows/R-CMD-check.yaml/badge.svg?branch=main)](https://github.com/NERC-CEH/socca/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/NERC-CEH/socca/actions/workflows/pkgdown.yaml/badge.svg?branch=main)](https://github.com/NERC-CEH/socca/actions/workflows/pkgdown.yaml)
[![test-coverage](https://github.com/NERC-CEH/socca/actions/workflows/test-coverage.yaml/badge.svg?branch=main)](https://github.com/NERC-CEH/socca/actions/workflows/test-coverage.yaml)
<!-- badges: end -->

socca (Soil Organic Carbon Change Analysis) provides a data structure for
soil organic carbon stock observations and metadata, and
functions for estimating carbon stock and stock change under land-use
change using a Bayesian exponential-approach-to-equilibrium model.

## Installation

``` r
devtools::install_github("NERC-CEH/socca")
```

## Example

A `socca` object represents a single site, built from its component tables
(`dt_obs`, `dt_core`, `dt_site`, and the optional `dt_landuse`/`dt_methods`):

``` r
library(socca)

dt_obs <- data.table::data.table(
  core_id = "c1", i = 1, z = 0.1, d = 0.1, rho_fe = 1200, rho_c = 30,
  f_obs = 0.025
)
dt_core <- data.table::data.table(
  core_id = "c1", year = 2020, u = "grass"
)
dt_site <- data.table::data.table(
  site_id = "s1", site = "Example site", study = "example"
)
dt_landuse <- data.table::data.table(
  year = c(2000, 2010), u = c("woods", "grass")
)

soc <- socca(dt_obs, dt_core, dt_site, dt_landuse = dt_landuse)
print(soc)
```
