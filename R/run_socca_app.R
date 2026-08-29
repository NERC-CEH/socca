#' Launch the socca Shiny app
#'
#' A standalone, single-session tool: build a `socca` object from raw
#' survey data (or load a bundled example), then estimate carbon stock or
#' stock change. Nothing persists between sessions except what's
#' explicitly downloaded.
#'
#' @param ... passed on to [shiny::runApp()] (e.g. `port`, `launch.browser`)
#' @return the value of [shiny::runApp()]
#' @export
run_socca_app <- function(...) {
  .check_suggests(
    c("shiny", "shinydashboard", "shinyjs", "shinycssloaders", "units"),
    context = "the socca Shiny app"
  )

  appDir <- system.file("shinyApp", "socca_app", package = "socca")
  if (appDir == "") {
    stop(
      "Could not find app directory. Try re-installing `socca`.",
      call. = FALSE
    )
  }

  shiny::runApp(appDir, display.mode = "normal", ...)
}
