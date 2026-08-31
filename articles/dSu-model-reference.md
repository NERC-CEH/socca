# The dSu model: code reference

``` r

library(socca)
library(data.table)
library(ggplot2)
library(latex2exp)
set.seed(586)
```

## Purpose of this page

This page documents the model behind
[`estimate_carbon_stock_change()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock_change.md)
— its logic, terminology, and naming conventions — as a standalone
reference, independent of any one dataset or analysis. It’s deliberately
more technical than a getting-started guide: think of it as model
documentation, not a tutorial. For a plain-language introduction to the
underlying science first, with no code, see
[`vignette("luc-soil-carbon-model")`](https://nerc-ceh.github.io/socca/articles/luc-soil-carbon-model.md);
for the full symbol/unit glossary used here, see
[`vignette("notation-and-units")`](https://nerc-ceh.github.io/socca/articles/notation-and-units.md).

The “dSu” name refers to the model’s role: estimating **d**elta-**S**
(the *change* in soil carbon stock) as a function of land-**u**se
history. It handles any number of land-use categories and any number of
surveys, including more than one survey in the same year.

## The model in one paragraph

Soil carbon stock at a site moves exponentially toward a
land-use-specific equilibrium after a change in land use, following the
model of land-use change used in the UK greenhouse-gas inventory ([Levy
et al. 2018](#ref-Levy2018)). Given an annual land-use history, the
site’s history is broken into **segments** — maximal contiguous runs of
years under the same land-use category — and the stock trajectory is
reconstructed one segment at a time: each segment’s stock moves from
wherever it started (“entry”) toward that land use’s equilibrium, at a
rate governed by a single rate constant. The very first segment is
different from every later one: there is no earlier segment to inherit
an entry value from, so its starting stock is instead a free,
directly-estimated parameter, informed by (but not fixed to) the initial
land use’s equilibrium as a prior. Everything the model estimates is fit
jointly, via Bayesian MCMC, against real depth-profile carbon
measurements from one or more surveys.

## Notation and naming conventions

| Math | Code | Meaning |
|----|----|----|
| $`u`$ | `u` (column in `dt_core`/`dt_landuse`) | Canonical land-use category: a factor over `woods`/`crops`/`grass`/`rough`, validated at construction. |
| — | `i_u` (column in `dt_landuse`) | Chronological first-appearance index at this site, $`1, \dots, n_u`$ — $`i_u=1`$ is whichever land use came first *at this site*, not an alphabetical or fixed ordering. Indexes the equilibrium-stock parameters (`log_S_eq_u{i_u}`); a distinct concept from `u` itself. |
| “segment” | via [`get_u_segments()`](https://nerc-ceh.github.io/socca/reference/get_u_segments.md) / `rleid(i_u)` | A maximal contiguous run of years under the same `i_u`. A category that recurs later in the record (rare, but supported) produces two or more separate segments sharing the same `i_u`. |
| — | `year` (column in `dt_core`/`dt_landuse`) | The real calendar year. Indexes `S`/`beta` — shared across any surveys that happen to fall in the same year. |
| — | `survey_id` (column in `dt_core`) | A single sampling occasion, distinct from `year` — a site can have more than one survey in the same year (e.g. comparing two sampling or lab methods). Indexes `gamma`. Defaults to `as.character(year)` when not supplied, so a site with one survey per year needs no extra setup. |
| $`S_{t_1}`$ | `log_S_t1` (parameter) | Stock at the very first chronological year of `dt_landuse`. A **free parameter**, decoupled from any land use’s equilibrium — informed by a prior related to the initial land use’s typical equilibrium, but not forced equal to it. |
| $`S_u^{eq}`$ | `log_S_eq_u{j}` (parameter) | The genuine, reusable equilibrium stock for land-use category `i_u = j`. Used as the value *every* segment of that category moves toward over time, including a later recurrence of the same category. |
| $`k`$ | `k` (parameter) | Rate constant governing how quickly stock approaches equilibrium. A single value shared across all categories and segments. |
| $`\beta_\mathrm{year}`$ | `beta_t{year}` (parameter) | Depth-decay slope for a given year: $`\log`$ carbon density declines linearly with depth at this rate. Shared across any surveys sharing that year. |
| $`\gamma_\mathrm{survey}`$ | `gamma_s{survey_id}` (parameter) | Systematic (not random) fractional measurement bias for one survey: predicted carbon fraction is scaled by $`(1+\gamma)`$. A genuine, inferred parameter with prior $`N(0, \psi)`$, independent per `survey_id` — two surveys sharing a year can have different biases, which is the point: independent biases can partially cancel in the inferred change. |
| $`n_u`$, $`n_\mathrm{year}`$, $`n_\mathrm{survey}`$ | `n_u`, `n_year`, `n_survey` | Three independent counts. $`n_u`$: distinct land-use categories (a recurring category is still counted once). $`n_\mathrm{year}`$: distinct years being fitted (`beta` dimension). $`n_\mathrm{survey}`$: distinct `survey_id`s (`gamma` dimension) — may exceed $`n_\mathrm{year}`$ if any year has more than one survey. |

A full parameter vector therefore has $`n_u + 1`$ “stock” parameters,
$`n_\mathrm{year}`$ beta parameters, $`n_\mathrm{survey}`$ gamma
parameters, and $`k`$. Parameter names use the actual year/`survey_id`
label (sanitised with
[`make.names()`](https://rdrr.io/r/base/make.names.html)), not a
positional index, since `gamma` can genuinely outnumber `beta`. This is
built by the (internal)
[`get_v_names_p_dSu()`](https://nerc-ceh.github.io/socca/reference/get_v_names_p_dSu.md),
shown here directly to demonstrate the naming convention on a case where
a year has two surveys:

``` r

socca:::get_v_names_p_dSu(
  n_u = 2,
  v_year = c(2004, 2011),
  v_survey_id = c("2004", "2011a", "2011b")
)
```

    [1] "log_S_t1"     "log_S_eq_u1"  "log_S_eq_u2"  "beta_t2004"   "beta_t2011"
    [6] "gamma_s2004"  "gamma_s2011a" "gamma_s2011b" "k"           

## How stock moves toward equilibrium

Within a segment, stock moves toward that segment’s land-use equilibrium
as:

``` math
S(j) = S_u^{eq} - \left(S_u^{eq} - S_\mathrm{entry}\right) \exp(-kj)
 \qquad(1)
```

where $`j`$ is the number of years elapsed since the segment began and
$`S_\mathrm{entry}`$ is the stock at the moment the segment started. For
any segment after the first, $`S_\mathrm{entry}`$ is simply wherever the
*previous* segment’s trajectory had actually reached by the time of
transition — carried forward, not reset.

**The very first segment is an exception to
[Equation 1](#eq-stock-over-time), not an instance of it.** Its stock is
held flat at $`S_{t_1}`$ for the segment’s entire duration — it never
moves toward $`S_u^{eq}`$ at all, however many years the segment lasts.
With no information about what happened *before* the record starts,
there’s no valid elapsed time to apply the exponential-approach formula
within this segment. Only from the first land-use change onward does
[Equation 1](#eq-stock-over-time) actually apply.

This is implemented two ways internally, for two different purposes:
[`get_S_tu()`](https://nerc-ceh.github.io/socca/reference/get_S_tu.md)
computes one draw’s trajectory year-by-year (called inside the MCMC
likelihood, tens or hundreds of thousands of times per fit, so written
as a plain vector loop rather than a `data.table` pipeline);
[`get_S_tu_draws()`](https://nerc-ceh.github.io/socca/reference/get_S_tu_draws.md)
computes the same trajectory for *many* draws at once by exploiting
[Equation 1](#eq-stock-over-time)’s closed form within a segment,
looping over segments (few) rather than draws (many). The two agree
exactly, illustrated here on the bundled `soc_EB` example’s land-use
history (grass 2000–2009, cropland 2010–2020):

``` r

dt_landuse <- soc_EB$dt_landuse

log_S_t1 <- log(20) # baseline stock, free parameter
v_logS_eq_u <- log(c(22, 16)) # grass's, then crops's, genuine equilibrium
k <- 0.05

# single draw
dt_single <- socca:::get_S_tu(dt_landuse, log_S_t1, v_logS_eq_u, k)

# the same draw via the vectorised, closed-form path (n_draws = 1)
dt_draws <- socca:::get_S_tu_draws(
  dt_landuse,
  v_log_S_t1 = log_S_t1,
  m_logS_eq_u = matrix(v_logS_eq_u, nrow = 1),
  v_k = k
)

all.equal(dt_single$S, dt_draws$S) # equal to floating-point precision, not bit-identical - the two paths sum the same exponential decay in a different order
```

    [1] TRUE

![](dSu-model-reference_files/figure-html/plot-demo-1.png)

The demo trajectory at Easter Bush’s example land-use history: flat at
S_t1 during the first (grass) segment, then bending toward crops’
equilibrium after the 2010 transition.

## Function reference

### Public functions

In the order a typical analysis uses them:

- **`get_priors_dSu(v_u, n_year, n_survey, k, dt_prior_stats, prior_type, psi)`**
  — builds the joint prior
  ([`BayesianTools::createTruncatedNormalPrior()`](https://rdrr.io/pkg/BayesianTools/man/createTruncatedNormalPrior.html))
  for the full parameter vector. Stock (`log_S`) priors are
  land-use-specific by default (`prior_type = "u-specific"`), looked up
  from pre-computed statistics (`dt_prior_stats_dSu`, built once by
  `data-raw/fit_priors_dSu.R`) rather than fit live;
  `prior_type = "weakly-informative"` uses one pooled statistic for
  every stock parameter instead, for testing sensitivity to that choice.
  `beta`’s prior is always pooled, never land-use-specific. Every
  `gamma`’s prior is $`N(0, \psi)`$.
- **`plot_priors_dSu(prior, v_u, v_year, v_survey_id)`** — samples from
  a prior built by
  [`get_priors_dSu()`](https://nerc-ceh.github.io/socca/reference/get_priors_dSu.md)
  and plots one facet per parameter, each stock facet labelled by the
  land use that informed it.
- **`estimate_carbon_stock_change(soc, t1, t2, use_years, ...)`** — the
  main entry point. Fits the model via MCMC (using the `BayesianTools`
  package ([Hartig et al. 2017](#ref-Hartig2017)) and the DREAM sampler
  ([ter Braak and Vrugt 2008](#ref-terBraak2008))) and returns a
  `socca_fit` object. `use_years` (default `NULL`) controls which years’
  data inform the fit (see the worked example below); `t1`/`t2` say
  which two years to report the change between, and need not be exact
  survey years, since `S` is always read off the continuous
  reconstructed trajectory.
- **`plot(fit, type = , param = )`** — diagnostic views of a
  `socca_fit`: `"trace"` (raw MCMC trace), `"posterior"` (density of one
  named parameter), `"trajectory"` (the full reconstructed
  stock-over-time trajectory, prior vs. posterior, shaded by land use),
  `"depth"` (carbon density vs. depth at `t1`/`t2`, with sampled fitted
  lines).

A short demo of the priors alone, before fitting anything, for a
two-land-use site like `soc_EB`:

``` r

n_u <- max(soc_EB$dt_landuse$i_u)
# canonical u for i_u = 1..n_u, in chronological order
v_u <- soc_EB$dt_landuse$u[match(seq_len(n_u), soc_EB$dt_landuse$i_u)]
v_u
```

    [1] grass crops
    Levels: woods crops grass rough

``` r

prior <- get_priors_dSu(v_u = v_u, n_year = 2, n_survey = 2, psi = 0.1)
plot_priors_dSu(
  prior,
  v_u = v_u,
  v_year = c(2004, 2011),
  v_survey_id = c("2004", "2011")
)
```

![](dSu-model-reference_files/figure-html/priors-demo-1.png)

Prior distributions for the two-land-use Easter Bush setup,
land-use-specific stock priors.

### Internals

A few lower-level pieces are unexported (`@keywords internal`) — worth
knowing about, but not part of the package’s public interface:

- **[`get_S_tu()`](https://nerc-ceh.github.io/socca/reference/get_S_tu.md)**
  /
  **[`get_S_tu_draws()`](https://nerc-ceh.github.io/socca/reference/get_S_tu_draws.md)**
  — reconstruct the stock trajectory (see above): one draw at a time, or
  vectorised across many draws.
- **`make_loglik_dSu(dt, dt_landuse, z1, sigma, v_names_p, v_year, v_survey_id)`**
  — builds the scoring function
  [`BayesianTools::createBayesianSetup()`](https://rdrr.io/pkg/BayesianTools/man/createBayesianSetup.html)
  actually calls during fitting. You give it the real observations and
  settings once, and it hands back a ready-made function that already
  has that data built into it, so from then on fitting only ever has to
  supply the proposed parameter values. `beta` is looked up by `year`,
  `gamma` by `survey_id`.
- **[`get_u_segments()`](https://nerc-ceh.github.io/socca/reference/get_u_segments.md)**
  — collapses an annual `dt_landuse` into one row per contiguous
  land-use run; used for the shaded backgrounds in
  `plot(fit, type = "trajectory")`.
- **[`get_unsupported_stock_dSu()`](https://nerc-ceh.github.io/socca/reference/get_unsupported_stock_dSu.md)**
  — a diagnostic: which stock parameters have no directly-informing
  survey, given the real land-use segments and survey years. Not an
  error —
  [`estimate_carbon_stock_change()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock_change.md)
  runs it automatically and reports the result as a
  [`message()`](https://rdrr.io/r/base/message.html) and in
  `fit$settings$v_unsupported_stock` (see below).

## A worked example

Using the bundled `soc_EB` example: Easter Bush’s real soil-core
observations from surveys in 2004, 2011, 2012 and 2023, overlaid with a
synthetic land-use history (grass until 2010, then cropland) constructed
to give the change model a real transition to demonstrate on — the site
was actually grassland throughout (`soc_EB$dt_core$u` records this), so
treat the transition itself as illustrative, not a real event at this
site.

``` r

print(soc_EB)
```

    <socca> object - Easter Bush ( Easter_Bush_EB )
    2197 observations, 375 cores

    dt_obs:
         core_id     i     z     d   rho_fe     rho_c      f_obs     s_fei
          <char> <int> <num> <num>    <num>     <num>      <num>     <num>
    1: EB_2004_1     1 0.025  0.05 1073.563 53.200000 0.04955463  53.67813
    2: EB_2004_1     2 0.075  0.05 1199.894 48.130909 0.04011264  59.99469
    3: EB_2004_1     3 0.150  0.10 1409.913 32.032056 0.02271917 140.99131
    4: EB_2004_1     5 0.350  0.10 1385.740  6.294767 0.00454253 138.57403
    5: EB_2004_1     6 0.450  0.10 1296.686  5.668372 0.00437143 129.66861
    6: EB_2004_1     7 0.550  0.10 1459.335  7.247949 0.00496661 145.93353
           S_fez      s_ci      S_cz    z2
           <num>     <num>     <num> <num>
    1:  53.67813 2.6600000  2.660000  0.05
    2: 113.67282 2.4065455  5.066545  0.10
    3: 254.66414 3.2032056  8.269751  0.20
    4: 393.23816 0.6294767  8.899228  0.40
    5: 522.90677 0.5668372  9.466065  0.50
    6: 668.84030 0.7247950 10.190860  0.60

    dt_core:
           core_id  year           land_use     land_use_sub      u
            <char> <int>             <char>           <char> <fctr>
    1:   EB_2004_1  2004 improved grassland improved pasture  grass
    2:  EB_2004_10  2004 improved grassland improved pasture  grass
    3: EB_2004_100  2004 improved grassland improved pasture  grass
    4:  EB_2004_11  2004 improved grassland improved pasture  grass
    5:  EB_2004_12  2004 improved grassland improved pasture  grass
    6:  EB_2004_13  2004 improved grassland improved pasture  grass
                      loc_id survey_id
                      <char>    <char>
    1:   Easter_Bush_EB_EB_1      2004
    2:  Easter_Bush_EB_EB_10      2004
    3: Easter_Bush_EB_EB_100      2004
    4:  Easter_Bush_EB_EB_11      2004
    5:  Easter_Bush_EB_EB_12      2004
    6:  Easter_Bush_EB_EB_13      2004

    dt_site:
              site_id        site       study region      lon      lat
               <char>      <char>      <char> <char>    <num>    <num>
    1: Easter_Bush_EB Easter Bush Easter Bush     sc 324560.2 664046.6

    dt_landuse: 21 year(s)
    Key: <year>
        year      u   i_u
       <int> <fctr> <int>
    1:  2000  grass     1
    2:  2001  grass     1
    3:  2002  grass     1
    4:  2003  grass     1
    5:  2004  grass     1
    6:  2005  grass     1

    dt_methods: (not provided)

Fitting jointly against the 2004 and 2011 surveys, the two that bracket
the land-use change:

``` r

fit <- estimate_carbon_stock_change(
  soc_EB,
  t1 = 2004,
  t2 = 2011,
  use_years = c(2004, 2011),
  n_iter = 30000
)
print(fit)
```

    <socca_fit> object - Easter Bush
    model: change, 2004 -> 2011 ( 2 survey(s) fitted jointly )
    psi = 0 , prior_type = u-specific
    24003 posterior draws, rhat:
    Potential scale reduction factors:

          Point est. Upper C.I.
    par 1       1.01       1.03
    par 2       1.01       1.02
    par 3       1.02       1.07
    par 4       1.01       1.03
    par 5       1.03       1.09
    par 6       1.00       1.01
    par 7       1.01       1.03
    par 8       1.01       1.02

    Multivariate psrf

    1.03

``` r

fit$settings$v_unsupported_stock
```

    [1] "log_S_eq_u1"

`log_S_eq_u1` (grass’s genuine, reusable equilibrium) comes back
unsupported — not because anything is wrong, but because grass is only
ever the *first* segment here, so its stock at 2004 is informed via
`log_S_t1` (the free baseline parameter), never via `log_S_eq_u1`
directly. This is exactly the scenario the diagnostic exists to surface;
the parameter’s posterior will simply track its prior.

``` r

plot(fit, type = "trajectory")
```

![](dSu-model-reference_files/figure-html/worked-example-trajectory-1.png)

Prior and posterior stock trajectories, shaded by land use, with the two
reported years marked.

``` r

plot(fit, type = "posterior") # defaults to dS for a change-model fit
```

![](dSu-model-reference_files/figure-html/worked-example-change-1.png)

Posterior distribution of the estimated change in stock, 2004 to 2011.

``` r

summary(fit)
```

    Summary of <socca_fit> object - Easter Bush
    ---------------------------------
    S at year 2004 :
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
      12.64   12.85   12.90   12.90   12.94   13.09

    S at year 2011 :
       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
      12.57   12.73   12.77   12.77   12.82   13.01

    dS ( 2004 -> 2011 ):
        Min.  1st Qu.   Median     Mean  3rd Qu.     Max.
    -0.32693 -0.17703 -0.12711 -0.12443 -0.08292  0.20310 

### Default `use_years`: using every survey, not just `t1`/`t2`

By default (`use_years = NULL`), every survey year within `dt_landuse`’s
coverage is used to inform the fit, not just `t1`/`t2` — richer, and the
usual case. `soc_EB` has a fourth survey (2023) that falls outside
`dt_landuse`’s 2000–2020 coverage, so it’s excluded automatically, with
a message rather than an error:

``` r

fit_default <- estimate_carbon_stock_change(
  soc_EB,
  t1 = 2004,
  t2 = 2011,
  n_iter = 6000
)
```

    estimate_carbon_stock_change(): excluding survey year(s) outside `dt_landuse`'s coverage: 2023

    estimate_carbon_stock_change(): no survey directly informs log_S_eq_u1 given this land-use history - by design this is not an error; these parameters' posteriors will track their priors.

``` r

fit_default$settings$v_year
```

    [1] 2004 2011 2012

## Design notes

A few things about this model aren’t obvious from the code alone:

**Why $`S_{t_1}`$ is a free parameter, not assumed equal to any
equilibrium.** Forcing the first segment to start exactly at its land
use’s equilibrium would conflate two different things: the actual,
survey-informed stock during the first segment, and that land use’s
general, reusable equilibrium. A dedicated $`S_{t_1}`$ lets the land
use’s equilibrium enter only as prior information, not a hard constraint
— which is also why it’s fine for `log_S_eq_u1` to sometimes go
unsupported by data (see the worked example above): the scientific
target of interest is the equilibrium of whichever land use is
*current*, not the first land use’s own equilibrium.

**Why the first segment is held flat, not just started at a free
parameter.** It’s tempting to decouple $`S_{t_1}`$ from any equilibrium
but still apply the exponential-approach formula to every year after the
first, including years still inside the first segment. That silently
reintroduces the dependency the decoupling was meant to remove: any
survey landing later in the first segment (not just at its very first
year) would end up informing $`S_u^{eq}`$ through this year-by-year
pull. Holding the entire first segment flat avoids this.

**Why `gamma` is an inferred parameter, not resampled inside the
likelihood.** Representing systematic measurement bias by drawing a
fresh random value on every likelihood call is a poor fit for a sampler
that assumes a deterministic likelihood, and it injects gamma’s
uncertainty as noise rather than properly propagating it through the
joint posterior. `gamma_s{survey_id}` is instead a genuine entry in the
fitted parameter vector, with prior $`N(0, \psi)`$. Within a single
survey, $`S`$ and $`\gamma`$ are exactly confounded by that survey’s own
depth data alone — expected, not a bug; what resolves it is the
informative stock priors and the multi-survey trajectory (one $`k`$, few
equilibria tying surveys together), not any one survey’s likelihood in
isolation.

## Scope note: the single-timepoint model

[`get_priors()`](https://nerc-ceh.github.io/socca/reference/get_priors.md)/[`make_loglik()`](https://nerc-ceh.github.io/socca/reference/make_loglik.md)/[`estimate_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock.md)
(no `_dSu` suffix) implement an unrelated, simpler sibling model for a
single point in time, with its own flat, hardcoded parameter vector
(`log_S`, `beta`, `gamma`). It shares no code or naming convention with
the dSu model documented here, beyond one deliberately shared piece of
infrastructure:
[`get_logS_prior_stats()`](https://nerc-ceh.github.io/socca/reference/get_logS_prior_stats.md),
the per-land-use stock-prior lookup both
[`get_priors()`](https://nerc-ceh.github.io/socca/reference/get_priors.md)
and
[`get_priors_dSu()`](https://nerc-ceh.github.io/socca/reference/get_priors_dSu.md)
call, so the two models’ stock priors are pulled from the same table and
can’t silently drift apart.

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
