# Unit choices offered for one `dt_obs` field

Adapted from `soccatoa_app`'s `get_unit_choices()` - the socca Shiny
app's raw-data wizard offers these as a per-column dropdown when mapping
a user's file to `dt_obs`. The first choice listed for each field is
always socca's own canonical unit.

## Usage

``` r
get_unit_choices(this_field)
```

## Arguments

- this_field:

  one of `dt_obs`'s field names (`z`, `d`, `rho_fe`, `rho_c`, `f_obs`)

## Value

a character vector of unit choices, or `character(0)` if `this_field`
isn't one the app offers unit conversion for
