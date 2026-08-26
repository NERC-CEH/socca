
# socca

<!-- badges: start -->
<!-- badges: end -->

socca (Soil Organic Carbon Change Analysis) provides a data structure for
soil organic carbon stock observations and their metadata, and functions
for estimating carbon stock and stock change under land-use change using a
Bayesian exponential-approach-to-equilibrium model.

## Installation

socca is not yet on CRAN or GitHub. Install the development version from a
local clone:

``` r
devtools::install("path/to/socca")
```

## Example

Build a `socca` object from its five component tables (`dt_obs`, `dt_core`,
`dt_site`, and the optional `dt_landuse`/`dt_methods`):

``` r
library(socca)

dt_obs <- data.table::data.table(
  core_id = "c1", i = 1, z = 0.1, d = 0.1, rho_fe = 1200, rho_c = 30,
  f_obs = 0.025
)
dt_core <- data.table::data.table(
  core_id = "c1", site_id = "s1", year = 2020, u = "grass"
)
dt_site <- data.table::data.table(
  site_id = "s1", site = "Example site", study = "example"
)

soc <- socca(dt_obs, dt_core, dt_site)
print(soc)
```
