# Plot a site's land-use history

Plots `soc$dt_landuse`'s land-use history, with survey dates
(`soc$dt_core$year`) marked - needs no MCMC fit, useful immediately
after constructing a `socca` object as a pre-fit sanity check (does the
recorded land-use history actually cover the survey years?).

## Usage

``` r
plot_luc(soc)
```

## Arguments

- soc:

  a `socca` object, with a non-`NULL` `dt_landuse`

## Value

a `ggplot` object
