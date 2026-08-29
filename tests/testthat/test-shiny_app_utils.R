test_that("get_unit_choices() returns canonical-first choices for known fields", {
  expect_equal(get_unit_choices("z"), c("m", "cm", "mm"))
  expect_equal(get_unit_choices("d"), c("m", "cm", "mm"))
  expect_equal(get_unit_choices("rho_fe"), c("kg/m^3", "g/cm^3"))
  expect_equal(get_unit_choices("rho_c"), c("kg/m^3", "g/cm^3"))
  expect_equal(get_unit_choices("f_obs"), c("fraction", "percent", "g/kg"))
})

test_that("get_unit_choices() returns character(0) for an unknown field", {
  expect_equal(get_unit_choices("core_id"), character(0))
  expect_equal(get_unit_choices("not_a_field"), character(0))
})

test_that("convert_to_canonical() is a no-op for units already canonical", {
  expect_equal(convert_to_canonical(c(1, 2, 3), "m"), c(1, 2, 3))
  expect_equal(convert_to_canonical(c(1, 2, 3), "kg/m^3"), c(1, 2, 3))
  expect_equal(convert_to_canonical(c(0.1, 0.2), "fraction"), c(0.1, 0.2))
})

test_that("convert_to_canonical() converts length units to m", {
  expect_equal(convert_to_canonical(100, "cm"), 1)
  expect_equal(convert_to_canonical(1000, "mm"), 1)
})

test_that("convert_to_canonical() converts density units to kg/m^3", {
  # 1 g/cm^3 = 1000 kg/m^3
  expect_equal(convert_to_canonical(1, "g/cm^3"), 1000)
})

test_that("convert_to_canonical() converts carbon-fraction units to a plain fraction", {
  expect_equal(convert_to_canonical(50, "percent"), 0.5)
  expect_equal(convert_to_canonical(25, "g/kg"), 0.025)
})

test_that("convert_to_canonical() errors on an unrecognized unit", {
  expect_error(convert_to_canonical(1, "furlong"), "Unrecognized unit")
})

test_that("derive_missing_obs_col() derives rho_fe when only rho_c and f_obs are mapped", {
  dt_obs <- data.table::data.table(rho_c = c(10, 20), f_obs = c(0.1, 0.2))
  out <- derive_missing_obs_col(
    dt_obs,
    has_rho_fe = FALSE,
    has_rho_c = TRUE,
    has_f_obs = TRUE
  )
  expect_equal(out$derived, "rho_fe")
  expect_equal(out$dt_obs$rho_fe, c(100, 100))
})

test_that("derive_missing_obs_col() derives rho_c when only rho_fe and f_obs are mapped", {
  dt_obs <- data.table::data.table(rho_fe = c(100, 200), f_obs = c(0.1, 0.2))
  out <- derive_missing_obs_col(
    dt_obs,
    has_rho_fe = TRUE,
    has_rho_c = FALSE,
    has_f_obs = TRUE
  )
  expect_equal(out$derived, "rho_c")
  expect_equal(out$dt_obs$rho_c, c(10, 40))
})

test_that("derive_missing_obs_col() derives f_obs when only rho_fe and rho_c are mapped", {
  dt_obs <- data.table::data.table(rho_fe = c(100, 200), rho_c = c(10, 40))
  out <- derive_missing_obs_col(
    dt_obs,
    has_rho_fe = TRUE,
    has_rho_c = TRUE,
    has_f_obs = FALSE
  )
  expect_equal(out$derived, "f_obs")
  expect_equal(out$dt_obs$f_obs, c(0.1, 0.2))
})

test_that("derive_missing_obs_col() does nothing when all three are already present", {
  dt_obs <- data.table::data.table(rho_fe = 100, rho_c = 10, f_obs = 0.1)
  out <- derive_missing_obs_col(
    dt_obs,
    has_rho_fe = TRUE,
    has_rho_c = TRUE,
    has_f_obs = TRUE
  )
  expect_null(out$derived)
})
