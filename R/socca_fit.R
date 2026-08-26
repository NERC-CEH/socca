#' Create a new `socca_fit` object
#'
#' Internal constructor for `socca_fit` objects, the result of
#' [estimate_carbon_stock()]/[estimate_carbon_stock_change()]. One shared
#' class for both, distinguished by `settings$model` - not a modified
#' `socca` object (fitting returns a new object referencing the data it
#' was fit from, the same convention `lm()`/`stan_fit`/`brms` use).
#'
#' Deliberately holds posterior draws rather than a fixed list of
#' pre-built `ggplot`s: MCMC output can be large, and most fits only ever
#' need a handful of diagnostic views, if any. [plot.socca_fit()] builds
#' each view on demand instead.
#'
#' @param out The raw `BayesianTools` sampler output.
#' @param dt_mcmc Posterior draws (not prior), one row per draw, named
#'   columns matching `settings$v_names_p`.
#' @param dt_change For the change model only: one row per draw, `S_from`,
#'   `S_to`, `dS`. `NULL` for the single-survey model.
#' @param settings A list recording what produced this fit: `model`
#'   (`"single"` or `"dSu"`), `site_id`, `t` (single-survey) or `t1`/`t2`
#'   (change), `psi`, `z1`, `sigma`, `prior_type`, `n_iter`, `n_chains`,
#'   `thin`, `start`, `v_names_p`, `prior` (the `BayesianTools` prior
#'   object - draws from it can be regenerated on demand rather than
#'   stored), `rhat` (Gelman diagnostic, cheap enough to compute eagerly).
#' @param soc_ref The `socca` object this was fit from.
#' @return A `socca_fit` object.
#' @keywords internal
new_socca_fit <- function(out, dt_mcmc, dt_change = NULL, settings, soc_ref) {
  x <- list(
    out = out,
    dt_mcmc = dt_mcmc,
    dt_change = dt_change,
    settings = settings,
    soc_ref = soc_ref
  )
  class(x) <- c("socca_fit", "list")
  x
}

#' @export
#' @method print socca_fit
print.socca_fit <- function(x, ...) {
  s <- x$settings
  cat("<socca_fit> object -", x$soc_ref$dt_site$site, "\n")
  if (s$model == "single") {
    cat("model: single-survey, year", s$t, "\n")
  } else {
    cat(
      "model: change,",
      s$t1,
      "->",
      s$t2,
      "(",
      length(s$v_year_survey),
      "survey(s) fitted jointly )\n"
    )
  }
  cat("psi =", s$psi, ", prior_type =", s$prior_type, "\n")
  cat(nrow(x$dt_mcmc), "posterior draws, rhat:\n")
  print(s$rhat)
  invisible(x)
}

#' @export
#' @method summary socca_fit
summary.socca_fit <- function(object, ...) {
  s <- object$settings
  cat("Summary of <socca_fit> object -", object$soc_ref$dt_site$site, "\n")
  cat("---------------------------------\n")
  if (s$model == "single") {
    cat("S at year", s$t, ":\n")
    print(summary(exp(object$dt_mcmc$log_S)))
  } else {
    cat("S at year", s$t1, ":\n")
    print(summary(object$dt_change$S_from))
    cat("\nS at year", s$t2, ":\n")
    print(summary(object$dt_change$S_to))
    cat("\ndS (", s$t1, "->", s$t2, "):\n")
    print(summary(object$dt_change$dS))
  }
  invisible(object)
}

# Resolves `param` to a plottable numeric vector: a direct dt_mcmc/dt_change
# column, or exp(log_<param>) if that log-scale column exists instead (so
# e.g. param = "S" finds "log_S" and exponentiates it).
get_fit_values <- function(x, param) {
  if (param %in% names(x$dt_mcmc)) {
    return(x$dt_mcmc[[param]])
  }
  if (!is.null(x$dt_change) && param %in% names(x$dt_change)) {
    return(x$dt_change[[param]])
  }
  log_param <- paste0("log_", param)
  if (log_param %in% names(x$dt_mcmc)) {
    return(exp(x$dt_mcmc[[log_param]]))
  }
  stop(
    "unknown param '",
    param,
    "' - not a column of dt_mcmc/dt_change, ",
    "and no log_",
    param,
    " to exponentiate",
    call. = FALSE
  )
}

#' Plot diagnostic views of a `socca_fit`
#'
#' Builds one diagnostic view on demand, rather than the fixed list of
#' pre-built `ggplot`s an earlier design eagerly computed for every fit.
#'
#' @param x a `socca_fit` object
#' @param type one of `"trace"` (`BayesianTools`'s own MCMC trace plot),
#'   `"posterior"` (density of one parameter - `param` names it, any
#'   column of `dt_mcmc`/`dt_change`, or e.g. `"S"` to get `exp(log_S)`
#'   automatically; defaults to `"log_S"`/`exp()`'d for the single model,
#'   `"dS"` for the change model), `"trajectory"` (the full stock-over-time
#'   reconstruction with land-use shading - change model only), or
#'   `"depth"` (carbon density vs. depth, with sampled fitted lines -
#'   `param` selects the year for the change model, default `t1`)
#' @param param see `type`
#' @param n_samples_to_plot for `type = "trajectory"`/`"depth"`, how many
#'   draws to sample for the individual lines
#' @param ... unused
#' @return a `ggplot` object (or, for `type = "trace"`, whatever
#'   `BayesianTools::plot.mcmcSampler()` returns)
#' @export
#' @method plot socca_fit
plot.socca_fit <- function(
  x,
  type = c("trace", "posterior", "trajectory", "depth"),
  param = NULL,
  n_samples_to_plot = 50,
  ...
) {
  type <- match.arg(type)
  s <- x$settings

  if (type == "trace") {
    return(plot(x$out, start = s$start, thin = s$thin))
  }

  if (type == "posterior") {
    if (is.null(param)) {
      param <- if (s$model == "single") "S" else "dS"
    }
    dt_plot <- data.table::data.table(value = get_fit_values(x, param))
    p <- ggplot2::ggplot(dt_plot, ggplot2::aes(value))
    p <- p +
      ggplot2::geom_histogram(ggplot2::aes(y = ggplot2::after_stat(density)))
    p <- p + ggplot2::geom_density(alpha = 0.2)
    p <- p + ggplot2::xlab(param)
    return(p)
  }

  if (type == "trajectory") {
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

    p <- ggplot2::ggplot(
      dt_traj[dt_traj$draw %in% i_sampled, ],
      ggplot2::aes(year, S, group = draw, colour = factor(draw))
    )
    p <- p +
      ggplot2::geom_rect(
        data = dt_seg,
        ggplot2::aes(xmin = year_from - 0.5, xmax = year_to + 0.5, fill = u),
        ymin = -Inf,
        ymax = Inf,
        alpha = 0.3,
        inherit.aes = FALSE
      )
    p <- p +
      ggplot2::geom_vline(xintercept = c(s$t1, s$t2), linetype = "dashed")
    p <- p + ggplot2::geom_line() + ggplot2::guides(colour = "none")
    p <- p + ggplot2::facet_wrap(~source)
    p <- p +
      ggplot2::xlab("Year") +
      ggplot2::ylab(latex2exp::TeX("$S_t$", italic = TRUE)) +
      ggplot2::labs(fill = "Land use")
    return(p)
  }

  if (type == "depth") {
    year_i <- if (is.null(param)) {
      if (s$model == "single") s$t else s$t1
    } else {
      as.numeric(param)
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
      )
    p <- p + ggplot2::geom_jitter(width = 0.01, alpha = 0.5)
    p <- p +
      ggplot2::xlab("Depth, m") +
      ggplot2::ylab("log(Carbon density, kg C/m^3)")
    return(p)
  }
}
