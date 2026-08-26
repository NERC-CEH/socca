test_that("estimate_carbon_stock_change() fits and returns a valid socca_fit, with no globals predefined", {
  set.seed(586)
  fit <- estimate_carbon_stock_change(
    soc_EB,
    t1 = 2004,
    t2 = 2011,
    psi = 0,
    n_iter = 600
  )

  expect_s3_class(fit, "socca_fit")
  expect_equal(fit$settings$model, "dSu")
  expect_equal(fit$settings$t1, 2004)
  expect_equal(fit$settings$t2, 2011)
  expect_gt(nrow(fit$dt_mcmc), 0)
  expect_false(is.null(fit$dt_change))
  expect_true(all(c("S_from", "S_to", "dS") %in% names(fit$dt_change)))
})

test_that("default use_years excludes survey years outside dt_landuse coverage, with a message", {
  # soc_EB has 4 survey years (2004, 2011, 2012, 2023); 2023 falls outside
  # dt_landuse's 2000-2020 coverage and should be excluded, the other 3 used
  expect_equal(sort(unique(soc_EB$dt_core$year)), c(2004, 2011, 2012, 2023))
  expect_true(2023 > max(soc_EB$dt_landuse$year))

  set.seed(586)
  msgs <- testthat::capture_messages(
    fit <- estimate_carbon_stock_change(
      soc_EB,
      t1 = 2004,
      t2 = 2011,
      psi = 0,
      n_iter = 600
    )
  )
  expect_true(any(grepl("excluding survey year.*2023", msgs)))
  expect_equal(fit$settings$v_year, c(2004, 2011, 2012))
})

test_that("use_years explicitly restricts fitting, matching the two-years-only behaviour", {
  set.seed(586)
  fit <- estimate_carbon_stock_change(
    soc_EB,
    t1 = 2004,
    t2 = 2011,
    use_years = c(2004, 2011),
    psi = 0,
    n_iter = 600
  )
  expect_equal(fit$settings$v_year, c(2004, 2011))

  expect_error(
    estimate_carbon_stock_change(
      soc_EB,
      t1 = 2004,
      t2 = 2011,
      use_years = c(2004, 1999),
      n_iter = 100
    ),
    "no core sampled"
  )
})

test_that("t1/t2 need not be exact survey years, only within dt_landuse coverage", {
  set.seed(586)
  fit <- estimate_carbon_stock_change(
    soc_EB,
    t1 = 2004,
    t2 = 2015,
    psi = 0,
    n_iter = 600
  )
  expect_equal(fit$settings$t2, 2015)
  expect_false(2015 %in% soc_EB$dt_core$year) # not an actual survey year
  expect_false(is.na(fit$dt_change$S_to[1]))
})

test_that("estimate_carbon_stock_change() errors clearly for t1/t2 outside dt_landuse coverage", {
  expect_error(
    estimate_carbon_stock_change(soc_EB, t1 = 2004, t2 = 2099, n_iter = 100),
    "dt_landuse"
  )
})

test_that("estimate_carbon_stock_change() errors clearly with no dt_landuse", {
  dt_obs <- data.table::data.table(
    core_id = "c1",
    z = 0.1,
    d = 0.1,
    rho_fe = 1200,
    rho_c = 30,
    f_obs = 0.025
  )
  dt_core <- data.table::data.table(core_id = "c1", year = 2011, u = "crops")
  dt_site <- data.table::data.table(site_id = "s1", site = "S", study = "st")
  soc_no_landuse <- suppressWarnings(socca(dt_obs, dt_core, dt_site))

  expect_error(
    estimate_carbon_stock_change(
      soc_no_landuse,
      t1 = 2011,
      t2 = 2011,
      n_iter = 100
    ),
    "dt_landuse"
  )
})

test_that("thin/start auto-compute from n_iter when not supplied", {
  set.seed(586)
  fit <- estimate_carbon_stock_change(
    soc_EB,
    t1 = 2004,
    t2 = 2011,
    psi = 0,
    n_iter = 600
  )
  expect_false(is.null(fit$settings$thin))
  expect_false(is.null(fit$settings$start))
  expect_gt(fit$settings$thin, 0)
  expect_gt(fit$settings$start, 0)
})

test_that("print()/summary()/plot() work on a real change-model socca_fit", {
  set.seed(586)
  fit <- estimate_carbon_stock_change(
    soc_EB,
    t1 = 2004,
    t2 = 2011,
    psi = 0,
    n_iter = 600
  )

  expect_output(print(fit), "<socca_fit> object")
  expect_output(summary(fit), "Summary of <socca_fit> object")

  expect_s3_class(plot(fit, type = "posterior"), "ggplot") # defaults to dS
  expect_s3_class(plot(fit, type = "posterior", param = "S_eq_u1"), "ggplot")
  expect_s3_class(
    plot(fit, type = "trajectory", n_samples_to_plot = 10),
    "ggplot"
  )
  expect_s3_class(plot(fit, type = "depth", param = "2004"), "ggplot")

  expect_error(plot(fit, type = "depth", param = "1999"), "t1/t2")
})

test_that("estimate_carbon_stock_change() fits independent gammas for two surveys sharing a year", {
  dt_obs <- data.table::data.table(
    core_id = c("c1", "c2", "c3"),
    z = c(0.1, 0.1, 0.1),
    d = c(0.1, 0.1, 0.1),
    rho_fe = c(1200, 1200, 1200),
    rho_c = c(30, 20, 32),
    f_obs = c(0.025, 0.016, 0.027)
  )
  dt_core <- data.table::data.table(
    core_id = c("c1", "c2", "c3"),
    year = c(2004, 2011, 2011),
    survey_id = c("2004", "2011a", "2011b"),
    u = c("grass", "grass", "grass")
  )
  dt_site <- data.table::data.table(
    site_id = "EB2",
    site = "EB2",
    study = "EB2"
  )
  dt_landuse <- data.table::data.table(
    year = c(2000, 2020),
    u = c("grass", "grass")
  )
  dt_methods <- data.table::data.table(
    survey_id = c("2011a", "2011b"),
    carbon_fraction_method = c("LOI", "EA")
  )
  soc <- suppressWarnings(socca(
    dt_obs,
    dt_core,
    dt_site,
    dt_landuse = dt_landuse,
    dt_methods = dt_methods
  ))
  expect_equal(sort(soc$dt_methods$survey_id), c("2011a", "2011b"))

  set.seed(586)
  fit <- estimate_carbon_stock_change(
    soc,
    t1 = 2004,
    t2 = 2011,
    psi = 0.3,
    n_iter = 600
  )
  expect_true(all(c("gamma_s2011a", "gamma_s2011b") %in% names(fit$dt_mcmc)))
  expect_true("beta_t2011" %in% names(fit$dt_mcmc))
  expect_false("beta_t2011a" %in% names(fit$dt_mcmc)) # beta stays year-indexed, not survey-indexed
})
