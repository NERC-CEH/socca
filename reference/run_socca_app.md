# Launch the socca Shiny app

A standalone, single-session tool: build a `socca` object from raw
survey data (or load a bundled example), then estimate carbon stock or
stock change. Nothing persists between sessions except what's explicitly
downloaded.

## Usage

``` r
run_socca_app(...)
```

## Arguments

- ...:

  passed on to
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html) (e.g.
  `port`, `launch.browser`)

## Value

the value of
[`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html)
