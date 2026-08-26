test_that("plot_luc() renders without any MCMC fit", {
  p <- plot_luc(soc_EB)
  expect_s3_class(p, "ggplot")
})

test_that("plot_luc() errors clearly with no dt_landuse", {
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

  expect_error(plot_luc(soc_no_landuse), "dt_landuse")
})
