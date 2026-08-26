test_that("new_socca() builds from real dt_soilc data, warning but not stopping with dt_methods absent", {
  dt_soilc <- readRDS(test_path("fixtures", "dt_soilc.rds"))
  col_lengths <- vapply(dt_soilc, length, integer(1))
  expect_true(
    all(col_lengths == nrow(dt_soilc)),
    info = paste(
      "column(s) with wrong length (possible ALTREP unserialize failure):",
      paste(names(col_lengths)[col_lengths != nrow(dt_soilc)], collapse = ", ")
    )
  )

  parts <- split_dt_soilc(dt_soilc)

  warnings <- testthat::capture_warnings(
    soc <- socca(parts$dt_obs, parts$dt_core, parts$dt_site)
  )
  expect_true(any(grepl("dt_landuse", warnings)))
  expect_true(any(grepl("dt_methods", warnings)))
  expect_s3_class(soc, "socca")
  expect_equal(nrow(soc$dt_obs), nrow(dt_soilc))
  expect_equal(nrow(soc$dt_core), data.table::uniqueN(dt_soilc$core_id))
  expect_equal(nrow(soc$dt_site), data.table::uniqueN(dt_soilc$site_id))
})

test_that("a broken core_id reference stops construction with a clear error", {
  dt_soilc <- readRDS(test_path("fixtures", "dt_soilc.rds"))
  parts <- split_dt_soilc(dt_soilc)
  dt_obs_bad <- data.table::copy(parts$dt_obs)
  data.table::set(dt_obs_bad, 1L, "core_id", "not_a_real_core_id")

  expect_error(
    suppressWarnings(socca(dt_obs_bad, parts$dt_core, parts$dt_site)),
    "dt_obs\\$core_id"
  )
})

test_that("a broken site_id reference stops construction", {
  dt_obs <- data.table::data.table(
    core_id = "c1",
    z = 0.1,
    d = 0.1,
    rho_c = 30,
    f_obs = 0.025
  )
  dt_core_bad <- data.table::data.table(
    core_id = "c1",
    site_id = "missing_site",
    year = 2020,
    u = "grass"
  )
  dt_site <- data.table::data.table(site_id = "s1", site = "S", study = "st")

  expect_error(
    suppressWarnings(socca(dt_obs, dt_core_bad, dt_site)),
    "dt_core\\$site_id"
  )
})

test_that("a sparse dt_methods row (mostly NA) is accepted without complaint", {
  dt_obs <- data.table::data.table(
    core_id = "c1",
    z = 0.1,
    d = 0.1,
    rho_c = 30,
    f_obs = 0.025
  )
  dt_core <- data.table::data.table(
    core_id = "c1",
    site_id = "s1",
    year = 2020,
    u = "grass"
  )
  dt_site <- data.table::data.table(site_id = "s1", site = "S", study = "st")
  dt_methods <- data.table::data.table(
    site_id = "s1",
    year = 2020,
    corer_type = "gouge auger",
    sigma_estimate = NA_real_
  )

  expect_no_error(
    suppressWarnings(socca(dt_obs, dt_core, dt_site, dt_methods = dt_methods))
  )
})

test_that("dt_landuse holds a site's land-use timeline independent of dt_core", {
  dt_obs <- data.table::data.table(
    core_id = "c1",
    z = 0.1,
    d = 0.1,
    rho_c = 30,
    f_obs = 0.025
  )
  dt_core <- data.table::data.table(
    core_id = "c1",
    site_id = "EB",
    year = 2011,
    u = "crops"
  )
  dt_site <- data.table::data.table(
    site_id = "EB",
    site = "Easter Bush",
    study = "EB"
  )
  dt_landuse <- data.table::data.table(
    site_id = "EB",
    year = c(2000, 2009, 2010, 2020),
    name_u = c("grass", "grass", "crops", "crops")
  )

  soc <- suppressWarnings(
    socca(dt_obs, dt_core, dt_site, dt_landuse = dt_landuse)
  )
  expect_equal(soc$dt_landuse$year, dt_landuse$year)
  expect_equal(soc$dt_landuse$name_u, dt_landuse$name_u)
})

test_that("print() and summary() run without error and produce output", {
  dt_obs <- data.table::data.table(
    core_id = "c1",
    z = 0.1,
    d = 0.1,
    rho_c = 30,
    f_obs = 0.025
  )
  dt_core <- data.table::data.table(
    core_id = "c1",
    site_id = "s1",
    year = 2020,
    u = "grass"
  )
  dt_site <- data.table::data.table(site_id = "s1", site = "S", study = "st")
  soc <- suppressWarnings(socca(dt_obs, dt_core, dt_site))

  expect_output(print(soc), "<socca> object")
  expect_output(summary(soc), "Summary of <socca> object")
})
