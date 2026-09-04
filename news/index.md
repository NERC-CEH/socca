# Changelog

## socca 0.6.4

- Fixed a real bug in the Shiny app’s object-building wizard: step 4
  (units) crashed with `could not find function "get_unit_choices"` -
  reported by David.
  [`get_unit_choices()`](https://nerc-ceh.github.io/socca/reference/get_unit_choices.md),
  [`convert_to_canonical()`](https://nerc-ceh.github.io/socca/reference/convert_to_canonical.md)
  and
  [`derive_missing_obs_col()`](https://nerc-ceh.github.io/socca/reference/derive_missing_obs_col.md)
  (`R/shiny_app_utils.R`) are internal, unexported package functions,
  called bare (unqualified) from
  `inst/shinyApp/socca_app/mod_build_socca.R` instead of namespace-
  qualified with `socca:::`, the way this file already correctly
  qualifies its other internal-function calls (`socca:::u_levels`,
  `socca:::build_dt_landuse()`).
  [`library(socca)`](https://nerc-ceh.github.io/socca/) only attaches
  exported functions, so this only broke for the actual
  installed-package app a real user runs - every automated check of this
  app so far had used `devtools::load_all()`, which makes internal
  functions callable bare too, silently masking exactly this class of
  bug. Re-verified this fix specifically under
  [`library(socca)`](https://nerc-ceh.github.io/socca/) (not
  `load_all()`) to close that gap, not just under the same testing
  method that missed it originally.

## socca 0.6.3

- [`make_loglik()`](https://nerc-ceh.github.io/socca/reference/make_loglik.md)/[`make_loglik_dSu()`](https://nerc-ceh.github.io/socca/reference/make_loglik_dSu.md)
  now resolve their [`match()`](https://rdrr.io/r/base/match.html) calls
  once, when the closure is built, instead of once per MCMC likelihood
  call - every [`match()`](https://rdrr.io/r/base/match.html) in both
  functions was matching against arguments fixed for the closure’s whole
  lifetime (parameter names, observation years/survey ids, the land-use
  table), never anything that changes between calls, so nothing about
  the actual likelihood computation changes here. Done for readability,
  rather than speed: benchmarked first (`microbenchmark`) and found no
  measurable performance difference either way -
  [`match()`](https://rdrr.io/r/base/match.html) against vectors this
  small was actually negligible next to the rest of each call’s
  floating-point work.

## socca 0.6.2

- Added two short reference vignettes:
  - “How soil carbon responds to land-use change”
    (`vignettes/luc-soil-carbon-model.qmd`) - the science behind
    [`estimate_carbon_stock_change()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock_change.md)
    in plain terms, with no code and no measurement detail: what
    “equilibrium” means, why stock moves toward it exponentially rather
    than jumping, why the very first recorded period is held flat, and
    the model’s main simplifying assumptions. Cross-linked from
    [`vignette("dSu-model-reference")`](https://nerc-ceh.github.io/socca/articles/dSu-model-reference.md)
    as the plain-language introduction to read first.
  - “Notation and units” (`vignettes/notation-and-units.qmd`) - a single
    glossary of the symbols, code names, and SI units used throughout
    socca’s data and model (`z`, `rho_fe`, `f_obs`, `S`, `beta`,
    `gamma`, `psi`, `k`, and more), for the other vignettes to link back
    to instead of re-explaining notation each time.
- **Corrected `dt_obs$z`’s documented meaning**:
  [`new_socca()`](https://nerc-ceh.github.io/socca/reference/new_socca.md)’s
  own roxygen (and everything that copied its wording -
  [`vignette("using-the-shiny-app")`](https://nerc-ceh.github.io/socca/articles/using-the-shiny-app.md)’s
  column-mapping step, and the new “Notation and units” vignette above)
  said `z` was “depth at bottom of interval” - it’s actually each
  interval’s *midpoint* depth, which is what the depth-decay model this
  package fits is actually defined in terms of. A core section can
  equally well be recorded as an upper/lower depth pair instead;
  converting that to midpoint + thickness (`d`) at ingestion time is not
  yet handled by the Shiny app’s wizard (still midpoint-only) - a
  deferred follow-up, not done here. No computed results are affected by
  this fix - it corrects what the documentation claimed `z` meant, not
  any calculation.

## socca 0.6.1

- Added a new vignette, “Using the socca Shiny app”
  (`vignettes/using-the-shiny-app.qmd`), a step-by-step user guide to
  the app added in 0.6.0 - the wizard’s seven steps and the Estimate
  tab, written for someone using the app itself rather than reading its
  code. A companion to
  [`vignette("building-a-socca-object")`](https://nerc-ceh.github.io/socca/articles/building-a-socca-object.md),
  which covers the same raw-data-to-estimate route in R code directly.

## socca 0.6.0

- **Added a Shiny app**, shipped with the package and launched via the
  new exported
  [`run_socca_app()`](https://nerc-ceh.github.io/socca/reference/run_socca_app.md)
  (`inst/shinyApp/socca_app/`, following the same
  [`system.file()`](https://rdrr.io/r/base/system.file.html) +
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html) pattern
  as the sibling package `metamet`’s own shipped app). A standalone,
  single-session tool - no login, no persistent shared database, nothing
  kept between sessions except what’s explicitly downloaded:
  - A 7-step wizard (`mod_build_socca.R`) walks from a raw, flat survey
    file (or the bundled `dt_soilc_examples`, or an existing `socca`
    object) through column mapping, land-use-vocabulary mapping, unit
    conversion (ported from `soccatoa_app`’s real unit-conversion
    logic - see the new internal `R/shiny_app_utils.R`), site/land-use
    scope selection, and an optional land-use history, to a single
    [`socca()`](https://nerc-ceh.github.io/socca/reference/socca.md)
    call.
  - An estimate tab (`mod_estimate.R`) configures and runs either
    [`estimate_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock.md)
    or (when a land-use history is available)
    [`estimate_carbon_stock_change()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock_change.md),
    and displays
    [`print()`](https://rdrr.io/r/base/print.html)/[`summary()`](https://rdrr.io/r/base/summary.html)/
    all four `plot(type = )` views, each downloadable, plus the fit
    object, posterior draws, and a plain-text summary.
  - Replaces the placeholder model functions `soccatoa_app` had reserved
    for this purpose -
    [`estimate_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock.md)/
    [`estimate_carbon_stock_change()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock_change.md)
    are the real, already-validated functions, not the dummy GAM-based
    placeholder that app shipped with.
  - A depth-profile plot for the change model can only be shown for a
    year that was actually surveyed (it needs that year’s own fitted
    `beta_t*` parameter) - `t1`/`t2` are reporting years and need not be
    real survey years at all, so the app only offers whichever of the
    two actually was one, rather than erroring.
  - The change model’s posterior-parameter choice defaults to `dS`
    (there’s no single `S` for a change fit - only `S_from`/`S_to`/`dS`
    plus per-land-use equilibrium stocks); the single-survey model
    defaults to `S`.
  - New `Suggests`: `shiny`, `shinydashboard`, `shinyjs`,
    `shinycssloaders`, `units`.

## socca 0.5.0

- **All reference data (`data-raw/dt_soilc.rds`) has been through a
  data-hygiene pass**, producing `data-raw/dt_soilc_clean.rds`
  (`data-raw/clean_dt_soilc.R`), now the source for every bundled
  dataset and derived quantity:
  - Removed 110 byte-for-byte duplicate rows (all Countryside Survey)
    and resolved 8 `core_id` key collisions (all RAC) where two
    different depth profiles shared one identifier.
  - The raw `survey` column is renamed to `study` (matching `dt_site`’s
    own column name), removing a naming collision with `socca`’s own
    `survey_id` concept and the manual rename every consumer previously
    had to do.
  - `site_id`/`loc_id` are now globally unique (prefixed by `study`,
    then by the parent site) - previously, 286 `site_id`s collided
    between Bradley (which reuses small sequential integers as its own
    zone IDs) and unrelated surveys that independently assigned the same
    numbers, and 67 `loc_id`s appeared under more than one `site_id`. A
    new `group_id` column (`site_id` + `u`) identifies every distinct
    (site, land use) combination, spanning as many `loc_id`s as share
    that land use within the site - e.g. E. Drayton’s three separate
    “woods” locations all share one `group_id`, so they can be analysed
    together rather than one `loc_id` at a time. Every “\_id” column
    also has any non-alphanumeric character (spaces, parentheses,
    slashes - e.g. study “Easter Bush”, site_id “E. Drayton”, road-name
    site labels like “A452 (M42)”) replaced with an underscore, since
    these are otherwise bad practice in an identifier.
  - A new `core_type` column (`"core"`/`"zone_composite"`) flags
    Bradley’s rows as the zone-composite estimates they are, rather than
    leaving them indistinguishable from individual soil-core
    measurements.
  - `""` values in `region`/`land_use_sub` are now `NA`; `land_use_sub`
    casing is normalised; `s_fei`/`S_fez`/`S_cz` are recomputed post-fix
    (previously inconsistent for Bradley, and never computed at all for
    Ward despite `rho_fe` being present).
  - **Consequence: `dt_prior_stats_dSu` shifts slightly** (`mean_logS`
    moves ~1-2% for every land use; `rough`/`pooled` lose exactly the
    110 deduped rows) - re-derived from the cleaned data via
    `data-raw/fit_priors_dSu.R`, same method as v0.4.0. `soc_EB` is
    otherwise unchanged in substance (same 2,197 observations/375 cores;
    3 rows gain a previously-inexplicably-missing `s_fei`/`s_ci` value).
    `dt_soilc_examples` and
    [`vignette("building-a-socca-object")`](https://nerc-ceh.github.io/socca/articles/building-a-socca-object.md)
    are updated for the new IDs (e.g. `"GREEN"` -\> `"ELUM_GREEN"`) -
    and Chimney Meadows’ worked example no longer needs a `this_survey`
    disambiguation argument, since short site codes no longer collide
    across studies now that `site_id` is already study-qualified. The
    vignette’s E. Drayton example now fits `group_id`’s three separate
    real “woods” locations *together* (27 observations, 9 cores) rather
    than picking just one of them (9 observations, 3 cores) and
    discarding the rest - the whole reason `group_id` exists.
  - `tests/testthat/fixtures/dt_soilc.rds` regenerated from the cleaned
    data; the original `data-raw/dt_soilc.rds` is unchanged and kept
    alongside as the raw, pre-cleaning provenance record.

## socca 0.4.1

- Added a new vignette, “Building a socca object from raw data”
  (`vignettes/building-a-socca-object.qmd`), showing how a `socca`
  object actually gets built from a flat, one-row-per-depth-interval
  reference table - splitting it into the `dt_obs`/`dt_core`/`dt_site`
  shape [`socca()`](https://nerc-ceh.github.io/socca/reference/socca.md)
  expects, then calling
  [`estimate_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock.md) -
  worked across four real sites (Chimney Meadows, GREEN, E. Drayton,
  Aber) chosen to go from the simplest possible case to real structural
  messiness (a `site_id` spanning several sampling locations with
  different land uses), every example kept single-land-use throughout.
- Added `dt_soilc_examples`, a new bundled dataset (four real sites’
  worth of raw rows from `data-raw/dt_soilc.rds`, itself not bundled) so
  the new vignette’s raw-data examples work both under
  `devtools::check()` and for an end user after
  [`library(socca)`](https://nerc-ceh.github.io/socca/) -
  `data-raw/dt_soilc.rds` isn’t reachable at vignette-build time (see
  `data-raw/dt_soilc_examples.R`).

## socca 0.4.0

- **`dt_prior_stats_dSu`’s stock (`log(S)`) statistics are now derived
  from a hierarchical mixed model**
  (`lme4::lmer(log(rho_c) ~ z * u + (z | site_id/loc_id))`) fit across
  all pooled raw depth observations at once, rather than per-core OLS
  regressions pooled and re-fit with `fitdistrplus::fitdist()`. This
  mirrors the method (not the code, and not the stock-integration
  convention) of Levy et al. 2024e’s own analysis repo - the paper this
  depth-profile model comes from - properly accounting for site-to-site
  and location-to-location variability as explicit variance components
  rather than folding everything into per-core point estimates.
  `mean_logS`/`sd_logS` now represent a *new* site’s predictive spread
  for that land use, not the fitted curve’s own (much tighter)
  precision. The random-effects variance structure is shared across land
  uses (matching the source model), so `sd_logS` comes out closely
  similar across land uses now, unlike the old
  independently-fit-per-land-use spreads. `beta` stays pooled, unchanged
  in scope.
- This changes the actual bundled prior values, not just their
  derivation - notably, the relative ranking of land uses by estimated
  stock changes (previously grass/rough far ahead of woods/crops; now
  woods/rough ahead of grass, with crops lowest, matching general
  ecological expectation better) and lines up well with the source
  paper’s own published Figure 3. Every default-prior fit’s results are
  affected - `soc_EB`-based vignette results updated accordingly.
- `dt_prior_stats_dSu`’s `logS_by_u` bookkeeping columns
  `n_cores_used`/`min_depths_used` (specific to the old per-core-depth-
  threshold method) are replaced with `n_rows_used`/`n_groups_used`
  (distinct `site_id`:`loc_id` combinations).

## socca 0.3.4

- Fixed `data-raw/fit_priors_dSu.R`’s reference-dataset filter
  (`dt[site_id != "EB" & year != 2023]`): the `& year != 2023` clause
  was meant to additionally exclude Easter Bush’s own 2023 survey, but
  `site_id != "EB"` already removes every EB row - its only real effect
  was silently dropping the entire 10,793-row Bradley survey (41% of the
  whole reference dataset), since Bradley’s `year` is `NA` for every row
  and `NA != 2023` is `NA`, which `data.table` treats as “exclude” when
  filtering. The bundled `dt_prior_stats_dSu` was derived from ~13,391
  of the ~24,184 available non-EB rows.
- Consequence of the above: `"rough"` land use previously had no fitted
  row of its own in `dt_prior_stats_dSu$logS_by_u` at all (Countryside
  Survey’s rough sites are single-depth per core, so alone they can’t
  support a fit) - every rough-land-use prior silently fell back to the
  pooled statistics, with no error or warning. It now gets a real,
  dedicated row (`n_cores_used = 1317`).
  `woods`/`crops`/`grass`/`pooled` and the pooled `beta` prior are
  numerically unchanged by this fix.

## socca 0.3.3

- [`make_loglik()`](https://nerc-ceh.github.io/socca/reference/make_loglik.md)
  (single-survey model) no longer
  [`data.table::copy()`](https://rdrr.io/pkg/data.table/man/copy.html)s
  its observations on every MCMC likelihood call - it now reads them
  into plain vectors instead of mutating a copy via `:=`, matching
  [`make_loglik_dSu()`](https://nerc-ceh.github.io/socca/reference/make_loglik_dSu.md)’s
  existing style. About 11x faster per iteration, and removes a latent
  correctness risk: the copy existed because `:=` mutates in place,
  which would have raced under parallel likelihood evaluation
  (`BayesianTools` currently always runs with `parallel = FALSE`, but
  nothing enforced that going forward).

## socca 0.3.2

- Added the remaining two vignettes, completing the three-vignette
  migration from `soccatoa_stats`: “Estimating carbon stock at a single
  point in time” (`vignettes/estimating-carbon-stock.qmd`) and
  “Estimating change in soil organic carbon stock”
  (`vignettes/estimating-change.qmd`), both rewritten against the
  current public API rather than the old `.GlobalEnv`-dependent free
  functions they originally documented.
- Corrected `dSu-model-reference.qmd`: `soc_EB`’s land-use transition
  (grass to cropland in 2010) is a synthetic history overlaid on real
  soil-core observations for the change model to demonstrate on - the
  site was actually grassland throughout. The vignette previously
  overstated this as the site’s “real land-use history” in three places.
- The pkgdown site now deploys via GitHub Actions
  (`.github/workflows/pkgdown.yaml`) rather than requiring a manual
  `docs/` commit, so it can’t silently drift out of sync with source.

## socca 0.3.1

- Added the package’s first vignette, “The dSu model: code reference”
  (`vignettes/dSu-model-reference.qmd`), migrated from
  `soccatoa_stats`’s `dSu_model_reference.qmd` and rewritten against the
  current public API (built via Quarto - `VignetteBuilder: quarto`).
- Fixed `print.socca_fit()` for change-model fits: it referenced a stale
  `v_year_survey` settings field that no longer exists (renamed to
  `v_year`/`v_survey_id`), so it always silently printed “0 survey(s)
  fitted jointly” regardless of the real count.

## socca 0.3.0

- Migrated the stabilised carbon-stock/change estimation functions from
  `soccatoa_stats` into the package:
  [`estimate_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock.md),
  [`estimate_baseline_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_baseline_carbon_stock.md),
  [`estimate_carbon_stock_change()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock_change.md),
  [`get_priors()`](https://nerc-ceh.github.io/socca/reference/get_priors.md)/[`get_priors_dSu()`](https://nerc-ceh.github.io/socca/reference/get_priors_dSu.md),
  and the `socca_fit` result object
  ([`print()`](https://rdrr.io/r/base/print.html)/[`summary()`](https://rdrr.io/r/base/summary.html)/[`plot()`](https://rdrr.io/r/graphics/plot.default.html),
  with lazy `type = "trace"/"posterior"/"trajectory"/"depth"` plotting).
  Log-likelihoods are now built via factory closures
  ([`make_loglik()`](https://nerc-ceh.github.io/socca/reference/make_loglik.md)/[`make_loglik_dSu()`](https://nerc-ceh.github.io/socca/reference/make_loglik_dSu.md))
  that capture their data explicitly, replacing the old reliance on
  `.GlobalEnv`. MCMC caching is controlled by a single `cache_file`
  parameter (replacing `save_file`/`reread`/`label`).
- `dt_core` gains an optional `survey_id` column, identifying a single
  sampling occasion independently of `year` - needed when a site has
  more than one survey in the same year (e.g. a repeatability comparison
  between two methods). If absent, it’s derived as `as.character(year)`,
  so existing single-survey-per-year data is unaffected. `dt_methods` is
  now keyed by `survey_id` rather than `year`.
- [`estimate_carbon_stock_change()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock_change.md)
  gains a `use_years` parameter, decoupling which years’ data inform the
  fit from which two years (`t1`/`t2`) to report the change between. By
  default, every survey year within `dt_landuse`’s coverage is used
  (others are excluded with a
  [`message()`](https://rdrr.io/r/base/message.html)); `t1`/`t2` no
  longer need to be exact survey years, since `S` is always read off the
  fitted trajectory.
- In the change model, `beta` (and the underlying stock trajectory)
  stays indexed by year and shared across any surveys that fall in the
  same year; `gamma` (systematic measurement bias) is now indexed by
  `survey_id`, so independent surveys of the same year get independent
  biases that can partially cancel in the inferred stock change.
  [`get_priors()`](https://nerc-ceh.github.io/socca/reference/get_priors.md),
  [`make_loglik()`](https://nerc-ceh.github.io/socca/reference/make_loglik.md),
  and
  [`estimate_carbon_stock()`](https://nerc-ceh.github.io/socca/reference/estimate_carbon_stock.md)
  are unaffected by this - they continue to estimate stock from a single
  survey at a single point in time.

## socca 0.2.0

- **Breaking**: a `socca` object now represents a single site, not a
  multi-site dataset. `site_id` is dropped from `dt_core`/`dt_landuse`/
  `dt_methods` (it’s implied by the object); `dt_site` must have exactly
  one row.
- `dt_core$u` (and `dt_landuse$u`) is now a factor over a fixed
  canonical vocabulary (`woods`/`crops`/`grass`/`rough`), validated at
  construction.
- `dt_landuse` is now built from a sparse change-point input (`year`,
  `u`) and stored at annual resolution, with a new `i_u` column
  (chronological order of first appearance of each `u` value at this
  site) - it no longer stores the sparse `name_u` form separately.

## socca 0.1.0

- Initial release: the `socca` data object
  ([`socca()`](https://nerc-ceh.github.io/socca/reference/socca.md)/[`new_socca()`](https://nerc-ceh.github.io/socca/reference/new_socca.md)),
  holding soil organic carbon stock observations and metadata across
  five tables (`dt_obs`, `dt_core`, `dt_site`, `dt_landuse`,
  `dt_methods`), with referential-integrity validation and
  [`print()`](https://rdrr.io/r/base/print.html)/[`summary()`](https://rdrr.io/r/base/summary.html)
  methods.
