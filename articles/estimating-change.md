# Estimating change in soil organic carbon stock

``` r

library(socca)
library(data.table)
library(ggplot2)
library(latex2exp)
set.seed(586)
```

## Purpose of this page

This page extends the single-survey model (see
[`vignette("estimating-carbon-stock")`](https://nerc-ceh.github.io/socca/articles/estimating-carbon-stock.md))
to estimate *change* in soil carbon stock between two or more surveys,
using the land-use-change-aware “dSu” model. For the model’s mechanics,
parameter naming, and a first worked example, see
[`vignette("dSu-model-reference")`](https://nerc-ceh.github.io/socca/articles/dSu-model-reference.md);
here, we focus on an applied question those mechanics raise directly:
how much does the reported change actually depend on the choice of
prior?

## Why prior choice matters here

Soil carbon stock moves toward a land-use-specific equilibrium
$`S_u^{eq}`$ after a change in land use, following the model of land-use
change used in the UK greenhouse-gas inventory ([Levy et al.
2018](#ref-Levy2018)):

``` math
S_t = S_{u}^\mathrm{eq} - (S_{u}^\mathrm{eq} - S_{t1}) \exp(-k \Delta t)
 \qquad(1)
```

Unlike the single-survey model, this needs a *land-use-specific* stock
prior for every category present in a site’s history, since different
land uses have genuinely different equilibrium stocks. But real land-use
histories often don’t survey every category while it’s actually in
effect - a land use present only in a site’s very first segment, for
instance, never gets to directly inform its own equilibrium (see
[`vignette("dSu-model-reference")`](https://nerc-ceh.github.io/socca/articles/dSu-model-reference.md)’s
worked example). For a parameter like that, the prior *is* effectively
the estimate, so it’s worth checking directly how much that choice
actually matters.

## The example site

`soc_EB`’s real depth-profile observations, with a synthetic land-use
history overlaid (grass until 2010, then cropland) to give the model a
real transition to demonstrate on - see
[`plot_luc()`](https://nerc-ceh.github.io/socca/reference/plot_luc.md):

``` r

plot_luc(soc_EB)
```

![](estimating-change_files/figure-html/fig-luc-1.png)

Figure 1: soc_EB’s land-use history, survey years marked.

## Fitting with the default, land-use-specific prior

Fitting uses the `BayesianTools` package ([Hartig et al.
2017](#ref-Hartig2017)) and the DREAM sampler ([ter Braak and Vrugt
2008](#ref-terBraak2008)) - the same machinery
[`estimate_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock.md)
uses for the single-survey model:

``` r

fit_u <- estimate_carbon_stock_change(soc_EB, t1 = 2004, t2 = 2011, psi = 0)
summary(fit_u)
```

    Summary of <socca_fit> object - Easter Bush
    ---------------------------------
    S at year 2004 :
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
      12.46   12.59   12.62   12.62   12.66   12.80

    S at year 2011 :
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
      12.14   12.27   12.29   12.29   12.32   12.45

    dS ( 2004 -> 2011 ):
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
    -0.3982 -0.3472 -0.3321 -0.3316 -0.3172 -0.2349 

``` r

n_u <- max(soc_EB$dt_landuse$i_u)
v_u <- soc_EB$dt_landuse$u[match(seq_len(n_u), soc_EB$dt_landuse$i_u)]
plot_priors_dSu(
  fit_u$settings$prior,
  v_u = v_u,
  v_year = fit_u$settings$v_year,
  v_survey_id = fit_u$settings$v_survey_id
)
```

![](estimating-change_files/figure-html/fig-priors-u-1.png)

Figure 2: The land-use-specific prior actually used - each stock facet
labelled by the land use that informed it.

``` r

fit_u$settings$v_unsupported_stock
```

    [1] "log_S_eq_u1"

`log_S_eq_u1` - grass’s equilibrium - is exactly this kind of
unsupported parameter: grass is only ever the first segment here, so its
posterior tracks its prior directly.

## Sensitivity to prior choice

To check whether that matters, refit with
`prior_type = "weakly-informative"` - the same pooled statistic for
*every* stock parameter, regardless of land use, as if no land-use
stratification had been done. Same data, same `psi`, same seed; the
prior is the only thing that differs:

``` r

fit_weak <- estimate_carbon_stock_change(
  soc_EB,
  t1 = 2004,
  t2 = 2011,
  psi = 0,
  prior_type = "weakly-informative"
)
```

``` r

plot(fit_u, type = "posterior", param = "S_eq_u1")
plot(fit_weak, type = "posterior", param = "S_eq_u1")
```

![](estimating-change_files/figure-html/fig-S-eq-u1-compare-1.png)

Figure 3: log_S_eq_u1’s posterior under the default, land-use-specific
prior.

![](estimating-change_files/figure-html/fig-S-eq-u1-compare-2.png)

Figure 4: The same parameter under the weakly-informative prior -
visibly different, since nothing in the data pulls it either way.

``` r

dt_compare <- rbind(
  fit_u$dt_change[, list(prior_type = "u-specific", mean_dS = mean(dS), sd_dS = sd(dS))],
  fit_weak$dt_change[,
    list(prior_type = "weakly-informative", mean_dS = mean(dS), sd_dS = sd(dS))
  ]
)
dt_compare
```

               prior_type    mean_dS      sd_dS
                   <char>      <num>      <num>
    1:         u-specific -0.3315712 0.02305058
    2: weakly-informative -0.3451843 0.01789240

Table 1

As expected, the unsupported parameter’s posterior clearly tracks
whichever prior it was given - confirming the land-use-specific prior is
doing real work, not just cosmetic labelling. Whether the *headline*
change estimate (`dS`) also shifts meaningfully depends on how much the
two priors actually disagree for the land uses present at this
particular site; here it stays broadly similar, since `dS` is read off
the fitted trajectory between two years that *are* both directly
supported by data, and isn’t itself one of the parameters whose prior
just changed.

## Relating this back to psi

[`vignette("estimating-carbon-stock")`](https://nerc-ceh.github.io/socca/articles/estimating-carbon-stock.md)
showed that a single survey can’t separate a true stock difference from
`gamma`, its own systematic measurement bias - whatever `psi` is
assumed, that uncertainty passes essentially unchanged into the
estimated stock. The change model’s `survey_id`-indexed `gamma` is the
direct response to that: independent surveys of the same site get
independent, genuinely separate biases, which can partially cancel when
what’s reported is the *change* between them rather than either stock
alone.

## References

Hartig, Florian, Francesco Minunno, and Stefan Paul. 2017.
*BayesianTools: General-Purpose MCMC and SMC Samplers and Tools for
Bayesian Statistics*.

Levy, P., M. van Oijen, G. Buys, and S. Tomlinson. 2018. “Estimation of
Gross Land-Use Change and Its Uncertainty Using a Bayesian Data
Assimilation Approach.” *Biogeosciences* 15 (5): 1497–513.
<https://doi.org/10.5194/bg-15-1497-2018>.

ter Braak, Cajo J. F., and Jasper A. Vrugt. 2008. “Differential
Evolution Markov Chain with Snooker Updater and Fewer Chains.”
*Statistics and Computing* 18 (4): 435–46.
<https://doi.org/10.1007/s11222-008-9104-9>.
