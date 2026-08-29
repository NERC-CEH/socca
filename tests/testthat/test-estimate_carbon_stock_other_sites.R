# Fitting-level tests using real sites other than Easter Bush, to catch bugs
# specific to EB's own particular data shape - e.g. estimate_carbon_stock()
# had never actually been fitted against anything but u = "grass" before
# this file, since that's all EB's real dt_core$u ever records (its 2010
# land-use *transition* is a synthetic construct for the change model, see
# dSu-model-reference.qmd). Three sites, three different robustness
# dimensions - not arbitrary, not redundant with each other or with soc_EB:
#   - GREEN: a different real site, a different land use (crops), otherwise
#     clean data
#   - E_Drayton_3: a different real site *and* land use (woods) with a
#     genuine 3-depth profile per core - only findable by filtering to one
#     loc_id, since site_id "ELUM_E._Drayton" as a whole spans several
#     loc_ids with different land uses (real subplot heterogeneity, not a
#     data error - see split_dt_soilc_one_site()'s own comment)
#   - Aber: a real site-year that genuinely mixes land uses across cores -
#     confirms the existing validation fires on real messy data, not just a
#     synthetic fixture
#
# Deliberately not covered here: real sites where every core has only a
# single measured depth (e.g. FBWAHU, a whole Countryside-Survey cluster
# surveyed this way) are common in the reference data, and
# estimate_carbon_stock() does run against them without error - but with
# zero depth variation, beta is essentially unidentified from the data
# (posterior sd ~= prior sd) and S sits on a near-total ridge with beta
# (|cor(log_S, beta)| > 0.8), so the resulting S depends heavily on z1 in a
# way that isn't really an empirical estimate for a single depth. Real,
# worth understanding, but deferred as separate follow-up work rather than
# folded into this file.

test_that("estimate_carbon_stock() fits a different real site cleanly (GREEN, crops)", {
  dt_soilc <- readRDS(test_path("fixtures", "dt_soilc.rds"))
  l_green <- split_dt_soilc_one_site(dt_soilc, "ELUM_GREEN")
  soc <- suppressWarnings(socca(
    l_green$dt_obs,
    l_green$dt_core,
    l_green$dt_site
  ))

  set.seed(586)
  fit <- estimate_carbon_stock(soc, t = 2012, psi = 0, n_iter = 300)

  expect_s3_class(fit, "socca_fit")
  v_S <- exp(fit$dt_mcmc$log_S)
  expect_true(all(is.finite(v_S) & v_S > 0))
  expect_true(all(
    is.finite(fit$dt_mcmc$beta) & fit$dt_mcmc$beta >= -8 & fit$dt_mcmc$beta <= 0
  ))
})

test_that("estimate_carbon_stock() fits a different real site and land use cleanly (E_Drayton_3, woods)", {
  dt_soilc <- readRDS(test_path("fixtures", "dt_soilc.rds"))
  l_edray <- split_dt_soilc_one_site(
    dt_soilc,
    "ELUM_E._Drayton",
    "ELUM_E._Drayton_E_Drayton_3"
  )
  # confirms this loc_id is genuinely a single land use with a real
  # multi-depth profile, not an assumption about the fixture
  expect_equal(unique(l_edray$dt_core$u), "woods")
  expect_gte(data.table::uniqueN(l_edray$dt_obs$z), 3)

  soc <- suppressWarnings(socca(
    l_edray$dt_obs,
    l_edray$dt_core,
    l_edray$dt_site
  ))

  set.seed(586)
  fit <- estimate_carbon_stock(soc, t = 2012, psi = 0, n_iter = 300)

  expect_s3_class(fit, "socca_fit")
  v_S <- exp(fit$dt_mcmc$log_S)
  expect_true(all(is.finite(v_S) & v_S > 0))
  expect_true(all(
    is.finite(fit$dt_mcmc$beta) & fit$dt_mcmc$beta >= -8 & fit$dt_mcmc$beta <= 0
  ))
})

test_that("estimate_carbon_stock() errors clearly on a real site-year mixing land uses across cores (Aber)", {
  dt_soilc <- readRDS(test_path("fixtures", "dt_soilc.rds"))
  l_aber <- split_dt_soilc_one_site(dt_soilc, "ELUM_Aber")
  # confirms this really is a genuine real-data mixed-land-use year, not an
  # assumption about the fixture
  expect_equal(
    sort(unique(l_aber$dt_core[l_aber$dt_core$year == 2012, ]$u)),
    c("crops", "grass")
  )

  soc <- suppressWarnings(socca(l_aber$dt_obs, l_aber$dt_core, l_aber$dt_site))

  expect_error(
    estimate_carbon_stock(soc, t = 2012, psi = 0, n_iter = 100),
    "more than one land use"
  )
})
