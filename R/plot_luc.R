#' Plot a site's land-use history
#'
#' Plots `soc$dt_landuse`'s land-use history, with survey dates
#' (`soc$dt_core$year`) marked - needs no MCMC fit, useful immediately
#' after constructing a `socca` object as a pre-fit sanity check (does the
#' recorded land-use history actually cover the survey years?).
#'
#' @param soc a `socca` object, with a non-`NULL` `dt_landuse`
#' @return a `ggplot` object
#' @export
plot_luc <- function(soc) {
  if (is.null(soc$dt_landuse)) {
    stop("`soc` has no `dt_landuse` to plot", call. = FALSE)
  }
  dt_seg <- get_u_segments(soc$dt_landuse)
  v_year_survey <- sort(unique(soc$dt_core$year))

  p <- ggplot2::ggplot(dt_seg)
  p <- p +
    ggplot2::geom_rect(
      ggplot2::aes(
        xmin = year_from,
        xmax = year_to + 1,
        ymin = 0,
        ymax = 1,
        fill = u
      )
    )
  p <- p + ggplot2::geom_vline(xintercept = v_year_survey, linetype = "dashed")
  p <- p +
    ggplot2::xlab("Year") +
    ggplot2::labs(fill = "Land use") +
    ggplot2::theme(
      axis.title.y = ggplot2::element_blank(),
      axis.text.y = ggplot2::element_blank(),
      axis.ticks.y = ggplot2::element_blank()
    )
  p
}
