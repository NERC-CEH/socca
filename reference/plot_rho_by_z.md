# Plot carbon density and fraction against depth for illustrative values

Illustrative diagnostic plot, not driven by any fitted `socca_fit` -
defaults are for improved grassland (Levy et al. 2024e); pass a fitted
`S`/`beta` to visualize a specific result instead.

## Usage

``` r
plot_rho_by_z(S = 9.87, beta = -5.68648, rho_fe = 1094, z1 = 0.8)
```

## Arguments

- S:

  carbon stock, kg C/m^2

- beta:

  rate of decline of carbon density with depth

- rho_fe:

  fine-earth density, kg/m^3 (assumed constant with depth)

- z1:

  the profile depth to consider, in m

## Value

a list of two `ggplot` objects, `p_rho` (density vs. depth) and `p_f`
(carbon fraction vs. depth)
