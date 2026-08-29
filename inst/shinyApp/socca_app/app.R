library(socca)
library(shiny)
library(shinydashboard)
library(shinyjs)
library(shinycssloaders)

source("mod_build_socca.R", local = TRUE)
source("mod_estimate.R", local = TRUE)

ui <- dashboardPage(
  skin = "green",
  dashboardHeader(title = "socca"),
  dashboardSidebar(
    sidebarMenu(
      id = "tabs",
      menuItem("Build a socca object", tabName = "build", icon = icon("table")),
      menuItem(
        "Estimate carbon stock",
        tabName = "estimate",
        icon = icon("chart-line")
      )
    ),
    tags$ul(
      class = "sidebar-menu",
      tags$li(
        actionLink("exit_app", tagList(icon("power-off"), tags$span("Exit")))
      )
    )
  ),
  dashboardBody(
    shinyjs::useShinyjs(),
    tags$style(HTML(
      "
      .sidebar-menu a.disabled {
        color: #999 !important;
        background-color: #e6e6e6 !important;
        cursor: not-allowed !important;
        pointer-events: none !important;
        opacity: 0.6 !important;
      }
      "
    )),
    tabItems(
      tabItem(tabName = "build", mod_build_socca_ui("build_socca")),
      tabItem(tabName = "estimate", mod_estimate_ui("estimate"))
    )
  )
)

server <- function(input, output, session) {
  rv_shared <- reactiveValues(soc = NULL, fit = NULL)

  shinyjs::disable(selector = "a[data-value='estimate']")

  mod_build_socca_server(
    "build_socca",
    rv_shared = rv_shared,
    parent_session = session
  )
  mod_estimate_server("estimate", rv_shared = rv_shared)

  observeEvent(rv_shared$soc, {
    if (!is.null(rv_shared$soc)) {
      shinyjs::enable(selector = "a[data-value='estimate']")
    }
  })

  observeEvent(input$exit_app, {
    stopApp()
  })
}

shinyApp(ui, server)
