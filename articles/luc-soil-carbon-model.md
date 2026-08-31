# How soil carbon responds to land-use change

``` r

library(socca)
library(data.table)
library(ggplot2)
```

## Purpose of this page

This page explains the model behind
[`estimate_carbon_stock_change()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock_change.md)
in plain terms - what it assumes about how soil carbon responds to a
change in land use, and why. It’s deliberately kept to the underlying
science, with no measurement detail (how carbon stock is actually
measured from a soil core is covered separately, in
[`vignette("estimating-carbon-stock")`](https://nerc-ceh.github.io/socca/articles/estimating-carbon-stock.md))
and no code (for the parameter names, function reference, and worked R
examples, see
[`vignette("dSu-model-reference")`](https://nerc-ceh.github.io/socca/articles/dSu-model-reference.md)).

## The basic idea

Under one stable land use, soil carbon stock at a site settles toward a
characteristic long-term level for that land use - its **equilibrium**.
Different land uses have different equilibria: permanent grassland, for
instance, typically holds more carbon than cropland under regular
cultivation.

When land use changes, stock doesn’t jump straight to the new
equilibrium. It moves toward it gradually - quickly at first, more
slowly as it gets close - the same shape of curve that describes many
natural processes moving toward a stable state. This model follows the
land-use-change model used in the UK’s greenhouse-gas inventory ([Levy
et al. 2018](#ref-Levy2018)).

![](luc-soil-carbon-model_files/figure-html/illustration-1.png)

A hypothetical site under arable cropping until year 10, then converted
to grassland - the more usual direction of interest, since it increases
soil carbon. Stock holds flat before the change (nothing is known about
what came before), then bends up toward grassland’s higher equilibrium
afterwards. S_eq for each land use is the same standard
equilibrium-stock value used elsewhere in the package
(dt_prior_stats_dSu, at the default reporting depth).

## The model

Within one period of stable land use, stock moves toward that land use’s
equilibrium as:

``` math
S(j) = S_\mathrm{eq} - \left(S_\mathrm{eq} - S_\mathrm{entry}\right) e^{-kj}
```

where $`j`$ is the number of years since this period began,
$`S_\mathrm{entry}`$ is whatever stock the site actually had at the
start of the period, $`S_\mathrm{eq}`$ is this land use’s equilibrium,
and $`k`$ is a rate constant controlling how quickly the gap closes. A
larger $`k`$ means faster change; the gap between current stock and
equilibrium shrinks by the same *fraction* every year, regardless of how
large it starts out.

A site’s full land-use history is broken into consecutive periods of
stable land use - each one ends where the next begins. Every period
after the first starts from wherever the trajectory actually reached by
the end of the one before it: change is continuous across a land-use
transition, never reset to some fixed starting value.

**The very first period in the record is the one exception.** With no
information about what the land use was, or how long it had already been
in place, *before* the record starts, there’s no valid elapsed time to
plug into the formula above. So stock is simply held flat through the
entire first period, at whatever level the data best support - not
assumed to already be at equilibrium, and not assumed to be moving
toward it either. Only from the first recorded change in land use onward
does the model actually let stock move.

## Keeping it simple

A few deliberate simplifications, worth knowing about:

- **One rate constant for the whole site.** $`k`$ doesn’t vary by land
  use or by direction of change - carbon accumulating under a return to
  grassland is assumed to approach its (higher) equilibrium at the same
  characteristic speed as carbon depleting under a switch to cropland
  approaches its (lower) one. Real systems may not be this symmetric.
- **One equilibrium per land use, fixed over time.** Each land-use
  category has a single long-term stock value it’s presumed to approach,
  regardless of when that period occurred - it isn’t allowed to itself
  drift over decades (e.g. with climate).
- **Transitions are treated as instantaneous in the record.** Whatever
  year a land-use change is recorded, the model treats stock as
  beginning to move the very next year - not gradually, over however
  many years the transition itself may really have taken in the field.

None of these are fundamental limits of the approach - they keep a first
model tractable, at the cost of some realism. For the fuller mechanics
(multiple land-use categories and surveys handled jointly, parameter
names, and a real worked example with actual uncertainty), see
[`vignette("dSu-model-reference")`](https://nerc-ceh.github.io/socca/articles/dSu-model-reference.md)
and
[`vignette("estimating-change")`](https://nerc-ceh.github.io/socca/articles/estimating-change.md).

## References

Levy, P., M. van Oijen, G. Buys, and S. Tomlinson. 2018. “Estimation of
Gross Land-Use Change and Its Uncertainty Using a Bayesian Data
Assimilation Approach.” *Biogeosciences* 15 (5): 1497–513.
<https://doi.org/10.5194/bg-15-1497-2018>.
