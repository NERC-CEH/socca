# Estimating carbon stock at a single point in time

``` r

library(socca)
library(data.table)
library(ggplot2)
library(latex2exp)
set.seed(586)
```

## Purpose of this page

This page explains the single-survey model behind
[`estimate_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock.md)
— how soil carbon stock is estimated from a depth profile of
measurements at one point in time — and works through a real example.
For the multi-survey model that estimates *change* in stock between
surveys, see
[`vignette("estimating-change")`](https://nerc-ceh.github.io/socca/articles/estimating-change.md),
which builds directly on this one.

## Background

Soil carbon stock isn’t measured directly. A soil core is divided into
depth intervals, each weighed to give a bulk density of fine earth
($`\rho_\mathrm{fe}`$), and the organic carbon fraction $`f`$ of a small
sub-sample is determined separately (by loss-on-ignition or elemental
analysis). The product gives the carbon density
$`\rho = \rho_\mathrm{fe} f`$, and integrating $`\rho`$ down to some
depth $`z_1`$ gives the areal carbon stock $`S`$ — the quantity of
interest, but never itself directly observed.

Measurements of $`f`$ are also prone to real, substantial systematic
error: Even et al. ([2025](#ref-Even2025)) found carbon-fraction
estimates for the same soils varying by around 19% (relative sd) between
different commercial labs, from differences in sample processing and
analytical method alone - not random noise, but a fixed bias specific to
whichever lab or method processed a given survey’s samples. `socca`’s
model represents this explicitly (`gamma`, below), rather than folding
it into ordinary measurement noise.

## Model framework

Levy et al. ([2024](#ref-Levy2024e)) show that carbon density declines
approximately exponentially with depth, giving a linear model in log
space:

``` math
\log(\rho_z) = \log(\rho_{z0}) + \beta z
 \qquad(1)
```

where $`\rho_{z0}`$ is the notional carbon density at the surface and
$`\beta`$ (negative) is the rate of decline with depth. $`z`$ here is
each interval’s *midpoint* depth, not its upper or lower edge - a core
section might equally well be recorded as an upper/lower depth pair, but
this model is defined in terms of the midpoint (with the section’s
thickness $`d`$ carried alongside it, rather than derived from the two
edges).

``` r

l_p <- plot_rho_by_z()
l_p$p_rho
l_p$p_f
```

![](estimating-carbon-stock_files/figure-html/fig-fcdepth-1.png)

Figure 1: Depth profile of carbon density - stock S is the area under
the curve.

![](estimating-carbon-stock_files/figure-html/fig-fcdepth-2.png)

Figure 2: The corresponding depth profile of carbon fraction, given a
measured bulk-density profile.

The relationship between $`S`$ and the line’s intercept isn’t a direct
read-off, since the integral in log-space depends on the curvature
$`\beta`$:

``` math
\log(\rho_{z0}) = \log\left(\frac{S \beta}{e^{\beta z_1} - 1}\right)
 \qquad(2)
```

Given $`S`$ and $`\beta`$, [Equation 1](#eq-depthmodel) predicts
$`\rho_z`$ at any depth, and dividing by the measured fine-earth bulk
density $`\rho_{\mathrm{fe},z}`$ predicts the carbon fraction actually
measured, $`f_z = \rho_z / \rho_{\mathrm{fe},z}`$. So a Markov chain
Monte Carlo sampler can propose values of $`S`$ and $`\beta`$, predict
$`f_z`$ at every depth a core was measured, and compare against what was
actually observed.

## The likelihood

The observed carbon fraction deviates from the true value in two
distinct ways:

``` math
f^\mathrm{obs} = f + \gamma f + \epsilon
 \qquad(3)
```

$`\epsilon \sim N(0, \sigma)`$ is ordinary random measurement noise;
$`\gamma \sim N(0, \psi)`$ is a *systematic* fractional bias, fixed for
every sample within one survey but varying between surveys (different
labs, methods, years) - this is what Even et al.’s finding above
informs. `gamma` is fit jointly with $`S`$ and $`\beta`$ as a genuine
parameter with prior $`N(0, \psi)`$, not resampled inside the
likelihood.

Fitting works by repeatedly proposing values of $`S`$, $`\beta`$ and
$`\gamma`$, predicting the carbon fraction $`f_z`$ at every depth a core
was measured (from
[Equation 1](#eq-depthmodel)–[Equation 3](#eq-obserror)), and scoring
how well that prediction matches what was actually observed.
[`make_loglik()`](https://nerc-ceh.github.io/socca/reference/make_loglik.md)
sets this up: you give it one survey’s observations and settings
($`z_1`$, $`\sigma`$) once, and it hands back a ready-made scoring
function that already has that survey’s data built into it - so from
then on, fitting only ever has to supply the proposed parameter values.
That scoring function is what’s shown below; it’s what `BayesianTools`
calls, over and over, at every proposed parameter value during fitting:

``` r

function(v_theta) {
  log_S <- v_theta[match("log_S", v_names_p)]
  beta <- v_theta[match("beta", v_names_p)]
  gamma <- v_theta[match("gamma", v_names_p)]
  S <- exp(log_S)
  log_rho_z0 <- log((S * beta) / (exp(beta * z1) - 1))

  rho <- exp(log_rho_z0 + beta * dt$z)
  f_pred <- rho / dt$rho_fe
  f_pred <- f_pred + gamma * f_pred # the systematic bias, gamma

  prob <- stats::dnorm(dt$f_obs, mean = f_pred, sd = sigma, log = TRUE)
  sum(prob) # the log-likelihood BayesianTools actually uses
}
```

## Prior distributions

$`S`$’s prior is land-use-specific, looked up from statistics
pre-computed once (`data-raw/fit_priors_dSu.R`) from the depth-profile
dataset of Levy et al. ([2024](#ref-Levy2024e)), rather than fit at the
point of use; $`\beta`$’s prior is pooled across all land uses.
[`get_priors()`](https://nerc-ceh.github.io/socca/reference/get_priors.md)
does this lookup -
[`get_priors_dSu()`](https://nerc-ceh.github.io/socca/reference/get_priors_dSu.md)
(the change model) shares the same underlying lookup, so the two models’
stock priors can’t silently drift apart.

``` r

prior <- get_priors(u = "grass", psi = 0.1)
plot_priors(prior)
```

![](estimating-carbon-stock_files/figure-html/priors-demo-1.png)

Prior distributions for S, beta and gamma, for a grassland survey.

## A worked example: Easter Bush, 2011

`soc_EB`’s 2011 survey - real depth-profile observations from an
improved grassland site. Fitting uses the `BayesianTools` package
([Hartig et al. 2017](#ref-Hartig2017)) and the DREAM sampler ([ter
Braak and Vrugt 2008](#ref-terBraak2008)):

``` r

fit <- estimate_carbon_stock(soc_EB, t = 2011, psi = 0, n_iter = 12000)
print(fit)
```

    <socca_fit> object - Easter Bush
    model: single-survey, year 2011
    psi = 0 , prior_type = u-specific
    11703 posterior draws, rhat:
    Potential scale reduction factors:

          Point est. Upper C.I.
    par 1       1.01       1.03
    par 2       1.01       1.04
    par 3       1.02       1.06

    Multivariate psrf

    1.03

``` r

summary(fit)
```

    Summary of <socca_fit> object - Easter Bush
    ---------------------------------
    S at year 2011 :
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
      10.19   12.65   12.72   12.70   12.77   13.26 

``` r

plot(fit, type = "posterior")
```

![](estimating-carbon-stock_files/figure-html/worked-example-posterior-1.png)

Posterior and prior distribution of the estimated carbon stock S, psi =
0.

``` r

plot(fit, type = "depth")
```

![](estimating-carbon-stock_files/figure-html/worked-example-depth-1.png)

Sampled fitted lines against the observed depth profile.

## Sensitivity to psi

$`\psi`$ represents the systematic measurement bias discussed above -
assumed zero so far. The values swept here, 0, 0.1, 0.19 and 0.38, span
zero up to (and beyond) the roughly 19% relative inter-lab variability
Even et al. ([2025](#ref-Even2025)) found:

``` r

v_psi <- c(0, 0.1, 0.19, 0.38)
l_fits <- list(`0` = fit) # reuse the psi = 0 fit above
for (p in v_psi[-1]) {
  l_fits[[as.character(p)]] <- estimate_carbon_stock(
    soc_EB,
    t = 2011,
    psi = p,
    n_iter = 60000
  )
}

dt_sigma_S_psi <- data.table(psi = v_psi, sigma_S_frac = NA_real_)
for (p in v_psi) {
  v_S <- exp(l_fits[[as.character(p)]]$dt_mcmc$log_S)
  dt_sigma_S_psi[psi == p, sigma_S_frac := sd(v_S) / mean(v_S)]
}
dt_sigma_S_psi[] # `:=` inside the loop above suppresses the next auto-print
```

    Index: <psi>
         psi sigma_S_frac
       <num>        <num>
    1:  0.00   0.01176497
    2:  0.10   0.13160044
    3:  0.19   0.20018522
    4:  0.38   0.53276768

``` r

p <- ggplot(dt_sigma_S_psi, aes(psi, sigma_S_frac))
p <- p + geom_point() + geom_line()
p <- p + xlab(TeX("$\\psi$", italic = TRUE)) + ylab(TeX("$\\sigma_S / S$", italic = TRUE))
p
```

![](estimating-carbon-stock_files/figure-html/fig-psieffect-1.png)

Figure 3: Effect of the systematic uncertainty psi on the relative
uncertainty in the estimated carbon stock.

The relative uncertainty in $`S`$ grows substantially as $`\psi`$
increases from 0. Pinning down the exact shape of that growth is harder
than it looks: $`\sigma_S/S`$ is itself a statistic estimated from a
finite posterior sample, and at the largest $`\psi`$ swept here the
posterior is wide enough (spanning a real stock difference and a large
assumed bias, which the depth data alone can’t tell apart - see below)
that this quick sweep’s own MCMC noise can rival the differences between
neighbouring $`\psi`$ values, even at tens of thousands of iterations.
Treat the figure as showing the real, substantial *scale* of the effect
rather than a precisely-shaped curve.

The headline point doesn’t depend on that shape: a single survey’s own
depth data can’t distinguish a real stock difference from a systematic
processing bias, so whatever $`\psi`$ is assumed, most of that
uncertainty propagates into $`S`$. This is exactly the motivation for
the change model’s `survey_id`-indexed `gamma`: two *independent*
surveys’ biases can partially cancel in an estimated *change*, even
though neither survey can resolve its own bias alone.

## References

Even, Rebecca J., Megan B. Machmuller, Jocelyn M. Lavallee, Tamara J.
Zelikova, and M. Francesca Cotrufo. 2025. “Large Errors in Soil Carbon
Measurements Attributed to Inconsistent Sample Processing.” *SOIL* 11
(1): 17–34. <https://doi.org/10.5194/soil-11-17-2025>.

Hartig, Florian, Francesco Minunno, and Stefan Paul. 2017.
*BayesianTools: General-Purpose MCMC and SMC Samplers and Tools for
Bayesian Statistics*.

Levy, Peter, Laura Bentley, Peter Danks, et al. 2024. “The Effects of
Land Use on Soil Carbon Stocks in the UK.” *Biogeosciences* 21 (19):
4301–15. <https://doi.org/10.5194/bg-21-4301-2024>.

ter Braak, Cajo J. F., and Jasper A. Vrugt. 2008. “Differential
Evolution Markov Chain with Snooker Updater and Fewer Chains.”
*Statistics and Computing* 18 (4): 435–46.
<https://doi.org/10.1007/s11222-008-9104-9>.
