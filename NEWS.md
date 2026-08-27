# socca 0.3.3

* `make_loglik()` (single-survey model) no longer `data.table::copy()`s its
  observations on every MCMC likelihood call - it now reads them into
  plain vectors instead of mutating a copy via `:=`, matching
  `make_loglik_dSu()`'s existing style. About 11x faster per iteration,
  and removes a latent correctness risk: the copy existed because `:=`
  mutates in place, which would have raced under parallel likelihood
  evaluation (`BayesianTools` currently always runs with `parallel =
  FALSE`, but nothing enforced that going forward).

# socca 0.3.2

* Added the remaining two vignettes, completing the three-vignette
  migration from `soccatoa_stats`: "Estimating carbon stock at a single
  point in time" (`vignettes/estimating-carbon-stock.qmd`) and "Estimating
  change in soil organic carbon stock" (`vignettes/estimating-change.qmd`),
  both rewritten against the current public API rather than the old
  `.GlobalEnv`-dependent free functions they originally documented.
* Corrected `dSu-model-reference.qmd`: `soc_EB`'s land-use transition
  (grass to cropland in 2010) is a synthetic history overlaid on real
  soil-core observations for the change model to demonstrate on - the
  site was actually grassland throughout. The vignette previously
  overstated this as the site's "real land-use history" in three places.
* The pkgdown site now deploys via GitHub Actions
  (`.github/workflows/pkgdown.yaml`) rather than requiring a manual
  `docs/` commit, so it can't silently drift out of sync with source.

# socca 0.3.1

* Added the package's first vignette, "The dSu model: code reference"
  (`vignettes/dSu-model-reference.qmd`), migrated from `soccatoa_stats`'s
  `dSu_model_reference.qmd` and rewritten against the current public API
  (built via Quarto - `VignetteBuilder: quarto`).
* Fixed `print.socca_fit()` for change-model fits: it referenced a stale
  `v_year_survey` settings field that no longer exists (renamed to
  `v_year`/`v_survey_id`), so it always silently printed "0 survey(s)
  fitted jointly" regardless of the real count.

# socca 0.3.0

* Migrated the stabilised carbon-stock/change estimation functions from
  `soccatoa_stats` into the package: `estimate_carbon_stock()`,
  `estimate_baseline_carbon_stock()`, `estimate_carbon_stock_change()`,
  `get_priors()`/`get_priors_dSu()`, and the `socca_fit` result object
  (`print()`/`summary()`/`plot()`, with lazy `type =
  "trace"/"posterior"/"trajectory"/"depth"` plotting). Log-likelihoods are
  now built via factory closures (`make_loglik()`/`make_loglik_dSu()`) that
  capture their data explicitly, replacing the old reliance on
  `.GlobalEnv`. MCMC caching is controlled by a single `cache_file`
  parameter (replacing `save_file`/`reread`/`label`).
* `dt_core` gains an optional `survey_id` column, identifying a single
  sampling occasion independently of `year` - needed when a site has more
  than one survey in the same year (e.g. a repeatability comparison between
  two methods). If absent, it's derived as `as.character(year)`, so
  existing single-survey-per-year data is unaffected. `dt_methods` is now
  keyed by `survey_id` rather than `year`.
* `estimate_carbon_stock_change()` gains a `use_years` parameter, decoupling
  which years' data inform the fit from which two years (`t1`/`t2`) to
  report the change between. By default, every survey year within
  `dt_landuse`'s coverage is used (others are excluded with a `message()`);
  `t1`/`t2` no longer need to be exact survey years, since `S` is always
  read off the fitted trajectory.
* In the change model, `beta` (and the underlying stock trajectory) stays
  indexed by year and shared across any surveys that fall in the same year;
  `gamma` (systematic measurement bias) is now indexed by `survey_id`, so
  independent surveys of the same year get independent biases that can
  partially cancel in the inferred stock change. `get_priors()`,
  `make_loglik()`, and `estimate_carbon_stock()` are unaffected by this -
  they continue to estimate stock from a single survey at a single point in
  time.

# socca 0.2.0

* **Breaking**: a `socca` object now represents a single site, not a
  multi-site dataset. `site_id` is dropped from `dt_core`/`dt_landuse`/
  `dt_methods` (it's implied by the object); `dt_site` must have exactly
  one row.
* `dt_core$u` (and `dt_landuse$u`) is now a factor over a fixed canonical
  vocabulary (`woods`/`crops`/`grass`/`rough`), validated at construction.
* `dt_landuse` is now built from a sparse change-point input (`year`, `u`)
  and stored at annual resolution, with a new `i_u` column (chronological
  order of first appearance of each `u` value at this site) - it no longer
  stores the sparse `name_u` form separately.

# socca 0.1.0

* Initial release: the `socca` data object (`socca()`/`new_socca()`), holding
  soil organic carbon stock observations and metadata across five tables
  (`dt_obs`, `dt_core`, `dt_site`, `dt_landuse`, `dt_methods`), with
  referential-integrity validation and `print()`/`summary()` methods.
