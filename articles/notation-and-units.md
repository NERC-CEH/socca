# Notation and units

## Purpose of this page

A single reference for the symbols, terms, and units used across socca’s
vignettes and documentation - not a tutorial, just something to check a
term against or link back to from elsewhere.

## Why one fixed set of units

Every quantity `socca` stores or computes uses one consistent set of
units throughout - kilograms, metres, and plain fractions - rather than
mixing the various units field and lab data commonly arrive in (cm,
g/cm³, %, Mg/ha, and so on). Converting into this canonical set happens
once, at the point data enters the package
([`vignette("building-a-socca-object")`](https://nerc-ceh.github.io/socca/articles/building-a-socca-object.md)’s
units step, or the equivalent step in
[`vignette("using-the-shiny-app")`](https://nerc-ceh.github.io/socca/articles/using-the-shiny-app.md)’s
wizard) - everything downstream can then assume the same units apply
everywhere, with no unit-tracking needed in the model itself.

## Data and measurement terms

| Math | Code | Meaning | Unit |
|----|----|----|----|
| — | `site_id`, `core_id` | Site / core identifier | text |
| $`u`$ | `u` | Canonical land-use category | one of `woods`/`crops`/`grass`/`rough` |
| $`t`$, year | `year` | Calendar year a core was sampled | year |
| — | `survey_id` | One sampling occasion (usually one per `year`, but not always) | text |
| $`z`$ | `z` | Depth of a measured interval’s *midpoint* - not its upper or lower edge, which raw data sometimes records instead | m |
| $`d`$ | `d` | Thickness of a measured interval | m |
| $`z_1`$ | `z1` | Reporting depth - how deep a stock estimate is integrated to | m |
| $`\rho_\mathrm{fe}`$ | `rho_fe` | Bulk density of the fine-earth fraction | kg/m³ |
| $`f`$ | `f_obs` | Carbon fraction of the fine earth | fraction (0-1) |
| $`\rho`$ | `rho_c` | Carbon density, $`f \times \rho_\mathrm{fe}`$ | kg C/m³ |
| $`S`$ | `S` | Areal carbon stock, integrated to depth $`z_1`$ | kg C/m² |

## Model parameters

| Math | Code | Meaning | Unit |
|----|----|----|----|
| $`\beta`$ | `beta` | Rate carbon density declines with depth (log-linear slope) | 1/m |
| $`\gamma`$ | `gamma` | Systematic fractional measurement bias, one value per survey | fraction (dimensionless) |
| $`\psi`$ | `psi` | Assumed sd of $`\gamma`$ across surveys - how much bias to expect, before fitting | fraction (dimensionless) |
| $`\sigma`$ | `sigma` | Assumed sd of random measurement noise on $`f`$ | fraction (dimensionless) |
| $`S_\mathrm{eq}`$ | `log_S_eq_u{j}` | A land use’s long-term equilibrium stock (see [`vignette("luc-soil-carbon-model")`](https://nerc-ceh.github.io/socca/articles/luc-soil-carbon-model.md)) | kg C/m² |
| $`S_{t_1}`$ | `log_S_t1` | Stock at the very first year of a land-use record | kg C/m² |
| $`k`$ | `k` | Rate constant for approach to equilibrium | 1/year |

Stock parameters are named `log_S...` because they’re fit in log space
(which keeps stock positive without needing a hard boundary) - the
quantity with the physical units above is the stock itself,
$`S = e^{\log S}`$, not the log-transformed parameter.

## References to the fuller detail

For the science behind the land-use-change model these last three rows
belong to, see
[`vignette("luc-soil-carbon-model")`](https://nerc-ceh.github.io/socca/articles/luc-soil-carbon-model.md);
for the full parameter-naming conventions (including how `beta`/`gamma`
get indexed by year/survey when several are fitted jointly) and a
code-level worked example, see
[`vignette("dSu-model-reference")`](https://nerc-ceh.github.io/socca/articles/dSu-model-reference.md).
