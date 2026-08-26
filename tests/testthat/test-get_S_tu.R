eb_landuse <- function() {
  data.table::data.table(
    year = c(2000, 2009, 2010, 2020),
    u = c("grass", "grass", "crops", "crops")
  )
}

small_soc <- function(dt_landuse = eb_landuse()) {
  dt_obs <- data.table::data.table(
    core_id = "c1",
    z = 0.1,
    d = 0.1,
    rho_fe = 1200,
    rho_c = 30,
    f_obs = 0.025
  )
  dt_core <- data.table::data.table(core_id = "c1", year = 2011, u = "crops")
  dt_site <- data.table::data.table(
    site_id = "EB",
    site = "Easter Bush",
    study = "EB"
  )
  suppressWarnings(socca(dt_obs, dt_core, dt_site, dt_landuse = dt_landuse))
}

test_that("get_S_tu() and get_S_tu_draws() agree for a single draw", {
  soc <- small_soc()
  log_S_t1 <- log(20)
  v_logS_eq_u <- log(c(18, 22))
  k <- 0.03

  dt_single <- get_S_tu(soc$dt_landuse, log_S_t1, v_logS_eq_u, k)
  m_logS_eq_u <- matrix(v_logS_eq_u, nrow = 1)
  dt_draws <- get_S_tu_draws(soc$dt_landuse, log_S_t1, m_logS_eq_u, k)

  expect_equal(dt_single$S, dt_draws$S)
})

test_that("the first segment is held flat at S_t1, decoupled from its own equilibrium", {
  soc <- small_soc()
  log_S_t1 <- log(20)
  v_logS_eq_u <- log(c(999, 22)) # grass's own equilibrium is absurd - should not matter
  dt_single <- get_S_tu(soc$dt_landuse, log_S_t1, v_logS_eq_u, k = 0.03)
  expect_equal(dt_single[dt_single$year <= 2009, ]$S, rep(20, 10))
})

test_that("get_v_names_p_dSu() builds the expected parameter names in order", {
  expect_equal(
    get_v_names_p_dSu(
      2,
      v_year = c(2004, 2011),
      v_survey_id = c("2004", "2011")
    ),
    c(
      "log_S_t1",
      "log_S_eq_u1",
      "log_S_eq_u2",
      "beta_t2004",
      "beta_t2011",
      "gamma_s2004",
      "gamma_s2011",
      "k"
    )
  )
})

test_that("get_v_names_p_dSu() lets gamma outnumber beta when a year has multiple surveys", {
  expect_equal(
    get_v_names_p_dSu(1, v_year = 2011, v_survey_id = c("2011a", "2011b")),
    c(
      "log_S_t1",
      "log_S_eq_u1",
      "beta_t2011",
      "gamma_s2011a",
      "gamma_s2011b",
      "k"
    )
  )
})

test_that("get_u_segments() collapses to one row per contiguous land-use run", {
  soc <- small_soc()
  dt_seg <- get_u_segments(soc$dt_landuse)
  expect_equal(nrow(dt_seg), 2)
  expect_equal(as.character(dt_seg$u), c("grass", "crops"))
  expect_equal(dt_seg$year_from, c(2000, 2010))
  expect_equal(dt_seg$year_to, c(2009, 2020))
})

test_that("get_unsupported_stock_dSu() flags parameters with no informing survey", {
  soc <- small_soc()
  # 2004 (grass, 1st/first segment) supports log_S_t1 only, never that
  # segment's own equilibrium - see the function's own docs
  unsupp <- get_unsupported_stock_dSu(
    soc$dt_landuse,
    v_year_survey = c(2004, 2011),
    n_u = 2
  )
  expect_equal(unsupp, "log_S_eq_u1")

  # a survey inside the crops segment supports log_S_eq_u2; still nothing
  # supports log_S_eq_u1 (grass never recurs in a non-first segment here)
  unsupp2 <- get_unsupported_stock_dSu(
    soc$dt_landuse,
    v_year_survey = c(2015),
    n_u = 2
  )
  expect_equal(sort(unsupp2), sort(c("log_S_t1", "log_S_eq_u1")))
})

test_that("i_u is reused when a land use recurs in a later segment", {
  soc <- small_soc(
    dt_landuse = data.table::data.table(
      year = c(2000, 2009, 2010, 2015, 2016, 2020),
      u = c("grass", "grass", "crops", "crops", "grass", "grass")
    )
  )
  # a survey in the 3rd segment (grass again) should support log_S_eq_u1,
  # since it shares i_u with the first (grass) segment
  unsupp <- get_unsupported_stock_dSu(
    soc$dt_landuse,
    v_year_survey = c(2004, 2020),
    n_u = 2
  )
  expect_equal(unsupp, "log_S_eq_u2")
})
