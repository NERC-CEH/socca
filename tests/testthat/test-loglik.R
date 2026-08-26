test_that("make_loglik() closure computes a finite log-likelihood and doesn't leak state across calls", {
  dt <- data.table::data.table(
    z = c(0.1, 0.3),
    f_obs = c(0.025, 0.016),
    rho_fe = c(1200, 1250)
  )
  loglik_fn <- make_loglik(
    dt,
    z1 = 0.8,
    sigma = 0.005,
    v_names_p = c("log_S", "beta", "gamma")
  )

  v_theta <- c(log_S = log(20), beta = -5, gamma = 0)
  ll1 <- loglik_fn(v_theta)
  ll2 <- loglik_fn(v_theta)
  expect_true(is.finite(ll1))
  expect_equal(ll1, ll2)

  # a different v_theta gives a different (still finite) result, and
  # calling it doesn't corrupt the first result if re-evaluated
  ll3 <- loglik_fn(c(log_S = log(15), beta = -4, gamma = 0.1))
  expect_true(is.finite(ll3))
  expect_false(isTRUE(all.equal(ll1, ll3)))
  expect_equal(loglik_fn(v_theta), ll1)
})

test_that("make_loglik() returns -Inf, not NA, for a degenerate v_theta", {
  dt <- data.table::data.table(z = 0.1, f_obs = 0.025, rho_fe = 1200)
  loglik_fn <- make_loglik(
    dt,
    z1 = 0.8,
    sigma = 0.005,
    v_names_p = c("log_S", "beta", "gamma")
  )
  # beta = 0 makes log((S*beta)/(exp(beta*z1)-1)) divide by zero -> NaN
  expect_equal(loglik_fn(c(log_S = log(20), beta = 0, gamma = 0)), -Inf)
})

test_that("make_loglik_dSu() closure computes a finite log-likelihood and doesn't leak state across calls", {
  dt_landuse <- data.table::data.table(
    year = c(2000, 2009, 2010, 2020),
    u = c("grass", "grass", "crops", "crops")
  )
  soc <- suppressWarnings(socca(
    data.table::data.table(
      core_id = "c1",
      z = 0.1,
      d = 0.1,
      rho_fe = 1200,
      rho_c = 30,
      f_obs = 0.025
    ),
    data.table::data.table(core_id = "c1", year = 2011, u = "crops"),
    data.table::data.table(site_id = "EB", site = "Easter Bush", study = "EB"),
    dt_landuse = dt_landuse
  ))

  dt <- data.table::data.table(
    year = c(2004, 2004, 2011, 2011),
    survey_id = c("2004", "2004", "2011", "2011"),
    z = c(0.1, 0.3, 0.1, 0.3),
    f_obs = c(0.025, 0.016, 0.024, 0.015),
    rho_fe = c(1200, 1250, 1180, 1220)
  )
  v_year <- c(2004, 2011)
  v_survey_id <- c("2004", "2011")
  v_names_p <- get_v_names_p_dSu(2, v_year, v_survey_id)
  loglik_fn <- make_loglik_dSu(
    dt,
    soc$dt_landuse,
    z1 = 0.8,
    sigma = 0.005,
    v_names_p = v_names_p,
    v_year = v_year,
    v_survey_id = v_survey_id
  )

  v_theta <- c(log(20), log(18), log(22), -5, -5, 0, 0, 0.03)
  names(v_theta) <- v_names_p
  ll1 <- loglik_fn(v_theta)
  ll2 <- loglik_fn(v_theta)
  expect_true(is.finite(ll1))
  expect_equal(ll1, ll2)
})

test_that("make_loglik_dSu() applies gamma per survey_id while beta/S stay shared by year", {
  dt_landuse <- data.table::data.table(
    year = c(2000, 2011),
    u = c("grass", "grass")
  )
  soc <- suppressWarnings(socca(
    data.table::data.table(
      core_id = "c1",
      z = 0.1,
      d = 0.1,
      rho_fe = 1200,
      rho_c = 30,
      f_obs = 0.025
    ),
    data.table::data.table(core_id = "c1", year = 2011, u = "grass"),
    data.table::data.table(site_id = "EB", site = "Easter Bush", study = "EB"),
    dt_landuse = dt_landuse
  ))

  # two surveys, same year, one row of observations each
  dt_a <- data.table::data.table(
    year = 2011,
    survey_id = "2011a",
    z = 0.2,
    f_obs = 0.02,
    rho_fe = 1200
  )
  dt_b <- data.table::data.table(
    year = 2011,
    survey_id = "2011b",
    z = 0.2,
    f_obs = 0.021,
    rho_fe = 1210
  )
  dt_both <- rbind(dt_a, dt_b)

  v_year <- 2011
  v_survey_id <- c("2011a", "2011b")
  v_names_p <- get_v_names_p_dSu(1, v_year, v_survey_id)
  # log_S_t1, log_S_eq_u1, beta_t2011, gamma_s2011a, gamma_s2011b, k
  v_theta <- c(log(20), log(20), -5, 0.02, -0.01, 0.03)
  names(v_theta) <- v_names_p

  loglik_both <- make_loglik_dSu(
    dt_both,
    soc$dt_landuse,
    z1 = 0.8,
    sigma = 0.01,
    v_names_p = v_names_p,
    v_year = v_year,
    v_survey_id = v_survey_id
  )
  ll_both <- loglik_both(v_theta)

  # single-survey closures with each row's own observation and gamma, but
  # the same shared S/beta - the sum should exactly match the joint fit,
  # proving each row's log-likelihood used its own survey's gamma alone
  loglik_a <- make_loglik(
    dt_a,
    z1 = 0.8,
    sigma = 0.01,
    v_names_p = c("log_S", "beta", "gamma")
  )
  ll_a <- loglik_a(c(log_S = log(20), beta = -5, gamma = 0.02))
  loglik_b <- make_loglik(
    dt_b,
    z1 = 0.8,
    sigma = 0.01,
    v_names_p = c("log_S", "beta", "gamma")
  )
  ll_b <- loglik_b(c(log_S = log(20), beta = -5, gamma = -0.01))

  expect_equal(ll_both, ll_a + ll_b)

  # changing only gamma_s2011a's value changes the joint result...
  v_theta2 <- v_theta
  v_theta2["gamma_s2011a"] <- 0.5
  expect_false(isTRUE(all.equal(loglik_both(v_theta2), ll_both)))
  # ...by exactly as much as it changes survey 2011a alone (2011b unaffected)
  ll_a2 <- loglik_a(c(log_S = log(20), beta = -5, gamma = 0.5))
  expect_equal(loglik_both(v_theta2), ll_a2 + ll_b)
})
