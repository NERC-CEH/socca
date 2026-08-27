# Vectorized [`get_S_tu()`](https://nerc-ceh.github.io/socca/reference/get_S_tu.md) over many parameter draws at once

Computes the predicted stock at every year in `dt_landuse` for many
parameter draws at once (e.g. an MCMC posterior sample), rather than one
draw at a time. The recursion `S_j = S_eq - (S_eq - S_{j-1}) * exp(-k)`,
by which stock moves exponentially toward equilibrium each year, has an
exact closed form within any contiguous run of the same land-use
category ("segment") in `dt_landuse`: at offset j years into a segment,
`S(j) = S_eq - (S_eq - S_entry) * exp(-k*j)`. Looping over segments (few

- real land-use transitions, not years or draws) and vectorizing that
  closed form across all draws avoids looping
  [`get_S_tu()`](https://nerc-ceh.github.io/socca/reference/get_S_tu.md)'s
  per-year R loop once per draw, which does not scale to thousands of
  posterior draws.

## Usage

``` r
get_S_tu_draws(dt_landuse, v_log_S_t1, m_logS_eq_u, v_k)
```

## Arguments

- dt_landuse:

  a `socca` object's `dt_landuse` table (`year`, `u`, `i_u`, one row per
  year, complete annual sequence)

- v_log_S_t1:

  a length-n_draws vector of log stock at the very first chronological
  segment (S_entry for segment 1), decoupled from any land-use's
  equilibrium (contrast `m_logS_eq_u`)

- m_logS_eq_u:

  an (n_draws x n_u) matrix of log-equilibrium-stock draws, column j
  giving land-use category j's (`i_u` = j) equilibrium stock for each
  draw - genuine for every category, including whichever is
  chronologically first

- v_k:

  a length-n_draws vector of k (rate constant) draws

## Value

a long data table with columns year, draw, S
