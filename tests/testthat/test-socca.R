eb_landuse <- function() {
  data.table::data.table(
    year = c(2000, 2009, 2010, 2020),
    u = c("grass", "grass", "crops", "crops")
  )
}

test_that("new_socca() builds Easter Bush from real dt_soilc data, warning but not stopping with dt_methods absent", {
  dt_soilc <- readRDS(test_path("fixtures", "dt_soilc.rds"))
  col_lengths <- vapply(dt_soilc, length, integer(1))
  expect_true(
    all(col_lengths == nrow(dt_soilc)),
    info = paste(
      "column(s) with wrong length (possible ALTREP unserialize failure):",
      paste(names(col_lengths)[col_lengths != nrow(dt_soilc)], collapse = ", ")
    )
  )

  l_eb <- split_dt_soilc_one_site(dt_soilc, "Easter_Bush_EB")

  warnings <- testthat::capture_warnings(
    soc <- socca(
      l_eb$dt_obs,
      l_eb$dt_core,
      l_eb$dt_site,
      dt_landuse = eb_landuse()
    )
  )
  expect_true(any(grepl("dt_methods", warnings)))
  expect_s3_class(soc, "socca")
  expect_equal(nrow(soc$dt_obs), nrow(l_eb$dt_obs))
  expect_equal(nrow(soc$dt_core), data.table::uniqueN(l_eb$dt_obs$core_id))
  expect_equal(nrow(soc$dt_site), 1)
  expect_true(is.factor(soc$dt_core$u))
  expect_equal(nrow(soc$dt_landuse), 21)
  expect_true(all(c("year", "u", "i_u") %in% names(soc$dt_landuse)))
})

test_that("splitting and constructing works across a sample of real sites", {
  dt_soilc <- readRDS(test_path("fixtures", "dt_soilc.rds"))
  set.seed(1)
  sample_ids <- sample(unique(dt_soilc$site_id), 10)

  for (sid in sample_ids) {
    l_samp <- split_dt_soilc_one_site(dt_soilc, sid)
    soc <- suppressWarnings(socca(
      l_samp$dt_obs,
      l_samp$dt_core,
      l_samp$dt_site
    ))
    expect_s3_class(soc, "socca")
    expect_equal(nrow(soc$dt_site), 1)
  }
})

test_that("a broken core_id reference stops construction with a clear error", {
  dt_soilc <- readRDS(test_path("fixtures", "dt_soilc.rds"))
  l_eb <- split_dt_soilc_one_site(dt_soilc, "Easter_Bush_EB")
  dt_obs_bad <- data.table::copy(l_eb$dt_obs)
  data.table::set(dt_obs_bad, 1L, "core_id", "not_a_real_core_id")

  expect_error(
    suppressWarnings(socca(dt_obs_bad, l_eb$dt_core, l_eb$dt_site)),
    "dt_obs\\$core_id"
  )
})

test_that("dt_site with more than one row stops construction", {
  dt_obs <- data.table::data.table(
    core_id = "c1",
    z = 0.1,
    d = 0.1,
    rho_c = 30,
    f_obs = 0.025
  )
  dt_core <- data.table::data.table(core_id = "c1", year = 2020, u = "grass")
  dt_site <- data.table::data.table(
    site_id = c("s1", "s2"),
    site = c("S1", "S2"),
    study = c("st", "st")
  )

  expect_error(
    suppressWarnings(socca(dt_obs, dt_core, dt_site)),
    "exactly one row"
  )
})

test_that("a u value outside the canonical levels stops construction, in dt_core and dt_landuse", {
  dt_obs <- data.table::data.table(
    core_id = "c1",
    z = 0.1,
    d = 0.1,
    rho_c = 30,
    f_obs = 0.025
  )
  dt_core_bad <- data.table::data.table(
    core_id = "c1",
    year = 2020,
    u = "urban"
  )
  dt_core_ok <- data.table::data.table(core_id = "c1", year = 2020, u = "grass")
  dt_site <- data.table::data.table(site_id = "s1", site = "S", study = "st")
  dt_landuse_bad <- data.table::data.table(year = 2020, u = "urban")

  expect_error(
    suppressWarnings(socca(dt_obs, dt_core_bad, dt_site)),
    "dt_core\\$u"
  )
  expect_error(
    suppressWarnings(socca(
      dt_obs,
      dt_core_ok,
      dt_site,
      dt_landuse = dt_landuse_bad
    )),
    "dt_landuse\\$u"
  )
})

test_that("dt_landuse assigns i_u by chronological order of first appearance", {
  dt_obs <- data.table::data.table(
    core_id = "c1",
    z = 0.1,
    d = 0.1,
    rho_c = 30,
    f_obs = 0.025
  )
  dt_core <- data.table::data.table(core_id = "c1", year = 2011, u = "crops")
  dt_site <- data.table::data.table(
    site_id = "EB",
    site = "Easter Bush",
    study = "EB"
  )

  soc <- suppressWarnings(
    socca(dt_obs, dt_core, dt_site, dt_landuse = eb_landuse())
  )
  expect_equal(soc$dt_landuse$year, 2000:2020)
  expect_equal(unique(soc$dt_landuse[soc$dt_landuse$year < 2010, ]$i_u), 1L)
  expect_equal(unique(soc$dt_landuse[soc$dt_landuse$year >= 2010, ]$i_u), 2L)
})

test_that("a sparse dt_methods row (mostly NA) is accepted without complaint", {
  dt_obs <- data.table::data.table(
    core_id = "c1",
    z = 0.1,
    d = 0.1,
    rho_c = 30,
    f_obs = 0.025
  )
  dt_core <- data.table::data.table(core_id = "c1", year = 2020, u = "grass")
  dt_site <- data.table::data.table(site_id = "s1", site = "S", study = "st")
  dt_methods <- data.table::data.table(
    survey_id = "2020",
    corer_type = "gouge auger",
    sigma_estimate = NA_real_
  )

  expect_no_error(
    suppressWarnings(socca(dt_obs, dt_core, dt_site, dt_methods = dt_methods))
  )
})

test_that("print() and summary() run without error and produce output", {
  dt_obs <- data.table::data.table(
    core_id = "c1",
    z = 0.1,
    d = 0.1,
    rho_c = 30,
    f_obs = 0.025
  )
  dt_core <- data.table::data.table(core_id = "c1", year = 2020, u = "grass")
  dt_site <- data.table::data.table(site_id = "s1", site = "S", study = "st")
  soc <- suppressWarnings(socca(dt_obs, dt_core, dt_site))

  expect_output(print(soc), "<socca> object")
  expect_output(summary(soc), "Summary of <socca> object")
})

test_that("constructing does not mutate the caller's original tables", {
  dt_obs <- data.table::data.table(
    core_id = "c1",
    z = 0.1,
    d = 0.1,
    rho_c = 30,
    f_obs = 0.025
  )
  dt_core <- data.table::data.table(core_id = "c1", year = 2020, u = "grass")
  dt_site <- data.table::data.table(site_id = "s1", site = "S", study = "st")

  suppressWarnings(socca(dt_obs, dt_core, dt_site, dt_landuse = eb_landuse()))
  expect_true(is.character(dt_core$u))
})
