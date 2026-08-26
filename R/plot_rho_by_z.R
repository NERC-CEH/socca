#' Plot carbon density and fraction against depth for illustrative values
#'
#' Illustrative diagnostic plot, not driven by any fitted `socca_fit` -
#' defaults are for improved grassland (Levy et al. 2024e); pass a fitted
#' `S`/`beta` to visualize a specific result instead.
#'
#' @param S carbon stock, kg C/m^2
#' @param beta rate of decline of carbon density with depth
#' @param rho_fe fine-earth density, kg/m^3 (assumed constant with depth)
#' @param z1 the profile depth to consider, in m
#' @return a list of two `ggplot` objects, `p_rho` (density vs. depth) and
#'   `p_f` (carbon fraction vs. depth)
#' @export
plot_rho_by_z <- function(S = 9.87, beta = -5.68648, rho_fe = 1094, z1 = 0.8) {
  v_z <- seq(0, z1, by = 0.05)

  # invert the standard stock formula (S = rho_z0/beta * (exp(beta*z1) - 1),
  # used throughout this package) for rho_z0 given S and beta. Unlike
  # solving for beta given S and rho_z0 (which has no closed form, since
  # beta appears both linearly and inside the exponential), this direction
  # is plain algebra.
  rho_z0 <- S * beta / (exp(beta * z1) - 1)
  v_log_rho <- log(rho_z0) + beta * v_z
  v_f <- exp(v_log_rho) / rho_fe

  dt <- data.table::data.table(z = v_z, rho = exp(v_log_rho), f = v_f)

  p <- ggplot2::ggplot(dt, ggplot2::aes(z, rho))
  p <- p + ggplot2::geom_line()
  p <- p +
    ggplot2::geom_ribbon(
      ggplot2::aes(xmin = 0, xmax = z),
      fill = "blue",
      alpha = 0.5,
      orientation = "y"
    )
  p <- p +
    ggplot2::xlab("Depth, z (m)") +
    ggplot2::ylab("Carbon density (kg / m^3)")
  p <- p +
    ggplot2::annotate(
      "text",
      label = "area = carbon\nstock, S (kg / m^2)",
      x = 0.2,
      y = 15,
      size = 6,
      colour = "black"
    )
  p_rho <- p

  p <- ggplot2::ggplot(dt, ggplot2::aes(z, f))
  p <- p + ggplot2::geom_line()
  p <- p +
    ggplot2::xlab("Depth, z (m)") +
    ggplot2::ylab("Carbon fraction (kg C / kg fine earth)")
  p_f <- p
  list(p_rho = p_rho, p_f = p_f)
}
