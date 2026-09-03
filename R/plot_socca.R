#' Plot the carbon stock trajectory
#'
#' Plot the full stock-over-time reconstruction with land-use shading. Can only
#' be used for the change model.
#'
#' @param x a `socca_fit` object
#' @param n_samples_to_plot  how many posterior draws to plot
#' @return a `ggplot` object
#' @export
plot_trajectory <- function(x, n_samples_to_plot = 50) {

  s <- x$settings

  if (s$model != "dSu") {
    stop(
      "type = 'trajectory' is only available for estimate_carbon_stock_change() fits",
      call. = FALSE
    )
  }
  dt_landuse <- x$soc_ref$dt_landuse
  n_u <- max(dt_landuse$i_u)
  v_names_eq_u <- s$v_names_p[2:(n_u + 1)]

  dt_prior <- data.table::as.data.table(s$prior$sampler(9000))
  names(dt_prior) <- s$v_names_p
  dt_prior[, source := "prior"]
  dt_post <- data.table::copy(x$dt_mcmc)
  dt_post[, source := "posterior"]
  dt_all <- rbind(dt_prior, dt_post[, names(dt_prior), with = FALSE])
  dt_all[, source := factor(source, levels = c("prior", "posterior"))]
  dt_all[, draw := .I]

  m_logS_eq_u <- as.matrix(dt_all[, v_names_eq_u, with = FALSE])
  dt_traj <- get_S_tu_draws(
    dt_landuse,
    dt_all$log_S_t1,
    m_logS_eq_u,
    dt_all$k
  )
  dt_traj <- merge(dt_traj, dt_all[, list(draw, source)], by = "draw")

  dt_seg <- get_u_segments(dt_landuse)
  i_sampled <- sample(nrow(dt_all), n_samples_to_plot)

  # construct the plot
  p <- ggplot2::ggplot(
    dt_traj[dt_traj$draw %in% i_sampled, ],
    ggplot2::aes(year, S, group = draw, colour = factor(draw))) +
    ggplot2::geom_rect(
      data = dt_seg,
      ggplot2::aes(xmin = year_from - 0.5, xmax = year_to + 0.5, fill = u),
      ymin = -Inf,
      ymax = Inf,
      alpha = 0.3,
      inherit.aes = FALSE) +
    ggplot2::geom_vline(xintercept = c(s$t1, s$t2),
                        linetype = "dashed") +
    ggplot2::geom_line() +
    ggplot2::guides(colour = "none") +
    ggplot2::facet_wrap(~source) +
    ggplot2::xlab("Year") +
    ggplot2::ylab(latex2exp::TeX("$S_t$", italic = TRUE)) +
    ggplot2::labs(fill = "Land use")
  return(p)
}


#' Plot carbon density as a function of depth
#'
#' Carbon density vs. depth, with sampled fitted lines -
#'
#' @param x a `socca_fit` object
#' @param year selects the year for the change model, default `t1`
#' @param n_samples_to_plot  how many posterior draws to plot
#' @return a `ggplot` object
#' @export
plot_depth <- function(x, year = NULL, n_samples_to_plot = 50) {
  s <- x$settings

  year_i <- if (is.null(year)) {
    if (s$model == "single") s$t else s$t1
  } else {
    as.numeric(year)
  }
  dt_obs_i <- get_survey_obs(x$soc_ref, year_i)

  if (s$model == "single") {
    dt_lines <- data.table::copy(x$dt_mcmc)
    dt_lines[,
      log_rho_z0 := log((exp(log_S) * beta) / (exp(beta * s$z1) - 1))
    ]
    slope_col <- "beta"
  } else {
    if (!(year_i %in% c(s$t1, s$t2))) {
      stop(
        "type = 'depth' only supports t1/t2 for a change-model fit",
        call. = FALSE
      )
    }
    # beta (and so the fitted line) is shared across any surveys sharing
    # this year - only the plotted points below vary by survey_id
    slope_col <- make.names(paste0("beta_t", year_i))
    S_i <- if (year_i == s$t1) x$dt_change$S_from else x$dt_change$S_to
    dt_lines <- data.table::copy(x$dt_mcmc)
    dt_lines[,
      log_rho_z0 := log(
        (S_i * get(slope_col)) / (exp(get(slope_col) * s$z1) - 1)
      )
    ]
  }
  n_lines_to_plot <- min(nrow(dt_lines), 100)
  dt_lines_sample <- dt_lines[sample(.N, n_lines_to_plot)]

  multi_survey <- data.table::uniqueN(dt_obs_i$survey_id) > 1

  p <- ggplot2::ggplot(
    dt_obs_i,
    if (multi_survey) {
      ggplot2::aes(z, log(rho_c), colour = survey_id)
    } else {
      ggplot2::aes(z, log(rho_c))
    }
  )
  p <- p +
    ggplot2::geom_abline(
      data = dt_lines_sample,
      ggplot2::aes(slope = .data[[slope_col]], intercept = log_rho_z0),
      alpha = 0.2,
      inherit.aes = FALSE
    ) +
    ggplot2::geom_jitter(width = 0.01, alpha = 0.5) +
    ggplot2::xlab("Depth, m") +
    ggplot2::ylab("log(Carbon density, kg C/m^3)")
  return(p)
}
