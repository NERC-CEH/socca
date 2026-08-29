# Convert one column's values to socca's canonical unit

Adapted from `soccatoa_app`'s `get_standard_unit()`, restructured to
operate on one column's values and one unit at a time (matching the
Shiny wizard's per-row layout) rather than a whole named list of columns
at once.

## Usage

``` r
convert_to_canonical(v_values, this_unit)
```

## Arguments

- v_values:

  a numeric vector, in `this_unit`

- this_unit:

  one of the choices
  [`get_unit_choices()`](https://nerc-ceh.github.io/socca/reference/get_unit_choices.md)
  offers for the field `v_values` came from

## Value

`v_values` converted to socca's canonical unit for that field (m for
length, kg/m^3 for density, a plain fraction for carbon fraction)
