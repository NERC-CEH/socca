# Calculate carbon stock over a site's land-use history

`log_S_t1` (the stock at the very first chronological year of
`dt_landuse`) is a free parameter decoupled from any land-use category's
equilibrium - it is not assumed that the true initial stock equals the
equilibrium of the land use in place at the time, only that the
equilibrium is informative as a prior for it. The first chronological
segment (up to the first land-use change, if any) is held flat at `S_t1`
for its entire duration: with no information about how long that land
use had already been in place before the record starts, there is no
valid elapsed time to apply the exponential-approach-to-equilibrium
formula within this segment. Later segments (from the first land-use
change onward) do move toward their category's equilibrium as usual.

## Usage

``` r
get_S_tu(dt_landuse, log_S_t1, v_logS_eq_u, k = 0.0167)
```

## Arguments

- dt_landuse:

  a `socca` object's `dt_landuse` table (`year`, `u`, `i_u`, one row per
  year)

- log_S_t1:

  scalar log stock at the very first chronological year of
  `dt_landuse` - a free baseline parameter, decoupled from any land-use
  category's equilibrium (contrast `v_logS_eq_u`)

- v_logS_eq_u:

  a length-n_u vector of log-equilibrium stock, one genuine value per
  land-use category (`i_u` = 1..n_u) - the value each segment of that
  category moves exponentially toward over time, including a
  first-category segment that recurs later in the series

- k:

  rate constant
