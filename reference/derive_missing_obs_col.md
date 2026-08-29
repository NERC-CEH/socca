# Derive the one `dt_obs` carbon-density field the user didn't map

`rho_c` (carbon density), `rho_fe` (fine-earth bulk density) and `f_obs`
(carbon fraction) are related by `rho_c = f_obs * rho_fe` - a raw file
commonly reports only two of the three. Must be called *after*
[`convert_to_canonical()`](https://nerc-ceh.github.io/socca/reference/convert_to_canonical.md),
since the relationship only holds in canonical units. Does nothing if
all three (or fewer than two) are present - the wizard itself requires
at least two mapped before reaching this point.

## Usage

``` r
derive_missing_obs_col(dt_obs, has_rho_fe, has_rho_c, has_f_obs)
```

## Arguments

- dt_obs:

  a data.table with canonical-unit columns for whichever of
  `rho_fe`/`rho_c`/`f_obs` were mapped

- has_rho_fe, has_rho_c, has_f_obs:

  whether each field was mapped

## Value

a list with `dt_obs` (the table, with the missing column added if
exactly two were present) and `derived` (the name of the column that was
derived, or `NULL` if all three/fewer than two were already present)
