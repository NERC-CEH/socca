# Building a socca object from raw data

``` r

library(socca)
library(data.table)
library(ggplot2)
library(latex2exp)
set.seed(586)
```

## Purpose of this page

The other vignettes all start from `soc_EB`, an already-built `socca`
object for Easter Bush. This page instead shows how such an object gets
built in the first place - starting from a flat table of raw survey
observations and working through to a fitted carbon stock estimate,
across four real sites chosen to show different ways that step can go.
For the statistical model behind
[`estimate_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock.md)
itself, see
[`vignette("estimating-carbon-stock")`](https://nerc-ceh.github.io/socca/articles/estimating-carbon-stock.md),
which this page builds directly on rather than repeating.

“Raw” here means the flat table produced by the wider `soccatoa_stats`
project’s own data-processing pipeline - one row per depth interval per
core, before any of it has been organised into the shape
[`socca()`](https://nerc-ceh.github.io/socca/reference/socca.md)
expects - not literally unprocessed field or lab data.

## The raw data shape

`dt_soilc_examples` is a small slice of that flat table, covering four
real sites:

``` r

dt_soilc_examples[, .N, by = .(survey, site_id, loc_id, u)]
```

        survey    site_id         loc_id      u     N
        <char>     <char>         <char> <char> <int>
     1:   ELUM       Aber       Aber_24C  grass     9
     2:   ELUM       Aber        Aber_24  crops     9
     3:   ELUM E. Drayton    E_Drayton_3  woods     9
     4:   ELUM E. Drayton E_Drayton_3_4c  crops     9
     5:   ELUM E. Drayton    E_Drayton_4  woods     9
     6:   ELUM E. Drayton   E_Drayton_5C  grass     9
     7:   ELUM E. Drayton    E_Drayton_5  woods     9
     8:   ELUM      GREEN      GREEN_13C  crops     9
     9:   ELUM      GREEN       GREEN_13  crops     9
    10:   Ward         22              8  grass    15

Zooming in on a single core makes the shape concrete - here are all the
depth intervals measured in GREEN’s first core:

``` r

core1 <- dt_soilc_examples[site_id == "GREEN", core_id][1]
dt_soilc_examples[site_id == "GREEN" & core_id == core1]
```

       region survey   site site_id      lon      lat  year land_use land_use_sub
       <char> <char> <char>  <char>    <num>    <num> <int>   <char>       <char>
    1:     en   ELUM  GREEN   GREEN -0.50477 53.40974  2012    crops       Arable
    2:     en   ELUM  GREEN   GREEN -0.50477 53.40974  2012    crops       Arable
    3:     en   ELUM  GREEN   GREEN -0.50477 53.40974  2012    crops       Arable
          loc_id     core_id     z     d   rho_fe     rho_c     f_obs    s_fei
          <char>      <char> <num> <num>    <num>     <num>     <num>    <num>
    1: GREEN_13C GREEN_13C_1  0.15   0.3 1058.836 22.465321 0.0212170 317.6508
    2: GREEN_13C GREEN_13C_1  0.40   0.2 1730.912 10.772848 0.0062238 346.1823
    3: GREEN_13C GREEN_13C_1  0.75   0.5 1361.773  6.442821 0.0047312 680.8866
           S_fez     s_ci      S_cz     i      u    z2
           <num>    <num>     <num> <int> <char> <num>
    1:  317.6508 6.833138  6.833138     1  crops   0.3
    2:  663.8331 2.172667  9.005804     2  crops   0.5
    3: 1344.7197 3.271771 12.277575     3  crops   1.0

Every row is one depth interval measured in one soil core. Some columns
describe that one interval (`z`, `d`, `rho_fe`, `rho_c`, `f_obs`); some
describe the whole core it came from (`core_id`, `year`, `land_use`,
`u`) and are repeated on every one of that core’s rows; others describe
the whole site (`site_id`, `site`, `lon`, `lat`) and are repeated across
every row the site contributes.
[`socca()`](https://nerc-ceh.github.io/socca/reference/socca.md) doesn’t
take this shape directly - it wants that same information split into
three separate tables, one at each level of detail, so a site’s name and
coordinates aren’t stored over and over once per depth interval.

## A small helper to reshape one site’s data

The steps are the same for every site, so it’s worth writing once:
filter down to one site (and, where needed, one sampling location within
it), then pull out the three tables
[`socca()`](https://nerc-ceh.github.io/socca/reference/socca.md)
expects.

``` r

split_one_site <- function(dt, this_site_id, this_loc_id = NULL, this_survey = NULL) {
  if (!is.null(this_survey)) {
    dt <- dt[survey == this_survey]
  }
  dt <- dt[site_id == this_site_id]
  if (!is.null(this_loc_id)) {
    dt <- dt[loc_id == this_loc_id]
  }

  dt_obs <- dt[,
    list(core_id, i, z, d, rho_fe, rho_c, f_obs, s_fei, S_fez, s_ci, S_cz, z2)
  ]
  dt_core <- unique(
    dt[, list(core_id, year, land_use, land_use_sub, u, loc_id)],
    by = "core_id"
  )
  dt_site <- unique(
    dt[, list(site_id, site, study = survey, region, lon, lat)],
    by = "site_id"
  )[1]

  list(dt_obs = dt_obs, dt_core = dt_core, dt_site = dt_site)
}
```

One renaming detail matters here: the raw table’s `survey` column (which
study a site came from) becomes `study` in `dt_site` - that’s the column
name [`socca()`](https://nerc-ceh.github.io/socca/reference/socca.md)
actually expects, not a stylistic choice. l_chimney`this_survey` is an
extra filter beyond what a single site normally needs; the first example
below explains why it’s there.

## Chimney Meadows: the simplest case

Chimney Meadows is a single-visit grassland site from the Ward study,
sampled in 2010: one location, one land use, three cores. Its own site
identifier is just the short code `"22"` - and short codes like this
aren’t always unique across different studies pooled into one table. The
same code happens to also identify an unrelated site from a different
study here, so this one needs identifying by study as well as by code:

``` r

l_chimney <- split_one_site(dt_soilc_examples, "22", this_survey = "Ward")
soc_chimney <- socca(l_chimney$dt_obs, l_chimney$dt_core, l_chimney$dt_site)
```

    Warning: no `dt_landuse` provided - land-use history is unavailable

    Warning: no `dt_methods` provided - field/lab methodology is unavailable

Two warnings appear, and both are expected: this raw table carries no
land-use-change history for any of these sites (`dt_landuse`), and no
record of field/lab methodology (`dt_methods`) -
[`socca()`](https://nerc-ceh.github.io/socca/reference/socca.md) flags
their absence as a completeness note, not a problem to fix. Neither is
needed for a single-point-in-time estimate; they matter for the change
model instead (see
[`vignette("estimating-change")`](https://nerc-ceh.github.io/socca/articles/estimating-change.md)).

``` r

print(soc_chimney)
```

    <socca> object - Chimney Meadows_22 ( 22 )
    15 observations, 3 cores

    dt_obs:
       core_id     i      z     d   rho_fe     rho_c      f_obs s_fei S_fez
        <char> <int>  <num> <num>    <num>     <num>      <num> <num> <num>
    1:      64     1 0.0375 0.075 402.6250 77.268278 0.19191128    NA    NA
    2:      64     2 0.1375 0.125 489.6951 47.356648 0.09670639    NA    NA
    3:      64     3 0.3000 0.200 826.3905 47.548279 0.05753730    NA    NA
    4:      64     4 0.5000 0.200 900.2367 17.875461 0.01985640    NA    NA
    5:      64     5 0.8000 0.400 347.9525  4.048841 0.01163619    NA    NA
    6:      65     1 0.0375 0.075 402.6250 73.414424 0.18233946    NA    NA
           s_ci      S_cz    z2
          <num>     <num> <num>
    1: 5.795121  5.795121 0.075
    2: 7.200467 12.995588 0.200
    3: 9.582060 22.577648 0.400
    4: 3.522065 26.099713 0.600
    5: 1.619536 27.719249 1.000
    6: 5.506082  5.506082 0.075

    dt_core:
       core_id  year           land_use land_use_sub      u loc_id survey_id
        <char> <int>             <char>       <char> <fctr> <char>    <char>
    1:      64  2010 improved grassland   Unimproved  grass      8      2010
    2:      65  2010 improved grassland   Unimproved  grass      8      2010
    3:      66  2010 improved grassland   Unimproved  grass      8      2010

    dt_site:
       site_id               site  study region       lon      lat
        <char>             <char> <char> <char>     <num>    <num>
    1:      22 Chimney Meadows_22   Ward     en -1.487197 51.69302

    dt_landuse: (not provided)

    dt_methods: (not provided)

Fitting uses the `BayesianTools` package ([Hartig et al.
2017](#ref-Hartig2017)) and the DREAM sampler ([ter Braak and Vrugt
2008](#ref-terBraak2008)), exactly as in
[`vignette("estimating-carbon-stock")`](https://nerc-ceh.github.io/socca/articles/estimating-carbon-stock.md):

``` r

set.seed(586)
fit_chimney <- estimate_carbon_stock(soc_chimney, t = 2010, psi = 0, n_iter = 6000)
print(fit_chimney)
```

    <socca_fit> object - Chimney Meadows_22
    model: single-survey, year 2010
    psi = 0 , prior_type = u-specific
    5703 posterior draws, rhat:
    Potential scale reduction factors:

          Point est. Upper C.I.
    par 1       1.03       1.08
    par 2       1.05       1.11
    par 3       1.01       1.01

    Multivariate psrf

    1.02

``` r

summary(fit_chimney)
```

    Summary of <socca_fit> object - Chimney Meadows_22
    ---------------------------------
    S at year 2010 :
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
      21.98   25.61   26.31   26.31   26.87   29.30 

``` r

plot(fit_chimney, type = "trace")
```

![](building-a-socca-object_files/figure-html/chimney-depth-1.png)

Sampled fitted lines against Chimney Meadows’ observed depth profile.

``` r

plot(fit_chimney, type = "posterior")
```

![](building-a-socca-object_files/figure-html/chimney-depth-2.png)

Sampled fitted lines against Chimney Meadows’ observed depth profile.

``` r

plot(fit_chimney, type = "depth")
```

![](building-a-socca-object_files/figure-html/chimney-depth-3.png)

Sampled fitted lines against Chimney Meadows’ observed depth profile.

## GREEN: checking before you trust it

GREEN is a cropland site from the ELUM study, surveyed in 2012, with two
sampling locations. Before filtering by `site_id` alone, it’s worth
checking what land use each location actually records:

``` r

unique(dt_soilc_examples[site_id == "GREEN", .(loc_id, u)])
```

          loc_id      u
          <char> <char>
    1: GREEN_13C  crops
    2:  GREEN_13  crops

Both locations agree - crops - so `site_id` alone is safe here. That’s
confirmed by checking, not assumed:

``` r

l_green <- split_one_site(dt_soilc_examples, "GREEN")
soc_green <- suppressWarnings(
  socca(l_green$dt_obs, l_green$dt_core, l_green$dt_site)
)

set.seed(586)
fit_green <- estimate_carbon_stock(soc_green, t = 2012, psi = 0, n_iter = 6000)
summary(fit_green)
```

    Summary of <socca_fit> object - GREEN
    ---------------------------------
    S at year 2012 :
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
      11.31   12.04   12.31   12.28   12.50   13.64 

``` r

plot(fit_green, type = "trace")
```

![](building-a-socca-object_files/figure-html/green-fit-1.png)

``` r

plot(fit_green, type = "posterior")
```

![](building-a-socca-object_files/figure-html/green-fit-2.png)

``` r

plot(fit_green, type = "depth")
```

![](building-a-socca-object_files/figure-html/green-fit-3.png)

(The same two completeness warnings fire here as at Chimney Meadows -
suppressed from here on now that they’ve been explained once.)

## E. Drayton: when one site_id isn’t one place

The same check tells a different story at E. Drayton:

``` r

unique(dt_soilc_examples[site_id == "E. Drayton", .(loc_id, u)])
```

               loc_id      u
               <char> <char>
    1:    E_Drayton_3  woods
    2: E_Drayton_3_4c  crops
    3:    E_Drayton_4  woods
    4:   E_Drayton_5C  grass
    5:    E_Drayton_5  woods

One `site_id` here covers five separate locations spanning three
different land uses. That’s real - different experimental plots at the
same broad site, not a data error - but it means `site_id` alone isn’t
enough to isolate a single land use. Filtering to one location fixes it:

``` r

l_edrayton <- split_one_site(
  dt_soilc_examples,
  "E. Drayton",
  this_loc_id = "E_Drayton_3"
)
soc_edrayton <- suppressWarnings(
  socca(l_edrayton$dt_obs, l_edrayton$dt_core, l_edrayton$dt_site)
)

set.seed(586)
fit_edrayton <- estimate_carbon_stock(soc_edrayton, t = 2012, psi = 0, n_iter = 6000)
summary(fit_edrayton)
```

    Summary of <socca_fit> object - E. Drayton
    ---------------------------------
    S at year 2012 :
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
      7.589   8.742   8.957   8.911   9.072   9.762 

``` r

plot(fit_edrayton, type = "trace")
```

![](building-a-socca-object_files/figure-html/edrayton-fit-1.png)

``` r

plot(fit_edrayton, type = "posterior")
```

![](building-a-socca-object_files/figure-html/edrayton-fit-2.png)

``` r

plot(fit_edrayton, type = "depth")
```

![](building-a-socca-object_files/figure-html/edrayton-fit-3.png)

Skipping that filtering step wouldn’t go unnoticed:
[`estimate_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock.md)
checks that every core contributing to a fitted year shares one land
use, and stops with an error naming the land uses involved (“more than
one land use across cores…”) rather than silently mixing them.

## Aber: the same lesson, a different site

Aber shows the same pattern on a smaller scale - two locations, two land
uses:

``` r

unique(dt_soilc_examples[site_id == "Aber", .(loc_id, u)])
```

         loc_id      u
         <char> <char>
    1: Aber_24C  grass
    2:  Aber_24  crops

The fix is the same one used for E. Drayton:

``` r

l_aber <- split_one_site(dt_soilc_examples, "Aber", this_loc_id = "Aber_24C")
soc_aber <- suppressWarnings(
  socca(l_aber$dt_obs, l_aber$dt_core, l_aber$dt_site)
)

set.seed(586)
fit_aber <- estimate_carbon_stock(soc_aber, t = 2012, psi = 0, n_iter = 6000)
summary(fit_aber)
```

    Summary of <socca_fit> object - Aber
    ---------------------------------
    S at year 2012 :
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
      11.98   13.02   13.28   13.30   13.54   15.23 

``` r

plot(fit_aber, type = "trace")
```

![](building-a-socca-object_files/figure-html/aber-fit-1.png)

``` r

plot(fit_aber, type = "posterior")
```

![](building-a-socca-object_files/figure-html/aber-fit-2.png)

``` r

plot(fit_aber, type = "depth")
```

![](building-a-socca-object_files/figure-html/aber-fit-3.png)

## Comparing the estimates

Putting all four estimates side by side:

``` r

dt_compare <- data.table(
  site = c("Chimney Meadows", "GREEN", "E. Drayton", "Aber"),
  u = c("grass", "crops", "woods", "grass"),
  S = c(
    mean(exp(fit_chimney$dt_mcmc$log_S)),
    mean(exp(fit_green$dt_mcmc$log_S)),
    mean(exp(fit_edrayton$dt_mcmc$log_S)),
    mean(exp(fit_aber$dt_mcmc$log_S))
  ),
  sd_S = c(
    sd(exp(fit_chimney$dt_mcmc$log_S)),
    sd(exp(fit_green$dt_mcmc$log_S)),
    sd(exp(fit_edrayton$dt_mcmc$log_S)),
    sd(exp(fit_aber$dt_mcmc$log_S))
  )
)
dt_compare[]
```

                  site      u         S      sd_S
                <char> <char>     <num>     <num>
    1: Chimney Meadows  grass 26.313256 0.9120789
    2:           GREEN  crops 12.276291 0.3440351
    3:      E. Drayton  woods  8.911259 0.2773238
    4:            Aber  grass 13.299214 0.4353875

``` r

p <- ggplot(dt_compare, aes(x = reorder(site, S), y = S, colour = u))
p <- p + geom_pointrange(aes(ymin = S - sd_S, ymax = S + sd_S))
p <- p + coord_flip()
p <- p + xlab(NULL) + ylab(TeX("Estimated carbon stock, $S$ (kg C/m^2)"))
p
```

![](building-a-socca-object_files/figure-html/compare-plot-1.png)

Estimated carbon stock (mean +/- sd) across the four example sites.

These four land uses aren’t a coincidence-free comparison of carbon
stock by land use, though - each estimate comes from a single site in a
single year, not a designed comparison. All four are also single-year
snapshots: none of these sites has a second survey in this dataset, so
there’s no change to estimate here. For that, see
[`vignette("estimating-change")`](https://nerc-ceh.github.io/socca/articles/estimating-change.md),
which picks up from exactly this kind of object.

## References

Hartig, Florian, Francesco Minunno, and Stefan Paul. 2017.
*BayesianTools: General-Purpose MCMC and SMC Samplers and Tools for
Bayesian Statistics*.

ter Braak, Cajo J. F., and Jasper A. Vrugt. 2008. “Differential
Evolution Markov Chain with Snooker Updater and Fewer Chains.”
*Statistics and Computing* 18 (4): 435–46.
<https://doi.org/10.1007/s11222-008-9104-9>.
