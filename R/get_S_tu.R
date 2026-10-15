#' Build the log-likelihood parameter-name vector for the change model
#'
#' The single source of truth for `estimate_carbon_stock_change()`'s
#' `v_theta` naming/ordering, shared with [make_loglik_dSu()] so they
#' cannot drift apart. `beta` is indexed by year (shared across any
#' surveys that fall in the same year); `gamma` is indexed by survey
#' (`survey_id`), since it represents each survey's own systematic
#' measurement bias, not a property of the true stock or profile shape -
#' two surveys sharing a year get independent `gamma`s. Names use the
#' actual year/`survey_id` label, sanitized with [make.names()], rather
#' than a positional index, since `gamma` can genuinely outnumber `beta`
#' and `survey_id`s aren't a clean sequence.
#' @param n_u number of distinct canonical land-use categories at this site
#' @param v_year distinct years used for fitting (indexes `beta`)
#' @param v_survey_id distinct survey_ids used for fitting (indexes `gamma`)
#' @keywords internal
get_v_names_p_dSu <- function(n_u, v_year, v_survey_id) {
  c(
    "log_S_t1",
    paste0("log_S_eq_u", seq_len(n_u)),
    make.names(paste0("beta_t", v_year)),
    make.names(paste0("gamma_s", v_survey_id)),
    "k"
  )
}

#' Calculate carbon stock over a site's land-use history
#'
#' `log_S_t1` (the stock at the very first chronological year of
#' `dt_landuse`) is a free parameter decoupled from any land-use category's
#' equilibrium - it is not assumed that the true initial stock equals the
#' equilibrium of the land use in place at the time, only that the
#' equilibrium is informative as a prior for it. The first chronological
#' segment (up to the first land-use change, if any) is held flat at
#' `S_t1` for its entire duration: with no information about how long that
#' land use had already been in place before the record starts, there is
#' no valid elapsed time to apply the exponential-approach-to-equilibrium
#' formula within this segment. Later segments (from the first land-use
#' change onward) do move toward their category's equilibrium as usual.
#'
#' @param dt_landuse a `socca` object's `dt_landuse` table (`year`, `u`,
#'   `i_u`, one row per year)
#' @param log_S_t1 scalar log stock at the very first chronological year of
#'   `dt_landuse` - a free baseline parameter, decoupled from any land-use
#'   category's equilibrium (contrast `v_logS_eq_u`)
#' @param v_logS_eq_u a length-n_u vector of log-equilibrium stock, one
#'   genuine value per land-use category (`i_u` = 1..n_u) - the value each
#'   segment of that category moves exponentially toward over time,
#'   including a first-category segment that recurs later in the series
#' @param k rate constant
#' @keywords internal
get_S_tu <- function(dt_landuse, log_S_t1, v_logS_eq_u, k = 0.0167) {
  # dt_landuse is assumed already sorted by year (guaranteed by pad_data())
  v_i_u <- dt_landuse$i_u
  n_years <- nrow(dt_landuse)
  v_S_eq <- exp(v_logS_eq_u[v_i_u])
  v_S <- numeric(n_years)
  v_S[1] <- exp(log_S_t1)
  decay <- exp(-k)

  # the first chronological segment is held flat at S_t1 for its entire
  # duration: with no information about how long that land use had already
  # been in place before the record starts, there is no valid elapsed time
  # to apply the exponential-approach-to-equilibrium formula within this
  # segment
  seg1_len <- which(v_i_u != v_i_u[1])[1] - 1
  if (is.na(seg1_len)) {
    seg1_len <- n_years # the whole series is a single segment
  }
  if (seg1_len > 1) {
    v_S[2:seg1_len] <- v_S[1]
  }
  if (seg1_len < n_years) {
    for (i in (seg1_len + 1):n_years) {
      v_S[i] <- v_S_eq[i] - (v_S_eq[i] - v_S[i - 1]) * decay
    }
  }
  dt_out <- data.table::data.table(year = dt_landuse$year, S = v_S)
  data.table::setkey(dt_out, year) # get_loglik_dSu()'s year-matching relies on this
  dt_out
}

#' Vectorized [get_S_tu()] over many parameter draws at once
#'
#' Computes the predicted stock at every year in `dt_landuse` for many
#' parameter draws at once (e.g. an MCMC posterior sample), rather than one
#' draw at a time. The recursion `S_j = S_eq - (S_eq - S_{j-1}) * exp(-k)`,
#' by which stock moves exponentially toward equilibrium each year, has an
#' exact closed form within any contiguous run of the same land-use
#' category ("segment") in `dt_landuse`: at offset j years into a segment,
#' `S(j) = S_eq - (S_eq - S_entry) * exp(-k*j)`. Looping over segments (few
#' - real land-use transitions, not years or draws) and vectorizing that
#' closed form across all draws avoids looping [get_S_tu()]'s per-year R
#' loop once per draw, which does not scale to thousands of posterior
#' draws.
#'
#' @param dt_landuse a `socca` object's `dt_landuse` table (`year`, `u`,
#'   `i_u`, one row per year, complete annual sequence)
#' @param v_log_S_t1 a length-n_draws vector of log stock at the very first
#'   chronological segment (S_entry for segment 1), decoupled from any
#'   land-use's equilibrium (contrast `m_logS_eq_u`)
#' @param m_logS_eq_u an (n_draws x n_u) matrix of log-equilibrium-stock
#'   draws, column j giving land-use category j's (`i_u` = j) equilibrium
#'   stock for each draw - genuine for every category, including whichever
#'   is chronologically first
#' @param v_k a length-n_draws vector of k (rate constant) draws
#' @return a long data table with columns year, draw, S
#' @keywords internal
get_S_tu_draws <- function(dt_landuse, v_log_S_t1, m_logS_eq_u, v_k) {
  dt_landuse <- data.table::copy(dt_landuse)
  data.table::setorder(dt_landuse, year)
  n_draws <- nrow(m_logS_eq_u)
  stopifnot(length(v_k) == n_draws, length(v_log_S_t1) == n_draws)

  dt_landuse[, seg := data.table::rleid(i_u)]
  v_years <- dt_landuse$year
  n_years <- length(v_years)
  m_S <- matrix(NA_real_, nrow = n_years, ncol = n_draws)

  v_seg <- dt_landuse$seg
  v_i_u <- dt_landuse$i_u
  S_prev_end <- NULL # end-of-segment S (length n_draws), from the prior segment
  for (s in unique(v_seg)) {
    idx <- which(v_seg == s)
    u_s <- v_i_u[idx[1]]
    S_eq_s <- exp(m_logS_eq_u[, u_s, drop = TRUE]) # length n_draws
    len_s <- length(idx)

    if (is.null(S_prev_end)) {
      # first chronological segment: starts at, and is held flat at for its
      # entire duration, the dedicated, decoupled t1 stock - not forced to
      # equal this (or any) segment's own equilibrium, and never moved
      # toward it, since there is no valid elapsed time to apply the
      # exponential-approach-to-equilibrium formula within this segment
      # (see get_S_tu()'s equivalent handling and its rationale)
      S_entry_s <- exp(v_log_S_t1)
      m_seg <- matrix(S_entry_s, nrow = n_draws, ncol = len_s) # n_draws x len_s
    } else {
      # one year's exponential step toward the new equilibrium, applied at
      # the transition itself, using the previous segment's final value
      S_entry_s <- S_eq_s - (S_eq_s - S_prev_end) * exp(-v_k)
      offsets <- 0:(len_s - 1)
      m_decay <- outer(v_k, offsets, function(k, j) exp(-k * j)) # n_draws x len_s
      m_seg <- S_eq_s - (S_eq_s - S_entry_s) * m_decay # n_draws x len_s
    }
    m_S[idx, ] <- t(m_seg)

    S_prev_end <- m_seg[, len_s]
  }

  data.table::data.table(
    year = rep(v_years, times = n_draws),
    draw = rep(seq_len(n_draws), each = n_years),
    S = as.vector(m_S)
  )
}

#' Collapse an annual land-use series into contiguous same-land-use runs
#'
#' Collapses `dt_landuse` (one row per year) into one row per contiguous
#' same-land-use run ("segment"), giving the year range and land-use
#' identity of each. Used to draw a background per land-use period on a
#' stock-over-time plot.
#'
#' @param dt_landuse a `socca` object's `dt_landuse` table (`year`, `u`,
#'   `i_u`)
#' @return a data table with columns `seg`, `u`, `i_u`, `year_from`,
#'   `year_to`
#' @keywords internal
get_u_segments <- function(dt_landuse) {
  dt_landuse <- data.table::copy(dt_landuse)
  data.table::setorder(dt_landuse, year)
  dt_landuse[, seg := data.table::rleid(i_u)]
  dt_landuse[,
    list(
      u = u[1],
      i_u = i_u[1],
      year_from = min(year),
      year_to = max(year)
    ),
    by = seg
  ]
}

#' Identify stock parameters with no directly-informing survey
#'
#' Identifies which [get_S_tu()]-family stock parameters (`log_S_t1`, and
#' each land-use category's `log_S_eq_u{j}`) have zero directly-informing
#' surveys, given the real land-use segment structure in `dt_landuse` and
#' the actual survey years - a necessary (not sufficient) identifiability
#' diagnostic. Not an error: an unsupported parameter's posterior will
#' simply track its prior (e.g. a rare/non-recurring land use never itself
#' surveyed while active, or no survey inside the very first segment). A
#' survey landing in the first segment supports `log_S_t1` only, not that
#' segment's category's own equilibrium - the first segment never reads
#' `v_logS_eq_u`/`m_logS_eq_u` at all (see [get_S_tu()]/[get_S_tu_draws()]).
#'
#' @param dt_landuse a `socca` object's `dt_landuse` table (`year`, `i_u`)
#' @param v_year_survey sorted vector of unique survey years
#' @param n_u number of land-use categories
#' @return character vector of unsupported parameter names, `character(0)`
#'   if every stock parameter has at least one supporting survey
#' @keywords internal
get_unsupported_stock_dSu <- function(dt_landuse, v_year_survey, n_u) {
  dt_landuse <- data.table::copy(dt_landuse)
  data.table::setorder(dt_landuse, year)
  v_seg <- data.table::rleid(dt_landuse$i_u)
  idx <- match(v_year_survey, dt_landuse$year)
  v_seg_svy <- v_seg[idx]
  v_i_u_svy <- dt_landuse$i_u[idx]

  is_non_first <- v_seg_svy != 1
  v_u_unsupported <- setdiff(seq_len(n_u), v_i_u_svy[is_non_first])
  c(
    if (!(1 %in% v_seg_svy)) "log_S_t1",
    if (length(v_u_unsupported) > 0) paste0("log_S_eq_u", v_u_unsupported)
  )
}
