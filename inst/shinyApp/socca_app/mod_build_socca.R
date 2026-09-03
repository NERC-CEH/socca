# Phase 1: build a socca object from raw data, in 7 steps. Architecture
# mirrors metamet's mod_metadata_maker.R - one module, one reactiveValues
# bag (rv), one go_to(n) helper showing/hiding shinyjs::hidden() step divs.
# socca() itself is called exactly once, at step 7's "Build object" button.

# Field metadata driving step 2's mapping UI and step 7's table-splitting.
# "table" says which of dt_obs/dt_core/dt_site the field belongs to.
dt_build_fields <- data.table::data.table(
  field = c(
    "core_id",
    "z",
    "d",
    "rho_fe",
    "rho_c",
    "f_obs",
    "year",
    "land_use",
    "land_use_sub",
    "loc_id",
    "survey_id",
    "site_id",
    "site",
    "study",
    "region",
    "lon",
    "lat"
  ),
  table = c(
    rep("dt_obs", 6),
    rep("dt_core", 5),
    rep("dt_site", 6)
  ),
  required = c(
    TRUE,
    TRUE,
    TRUE,
    FALSE,
    FALSE,
    FALSE,
    TRUE,
    TRUE,
    FALSE,
    FALSE,
    FALSE,
    TRUE,
    TRUE,
    TRUE,
    FALSE,
    FALSE,
    FALSE
  ),
  description = c(
    "core/sample identifier",
    "depth of interval midpoint (not upper/lower edge)",
    "interval thickness",
    "fine-earth bulk density",
    "carbon density",
    "carbon fraction",
    "survey year",
    "land use (raw text)",
    "land use, finer detail",
    "sampling location within site",
    "sampling occasion (if >1 per year)",
    "site identifier",
    "site name",
    "study/survey name",
    "region",
    "longitude",
    "latitude"
  )
)

safe_id <- function(prefix, x) {
  paste0(prefix, gsub("[^A-Za-z0-9_]", "_", x))
}

mod_build_socca_ui <- function(id) {
  ns <- NS(id)
  tagList(
    div(
      id = ns("step1"),
      h3("Step 1: Load data"),
      radioButtons(
        ns("source"),
        "How would you like to start?",
        choices = c(
          "Upload my own CSV file" = "upload",
          "Use bundled example data" = "example",
          "I already have a socca object (.rds)" = "existing"
        )
      ),
      conditionalPanel(
        condition = "input.source == 'upload'",
        ns = ns,
        fileInput(ns("file_csv"), "Choose a CSV file", accept = ".csv")
      ),
      conditionalPanel(
        condition = "input.source == 'example'",
        ns = ns,
        p("A small, real, four-site slice of soil-carbon survey data."),
        actionButton(ns("use_example"), "Load example data")
      ),
      conditionalPanel(
        condition = "input.source == 'existing'",
        ns = ns,
        fileInput(
          ns("file_rds"),
          "Choose a socca object (.rds)",
          accept = ".rds"
        )
      ),
      uiOutput(ns("preview_raw_ui")),
      uiOutput(ns("next_1_ui"))
    ),
    shinyjs::hidden(div(
      id = ns("step2"),
      h3("Step 2: Map columns"),
      p("Match each field socca needs to a column in your file."),
      uiOutput(ns("mapping_ui")),
      actionButton(ns("back_2"), "Back"),
      uiOutput(ns("next_2_ui"))
    )),
    shinyjs::hidden(div(
      id = ns("step3"),
      h3("Step 3: Map land use to socca's vocabulary"),
      p(
        "Every distinct land-use value in your file must be assigned to one of: ",
        paste(socca:::u_levels, collapse = ", "),
        "."
      ),
      uiOutput(ns("u_map_ui")),
      actionButton(ns("back_3"), "Back"),
      actionButton(ns("next_3"), "Continue")
    )),
    shinyjs::hidden(div(
      id = ns("step4"),
      h3("Step 4: Units"),
      p("Choose the unit each mapped column is actually recorded in."),
      uiOutput(ns("units_ui")),
      uiOutput(ns("derived_note_ui")),
      actionButton(ns("back_4"), "Back"),
      actionButton(ns("next_4"), "Continue")
    )),
    shinyjs::hidden(div(
      id = ns("step5"),
      h3("Step 5: Select scope"),
      uiOutput(ns("site_select_ui")),
      uiOutput(ns("u_select_ui")),
      tableOutput(ns("scope_preview")),
      actionButton(ns("back_5"), "Back"),
      uiOutput(ns("next_5_ui"))
    )),
    shinyjs::hidden(div(
      id = ns("step6"),
      h3("Step 6: Land-use history (optional)"),
      p("Only needed if you want to estimate change in stock over time."),
      radioButtons(
        ns("has_landuse"),
        NULL,
        choices = c(
          "Yes, I can provide a land-use history" = "yes",
          "No / skip - single point-in-time estimate only" = "no"
        ),
        selected = "no"
      ),
      conditionalPanel(
        condition = "input.has_landuse == 'yes'",
        ns = ns,
        uiOutput(ns("landuse_rows_ui")),
        actionButton(ns("add_landuse_row"), "Add row"),
        uiOutput(ns("landuse_coverage_ui")),
        plotOutput(ns("landuse_preview"), height = "150px")
      ),
      actionButton(ns("back_6"), "Back"),
      actionButton(ns("next_6"), "Continue")
    )),
    shinyjs::hidden(div(
      id = ns("step7"),
      h3("Step 7: Review & build"),
      verbatimTextOutput(ns("review_summary")),
      actionButton(ns("build_object"), "Build object", class = "btn-primary"),
      uiOutput(ns("build_result_ui")),
      actionButton(ns("back_7"), "Back"),
      actionButton(ns("restart"), "Start over")
    ))
  )
}

mod_build_socca_server <- function(id, rv_shared, parent_session) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns

    go_to <- function(n) {
      for (i in 1:7) {
        this_id <- ns(paste0("step", i))
        if (i == n) {
          shinyjs::show(id = this_id, asis = TRUE)
        } else {
          shinyjs::hide(id = this_id, asis = TRUE)
        }
      }
    }

    rv <- reactiveValues(
      dt_raw = NULL,
      dt_mapped = NULL,
      dt_scope = NULL,
      map = list(),
      u_map = list(),
      units = list(),
      derived = NULL,
      dt_landuse_rows = NULL,
      n_landuse_rows = 0,
      soc = NULL,
      warnings = character(0)
    )

    # ---- Step 1: load data ----
    observeEvent(input$file_csv, {
      req(input$file_csv)
      rv$dt_raw <- tryCatch(
        data.table::fread(input$file_csv$datapath),
        error = function(e) {
          showNotification(
            paste("Could not read file:", conditionMessage(e)),
            type = "error"
          )
          NULL
        }
      )
    })

    observeEvent(input$use_example, {
      rv$dt_raw <- data.table::copy(socca::dt_soilc_examples)
    })

    observeEvent(input$file_rds, {
      req(input$file_rds)
      obj <- tryCatch(readRDS(input$file_rds$datapath), error = function(e) {
        NULL
      })
      if (is.null(obj) || !inherits(obj, "socca")) {
        showNotification("That file isn't a socca object.", type = "error")
        return(invisible())
      }
      rv_shared$soc <- obj
      showNotification(
        "socca object loaded - continuing to Estimate.",
        type = "message"
      )
      updateTabItems(parent_session, "tabs", "estimate")
    })

    output$preview_raw_ui <- renderUI({
      req(rv$dt_raw)
      tagList(
        h4("Preview (first 10 rows)"),
        tableOutput(ns("preview_raw"))
      )
    })
    output$preview_raw <- renderTable(utils::head(rv$dt_raw, 10))

    output$next_1_ui <- renderUI({
      req(rv$dt_raw)
      actionButton(ns("next_1"), "Continue")
    })
    observeEvent(input$next_1, go_to(2))

    # ---- Step 2: map columns ----
    output$mapping_ui <- renderUI({
      req(rv$dt_raw)
      v_raw_names <- names(rv$dt_raw)
      tagList(lapply(seq_len(nrow(dt_build_fields)), function(i) {
        this_field <- dt_build_fields$field[i]
        this_required <- dt_build_fields$required[i]
        this_desc <- dt_build_fields$description[i]
        this_default <- if (this_field %in% v_raw_names) this_field else ""
        this_input_id <- paste0("map_", this_field)
        fluidRow(
          column(
            3,
            strong(this_field),
            if (this_required) tags$span(" *", style = "color: red;")
          ),
          column(4, this_desc),
          column(
            5,
            selectInput(
              ns(this_input_id),
              NULL,
              choices = c("- Skip -" = "", v_raw_names),
              selected = this_default
            ),
            textOutput(ns(paste0("preview_", this_field)))
          )
        )
      }))
    })

    lapply(dt_build_fields$field, function(this_field) {
      this_input_id <- paste0("map_", this_field)
      this_output_id <- paste0("preview_", this_field)
      output[[this_output_id]] <- renderText({
        this_col <- input[[this_input_id]]
        req(rv$dt_raw)
        if (is.null(this_col) || identical(this_col, "")) {
          return("")
        }
        v_vals <- rv$dt_raw[[this_col]]
        v_sample <- utils::head(v_vals[!is.na(v_vals)], 3)
        if (is.numeric(v_sample)) {
          v_sample <- signif(v_sample, 3)
        }
        paste("e.g.", paste(v_sample, collapse = ", "))
      })
    })

    output$next_2_ui <- renderUI({
      actionButton(ns("next_2"), "Continue")
    })
    observeEvent(input$back_2, go_to(1))

    observeEvent(input$next_2, {
      v_map <- setNames(
        lapply(dt_build_fields$field, function(f) input[[paste0("map_", f)]]),
        dt_build_fields$field
      )
      v_map <- v_map[
        !vapply(v_map, function(x) is.null(x) || identical(x, ""), logical(1))
      ]

      v_missing_required <- setdiff(
        dt_build_fields$field[dt_build_fields$required],
        names(v_map)
      )
      n_obs3 <- length(intersect(c("rho_fe", "rho_c", "f_obs"), names(v_map)))
      if (length(v_missing_required) > 0 || n_obs3 < 2) {
        showNotification(
          paste0(
            if (length(v_missing_required) > 0) {
              paste(
                "Missing required field(s):",
                paste(v_missing_required, collapse = ", "),
                ". "
              )
            } else {
              ""
            },
            if (n_obs3 < 2) {
              "At least 2 of rho_fe/rho_c/f_obs must be mapped."
            } else {
              ""
            }
          ),
          type = "warning"
        )
        return(invisible())
      }

      rv$map <- v_map
      dt_mapped <- rv$dt_raw[, unlist(v_map), with = FALSE]
      data.table::setnames(dt_mapped, unlist(v_map), names(v_map))
      rv$dt_mapped <- dt_mapped
      go_to(3)
    })

    # ---- Step 3: map land use to canonical vocabulary ----
    output$u_map_ui <- renderUI({
      req(rv$dt_mapped)
      v_raw_u <- sort(unique(as.character(rv$dt_mapped$land_use)))
      tagList(lapply(v_raw_u, function(this_val) {
        this_n <- sum(rv$dt_mapped$land_use == this_val)
        this_default <- if (tolower(this_val) %in% socca:::u_levels) {
          tolower(this_val)
        } else {
          socca:::u_levels[1]
        }
        fluidRow(
          column(6, paste0('"', this_val, '" (', this_n, " rows)")),
          column(
            6,
            selectInput(
              ns(safe_id("u_", this_val)),
              NULL,
              choices = socca:::u_levels,
              selected = this_default
            )
          )
        )
      }))
    })

    observeEvent(input$back_3, go_to(2))
    observeEvent(input$next_3, {
      v_raw_u <- sort(unique(as.character(rv$dt_mapped$land_use)))
      v_u_map <- setNames(
        lapply(v_raw_u, function(x) input[[safe_id("u_", x)]]),
        v_raw_u
      )
      if (any(vapply(v_u_map, is.null, logical(1)))) {
        showNotification(
          "Every land-use value must be assigned.",
          type = "warning"
        )
        return(invisible())
      }
      rv$u_map <- v_u_map
      rv$dt_mapped[, u := unlist(v_u_map[as.character(land_use)])]
      go_to(4)
    })

    # ---- Step 4: units ----
    v_unit_fields <- reactive({
      req(rv$dt_mapped)
      intersect(c("z", "d", "rho_fe", "rho_c", "f_obs"), names(rv$dt_mapped))
    })

    output$units_ui <- renderUI({
      tagList(lapply(v_unit_fields(), function(this_field) {
        this_choices <- socca:::get_unit_choices(this_field)
        fluidRow(
          column(4, strong(this_field)),
          column(
            8,
            selectInput(
              ns(paste0("unit_", this_field)),
              NULL,
              choices = this_choices,
              selected = this_choices[1]
            )
          )
        )
      }))
    })

    observeEvent(input$back_4, go_to(3))
    observeEvent(input$next_4, {
      for (this_field in v_unit_fields()) {
        this_unit <- input[[paste0("unit_", this_field)]]
        rv$dt_mapped[[this_field]] <- socca:::convert_to_canonical(
          rv$dt_mapped[[this_field]],
          this_unit
        )
      }

      out <- socca:::derive_missing_obs_col(
        rv$dt_mapped,
        has_rho_fe = "rho_fe" %in% names(rv$dt_mapped),
        has_rho_c = "rho_c" %in% names(rv$dt_mapped),
        has_f_obs = "f_obs" %in% names(rv$dt_mapped)
      )
      rv$dt_mapped <- out$dt_obs
      rv$derived <- out$derived
      go_to(5)
    })

    output$derived_note_ui <- renderUI({
      if (!is.null(rv$derived)) {
        p(
          strong(rv$derived),
          " will be calculated from the other two mapped columns, since it wasn't mapped itself."
        )
      }
    })

    # ---- Step 5: select scope ----
    output$site_select_ui <- renderUI({
      req(rv$dt_mapped)
      selectInput(
        ns("site_id"),
        "Site",
        choices = sort(unique(rv$dt_mapped$site_id))
      )
    })

    dt_site_u <- reactive({
      req(rv$dt_mapped, input$site_id)
      rv$dt_mapped[site_id == input$site_id, .N, by = u]
    })

    output$u_select_ui <- renderUI({
      req(dt_site_u())
      if (nrow(dt_site_u()) <= 1) {
        return(p(
          "This site has a single land use - nothing further to narrow."
        ))
      }
      tagList(
        renderTable(dt_site_u())(),
        p(
          "This site spans more than one land use - real subplot heterogeneity, ",
          "not a data error. Narrowing to one is recommended if you plan to use ",
          "land-use-specific results, but not required."
        ),
        selectInput(
          ns("u_scope"),
          "Land use to include",
          choices = c("Keep all (mixed)" = "", sort(unique(dt_site_u()$u)))
        )
      )
    })

    dt_scope_reactive <- reactive({
      req(rv$dt_mapped, input$site_id)
      dt <- rv$dt_mapped[site_id == input$site_id]
      if (!is.null(input$u_scope) && !identical(input$u_scope, "")) {
        dt <- dt[u == input$u_scope]
      }
      dt
    })

    output$scope_preview <- renderTable({
      utils::head(dt_scope_reactive(), 6)
    })

    output$next_5_ui <- renderUI({
      req(dt_scope_reactive())
      actionButton(ns("next_5"), "Continue")
    })
    observeEvent(input$back_5, go_to(4))
    observeEvent(input$next_5, {
      rv$dt_scope <- dt_scope_reactive()
      go_to(6)
    })

    # ---- Step 6: land-use history (optional) ----
    observeEvent(rv$dt_scope, {
      req(rv$dt_scope)
      dt_seed <- unique(rv$dt_scope[, list(year, u)])
      data.table::setorder(dt_seed, year)
      rv$dt_landuse_rows <- dt_seed
      rv$n_landuse_rows <- nrow(dt_seed)
    })

    observeEvent(input$add_landuse_row, {
      rv$n_landuse_rows <- rv$n_landuse_rows + 1
      rv$dt_landuse_rows <- rbind(
        rv$dt_landuse_rows,
        data.table::data.table(year = NA_integer_, u = socca:::u_levels[1])
      )
    })

    output$landuse_rows_ui <- renderUI({
      req(rv$dt_landuse_rows)
      tagList(lapply(seq_len(nrow(rv$dt_landuse_rows)), function(i) {
        fluidRow(
          column(
            5,
            numericInput(
              ns(paste0("lu_year_", i)),
              "Year",
              value = rv$dt_landuse_rows$year[i]
            )
          ),
          column(
            5,
            selectInput(
              ns(paste0("lu_u_", i)),
              "Land use",
              choices = socca:::u_levels,
              selected = as.character(rv$dt_landuse_rows$u[i])
            )
          ),
          column(2, actionButton(ns(paste0("lu_remove_", i)), "Remove"))
        )
      }))
    })

    dt_landuse_current <- reactive({
      req(rv$n_landuse_rows)
      if (rv$n_landuse_rows == 0) {
        return(data.table::data.table(year = integer(0), u = character(0)))
      }
      data.table::data.table(
        year = vapply(
          seq_len(rv$n_landuse_rows),
          function(i) {
            v <- input[[paste0("lu_year_", i)]]
            if (is.null(v)) NA_integer_ else as.integer(v)
          },
          integer(1)
        ),
        u = vapply(
          seq_len(rv$n_landuse_rows),
          function(i) {
            v <- input[[paste0("lu_u_", i)]]
            if (is.null(v)) socca:::u_levels[1] else v
          },
          character(1)
        )
      )
    })

    output$landuse_coverage_ui <- renderUI({
      req(identical(input$has_landuse, "yes"))
      dt_lu <- dt_landuse_current()
      req(nrow(dt_lu) > 0, rv$dt_scope, !all(is.na(dt_lu$year)))
      v_year_survey <- sort(unique(rv$dt_scope$year))
      max_lu_year <- max(dt_lu$year, na.rm = TRUE)
      max_survey_year <- max(v_year_survey)
      if (max_lu_year < max_survey_year) {
        tagList(
          p(
            style = "color: darkred;",
            "Your land-use history's last entry is year ",
            max_lu_year,
            ", but your latest survey is year ",
            max_survey_year,
            ". Add a row confirming the land use at year ",
            max_survey_year,
            " or later, or that survey can't be used in the change model."
          ),
          actionButton(ns("auto_add_coverage"), "Auto-add a row fixing this")
        )
      }
    })

    observeEvent(input$auto_add_coverage, {
      dt_lu <- dt_landuse_current()
      last_row <- dt_lu[which.max(year)]
      v_year_survey <- sort(unique(rv$dt_scope$year))
      rv$n_landuse_rows <- rv$n_landuse_rows + 1
      rv$dt_landuse_rows <- rbind(
        dt_lu,
        data.table::data.table(year = max(v_year_survey), u = last_row$u)
      )
    })

    output$landuse_preview <- renderPlot({
      req(identical(input$has_landuse, "yes"))
      dt_lu <- dt_landuse_current()
      req(nrow(dt_lu) > 0, rv$dt_scope, !all(is.na(dt_lu$year)))
      dt_padded <- tryCatch(
        socca:::build_dt_landuse(data.table::copy(dt_lu)),
        error = function(e) NULL
      )
      req(dt_padded)
      soc_duck <- list(
        dt_landuse = dt_padded,
        dt_core = list(year = sort(unique(rv$dt_scope$year)))
      )
      plot_luc(soc_duck)
    })

    observeEvent(input$back_6, go_to(5))
    observeEvent(input$next_6, {
      if (identical(input$has_landuse, "yes")) {
        rv$dt_landuse <- dt_landuse_current()
      } else {
        rv$dt_landuse <- NULL
      }
      go_to(7)
    })

    # ---- Step 7: review & build ----
    output$review_summary <- renderText({
      req(rv$dt_scope)
      paste0(
        "Site: ",
        unique(rv$dt_scope$site_id),
        "\n",
        "Cores: ",
        data.table::uniqueN(rv$dt_scope$core_id),
        "\n",
        "Observations: ",
        nrow(rv$dt_scope),
        "\n",
        "Survey years: ",
        paste(sort(unique(rv$dt_scope$year)), collapse = ", "),
        "\n",
        "Land use(s): ",
        paste(sort(unique(as.character(rv$dt_scope$u))), collapse = ", "),
        "\n",
        "Land-use history provided: ",
        if (!is.null(rv$dt_landuse) && nrow(rv$dt_landuse) > 0) "yes" else "no"
      )
    })

    observeEvent(input$back_7, go_to(6))
    observeEvent(input$restart, {
      rv$dt_raw <- NULL
      rv$dt_mapped <- NULL
      rv$dt_scope <- NULL
      rv$map <- list()
      rv$u_map <- list()
      rv$units <- list()
      rv$derived <- NULL
      rv$dt_landuse <- NULL
      rv$dt_landuse_rows <- NULL
      rv$n_landuse_rows <- 0
      rv$soc <- NULL
      rv_shared$soc <- NULL
      go_to(1)
    })

    observeEvent(input$build_object, {
      req(rv$dt_scope)
      dt_scope <- data.table::copy(rv$dt_scope)
      data.table::setorder(dt_scope, core_id, z)
      dt_scope[, i := seq_len(.N), by = core_id]

      dt_obs <- dt_scope[,
        intersect(
          c("core_id", "i", "z", "d", "rho_fe", "rho_c", "f_obs"),
          names(dt_scope)
        ),
        with = FALSE
      ]
      v_core_cols <- intersect(
        c(
          "core_id",
          "year",
          "land_use",
          "land_use_sub",
          "u",
          "loc_id",
          "survey_id"
        ),
        names(dt_scope)
      )
      dt_core <- unique(dt_scope[, v_core_cols, with = FALSE], by = "core_id")
      v_site_cols <- intersect(
        c("site_id", "site", "study", "region", "lon", "lat"),
        names(dt_scope)
      )
      dt_site <- unique(dt_scope[, v_site_cols, with = FALSE], by = "site_id")[
        1
      ]

      dt_landuse_final <- if (
        !is.null(rv$dt_landuse) && nrow(rv$dt_landuse) > 0
      ) {
        rv$dt_landuse
      } else {
        NULL
      }

      v_warnings <- character(0)
      soc <- withCallingHandlers(
        tryCatch(
          socca(dt_obs, dt_core, dt_site, dt_landuse_final),
          error = function(e) {
            showNotification(
              conditionMessage(e),
              type = "error",
              duration = NULL
            )
            NULL
          }
        ),
        warning = function(w) {
          v_warnings <<- c(v_warnings, conditionMessage(w))
          invokeRestart("muffleWarning")
        }
      )

      rv$warnings <- v_warnings
      if (!is.null(soc)) {
        rv$soc <- soc
        rv_shared$soc <- soc
      }
    })

    output$build_result_ui <- renderUI({
      req(rv$soc)
      tagList(
        if (length(rv$warnings) > 0) {
          div(
            style = "color: darkorange;",
            p(strong("Notes:")),
            tags$ul(lapply(rv$warnings, tags$li))
          )
        },
        verbatimTextOutput(ns("print_soc")),
        downloadButton(ns("download_soc"), "Download socca object (.rds)"),
        actionButton(
          ns("continue_to_estimate"),
          "Continue to Estimate",
          class = "btn-primary"
        )
      )
    })

    output$print_soc <- renderPrint(print(rv$soc))

    output$download_soc <- downloadHandler(
      filename = function() {
        paste0(
          gsub("[^A-Za-z0-9_-]", "_", rv$soc$dt_site$site_id),
          "_socca_",
          Sys.Date(),
          ".rds"
        )
      },
      content = function(file) saveRDS(rv$soc, file)
    )

    observeEvent(input$continue_to_estimate, {
      updateTabItems(parent_session, "tabs", "estimate")
    })
  })
}
