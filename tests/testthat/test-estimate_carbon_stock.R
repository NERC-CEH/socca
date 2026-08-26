test_that("estimate_carbon_stock() fits and returns a valid socca_fit, with no globals predefined", {
  set.seed(586)
  fit <- estimate_carbon_stock(soc_EB, t = 2004, psi = 0, n_iter = 300)

  expect_s3_class(fit, "socca_fit")
  expect_equal(fit$settings$model, "single")
  expect_equal(fit$settings$t, 2004)
  expect_gt(nrow(fit$dt_mcmc), 0)
  expect_true(all(c("log_S", "beta", "gamma") %in% names(fit$dt_mcmc)))
})

test_that("estimate_baseline_carbon_stock() picks the earliest survey year", {
  set.seed(586)
  fit <- estimate_baseline_carbon_stock(soc_EB, psi = 0, n_iter = 300)
  expect_equal(fit$settings$t, min(soc_EB$dt_core$year))
})

test_that("estimate_carbon_stock() errors clearly for a year with no core", {
  expect_error(
    estimate_carbon_stock(soc_EB, t = 1900, psi = 0, n_iter = 100),
    "no core sampled"
  )
})

test_that("estimate_carbon_stock()'s cache_file round-trips the same draws", {
  cache_path <- tempfile(fileext = ".rds")
  on.exit(unlink(cache_path))

  set.seed(586)
  fit1 <- estimate_carbon_stock(
    soc_EB,
    t = 2004,
    psi = 0,
    n_iter = 300,
    cache_file = cache_path
  )
  expect_true(file.exists(cache_path))

  fit2 <- estimate_carbon_stock(
    soc_EB,
    t = 2004,
    psi = 0,
    n_iter = 300,
    cache_file = cache_path
  )
  expect_equal(
    BayesianTools::getSample(fit1$out),
    BayesianTools::getSample(fit2$out)
  )
})

test_that("print()/summary()/plot() work on a real socca_fit", {
  set.seed(586)
  fit <- estimate_carbon_stock(soc_EB, t = 2004, psi = 0, n_iter = 300)

  expect_output(print(fit), "<socca_fit> object")
  expect_output(summary(fit), "Summary of <socca_fit> object")

  expect_s3_class(plot(fit, type = "posterior"), "ggplot")
  expect_s3_class(plot(fit, type = "posterior", param = "beta"), "ggplot")
  expect_s3_class(plot(fit, type = "depth"), "ggplot")
})
