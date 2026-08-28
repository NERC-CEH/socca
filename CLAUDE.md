# Working in this repo

## Before committing

1.  `air format .` — the repo’s formatting standard. CI
    (`.github/workflows/format-suggest.yaml`) only *suggests* formatting
    on PRs via comments, it never auto-commits, so this must be run
    locally.
2.  `devtools::test()`, then `devtools::check()` — expect 0 errors, 0
    warnings. A “checking for future file timestamps … NOTE / unable to
    verify current time” is a known, benign network-flakiness false
    positive (an external time-check call `R CMD check` makes), not a
    real issue — safe to ignore, not worth chasing.

## Reproducibility

Any code that runs MCMC fitting (vignettes, tests) should
`set.seed(586)` — the established convention throughout this project.
Without it, results (and anything narrated about them) can shift on
every re-render.

## Vignettes

- Built with Quarto (`VignetteBuilder: quarto`), rendered via
  `quarto render vignettes/<name>.qmd`. Clean up `*_cache/`, `*_files/`,
  and `*.html` in `vignettes/` (already covered by
  `.gitignore`/`.Rbuildignore`) before running `devtools::check()`,
  which rebuilds them fresh as part of the check.
- **Audience is statisticians and soil scientists, not programmers.**
  Avoid computer-science/software-engineering jargon in vignette prose —
  “factory function”, “closure”, “free variables”, etc. — even where
  it’s the technically accurate term. Explain mechanisms in plain,
  operational language instead (“you give it the data once, and it hands
  back a ready-to-use function that already has that data built in”).
  This distinction doesn’t apply to internal roxygen docs
  (`@keywords internal` functions) — those are genuinely
  developer-facing, and precise terminology there is fine.
- When a live-fitted number changes (e.g. after a prior/model change),
  re-render and re-check every vignette’s prose against the actual new
  output — don’t assume a claim still holds just because the code didn’t
  change. Watch particularly for narrative claims about a *shape*
  (e.g. “increases with X”) built from a small number of MCMC-estimated
  points — that shape can be genuinely unstable at low iteration counts
  even when each individual point looks converged; prefer describing the
  real, robust effect over a precise curve that might not survive the
  next re-render.

## Documentation site

The pkgdown site deploys automatically via GitHub Actions
(`.github/workflows/pkgdown.yaml`) on every push to `main`. Never commit
`docs/` manually — it’s gitignored deliberately, so the published site
can’t drift out of sync with source.
