test_that("get_logS_prior_stats() looks up a canonical land use, falling back to pooled", {
  row_grass <- get_logS_prior_stats("grass")
  expect_equal(nrow(row_grass), 1)
  expect_equal(as.character(row_grass$u), "grass")

  # "rough" has its own fitted row only once the Bradley survey is
  # correctly included in data-raw/fit_priors_dSu.R's input (see that
  # file's own comment) - CS-source rough sites alone can't support a fit
  # (single depth per core), so without Bradley this silently fell back to
  # "pooled" instead, with no error or warning to reveal it
  row_rough <- get_logS_prior_stats("rough")
  expect_equal(nrow(row_rough), 1)
  expect_equal(as.character(row_rough$u), "rough")
  expect_true(is.finite(row_rough$mean_logS))

  row_weak <- get_logS_prior_stats("grass", prior_type = "weakly-informative")
  expect_equal(as.character(row_weak$u), "pooled")
})

test_that("get_priors() builds a usable BayesianTools prior", {
  prior <- get_priors(u = "grass", psi = 0)
  expect_true(is.function(prior$density))
  expect_true(is.function(prior$sampler))
  v_theta <- c(log(20), -5, 0)
  expect_true(is.finite(prior$density(v_theta)))
})

test_that("get_priors_dSu() builds a usable BayesianTools prior with the right length", {
  prior <- get_priors_dSu(
    v_u = c("grass", "crops"),
    n_year = 2,
    n_survey = 2,
    psi = 0
  )
  # log_S_t1 + 2 log_S_eq_u + 2 beta + 2 gamma + k = 8
  v_theta <- c(log(20), log(18), log(22), -5, -5, 0, 0, 0.02)
  expect_true(is.finite(prior$density(v_theta)))
})

test_that("get_priors_dSu() lets n_survey exceed n_year", {
  # one year, two surveys within it - gamma has 2 dims, beta has 1
  prior <- get_priors_dSu(v_u = "grass", n_year = 1, n_survey = 2, psi = 0)
  # log_S_t1 + 1 log_S_eq_u + 1 beta + 2 gamma + k = 6
  v_theta <- c(log(20), log(20), -5, 0, 0, 0.02)
  expect_true(is.finite(prior$density(v_theta)))
})

test_that("get_priors()/get_priors_dSu() cache_file round-trips", {
  cache_path <- tempfile(fileext = ".rds")
  on.exit(unlink(cache_path))
  prior1 <- get_priors(u = "grass", psi = 0, cache_file = cache_path)
  expect_true(file.exists(cache_path))
  prior2 <- get_priors(u = "crops", psi = 0.5, cache_file = cache_path)
  # second call reads the cache, ignoring the (different) arguments passed
  expect_identical(prior1$density, prior2$density)
})

test_that("plot_priors()/plot_priors_dSu() return ggplot objects", {
  p1 <- plot_priors(get_priors(u = "grass", psi = 0))
  expect_s3_class(p1, "ggplot")

  p2 <- plot_priors_dSu(
    get_priors_dSu(
      v_u = c("grass", "crops"),
      n_year = 2,
      n_survey = 2,
      psi = 0
    ),
    v_u = c("grass", "crops"),
    v_year = c(2004, 2011),
    v_survey_id = c("2004", "2011")
  )
  expect_s3_class(p2, "ggplot")
})
