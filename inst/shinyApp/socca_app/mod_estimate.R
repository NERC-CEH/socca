# Phase 2: configure/run/results. One module, two panels (not separate
# tabs) - configuring a fit and looking at its results are one continuous
# task. Accepts a socca object from Phase 1's handoff, or an independently
# re-uploaded socca_fit .rds (consistent with "nothing persists except
# downloads").

mod_estimate_ui <- function(id) {
  ns <- NS(id)
  tagList(
    h3("Estimate carbon stock"),
    uiOutput(ns("no_object_ui")),
    conditionalPanel(
      condition = "output.has_object",
      ns = ns,
      wellPanel(
        h4("Or load an existing fit"),
        fileInput(
          ns("file_fit"),
          "Upload a socca_fit object (.rds)",
          accept = ".rds"
        )
      ),
      uiOutput(ns("soc_summary_ui")),
      uiOutput(ns("configure_ui")),
      uiOutput(ns("run_status_ui")),
      shinycssloaders::withSpinner(uiOutput(ns("results_ui")))
    )
  )
}

mod_estimate_server <- function(id, rv_shared) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns

    rv <- reactiveValues(fit = NULL, running = FALSE)

    output$has_object <- reactive({
      !is.null(rv_shared$soc) || !is.null(rv$fit)
    })
    outputOptions(output, "has_object", suspendWhenHidden = FALSE)

    output$no_object_ui <- renderUI({
      if (is.null(rv_shared$soc) && is.null(rv$fit)) {
        p(
          "Build a socca object first, in the 'Build a socca object' tab - or upload an existing fit below."
        )
      }
    })

    observeEvent(input$file_fit, {
      req(input$file_fit)
      obj <- tryCatch(readRDS(input$file_fit$datapath), error = function(e) {
        NULL
      })
      if (is.null(obj) || !inherits(obj, "socca_fit")) {
        showNotification("That file isn't a socca_fit object.", type = "error")
        return(invisible())
      }
      rv$fit <- obj
      rv_shared$soc <- obj$soc_ref
      showNotification("Fit loaded.", type = "message")
    })

    output$soc_summary_ui <- renderUI({
      req(rv_shared$soc)
      soc <- rv_shared$soc
      tagList(
        h4("Loaded object"),
        verbatimTextOutput(ns("print_soc_summary"))
      )
    })
    output$print_soc_summary <- renderPrint({
      req(rv_shared$soc)
      print(rv_shared$soc)
    })

    has_dt_landuse <- reactive({
      req(rv_shared$soc)
      !is.null(rv_shared$soc$dt_landuse)
    })

    # ---- Configure & run ----
    output$configure_ui <- renderUI({
      req(rv_shared$soc)
      soc <- rv_shared$soc
      v_years <- sort(unique(soc$dt_core$year))

      tagList(
        h4("Configure"),
        radioButtons(
          ns("model"),
          "Model",
          choiceNames = list(
            "Single point in time",
            if (has_dt_landuse()) {
              "Change between two points in time"
            } else {
              tagList(
                "Change between two points in time",
                tags$span(
                  " (requires a land-use history - not provided for this object)",
                  style = "color: #999;"
                )
              )
            }
          ),
          choiceValues = list("single", "change"),
          selected = if (is.null(isolate(input$model))) {
            "single"
          } else {
            isolate(input$model)
          }
        ),
        conditionalPanel(
          condition = "input.model == 'single'",
          ns = ns,
          selectInput(ns("t"), "Survey year", choices = v_years)
        ),
        conditionalPanel(
          condition = "input.model == 'change'",
          ns = ns,
          numericInput(ns("t1"), "From year (t1)", value = min(v_years)),
          numericInput(ns("t2"), "To year (t2)", value = max(v_years))
        ),
        sliderInput(
          ns("psi"),
          "psi (systematic error, fraction)",
          min = 0,
          max = 0.5,
          value = 0,
          step = 0.05
        ),
        radioButtons(
          ns("prior_type"),
          "Prior type",
          choices = c("u-specific", "weakly-informative"),
          selected = "u-specific"
        ),
        numericInput(
          ns("z1"),
          "z1 (profile depth, m)",
          value = 0.8,
          min = 0.1,
          max = 2,
          step = 0.05
        ),
        numericInput(
          ns("n_iter"),
          "n_iter (MCMC iterations)",
          value = 8000,
          step = 5000
        ),
        helpText(
          "Package default for final results: 36,000 (single) / 60,000 (change) - ",
          "increase before reporting. Running may take from several seconds up to a ",
          "minute or more depending on iterations; the app will be unresponsive meanwhile."
        ),
        actionButton(ns("run"), "Run", class = "btn-primary")
      )
    })

    # Separate from configure_ui deliberately: reading input$model inside
    # that renderUI (to pick n_iter's default) would make the whole block -
    # including the model radioButtons themselves - regenerate every time
    # input$model changed, resetting the selection straight back to
    # whatever radioButtons()'s own default is. updateNumericInput() here
    # instead changes just the one input, leaving the rest of the UI alone.
    observeEvent(input$model, {
      updateNumericInput(
        session,
        "n_iter",
        value = if (identical(input$model, "change")) 12000 else 8000
      )
    })

    output$run_status_ui <- renderUI({
      if (isTRUE(rv$running)) {
        div(
          style = "color:#1565c0;font-weight:bold;margin:10px 0;",
          "Estimating - please wait..."
        )
      }
    })

    observeEvent(input$run, {
      req(rv_shared$soc)

      # Capture everything the fit needs as plain values now, before
      # deferring - the delayed block below runs outside this observer's
      # own reactive context, so it can't read input$... directly.
      soc_to_fit <- rv_shared$soc
      this_model <- input$model
      this_t <- input$t
      this_t1 <- input$t1
      this_t2 <- input$t2
      this_psi <- input$psi
      this_z1 <- input$z1
      this_prior_type <- input$prior_type
      this_n_iter <- input$n_iter

      # Clear old results and show "Estimating..." immediately, *then*
      # defer the actual (blocking) fit until after the next UI flush via
      # session$onFlushed() - within one observer, Shiny can't send the
      # "cleared" state to the browser until the whole observer finishes,
      # so without this the results panel would just seem to freeze rather
      # than visibly clear first. (shinyjs::delay() looks like the same
      # idea but actually round-trips through client-side JS to work -
      # onFlushed() does the equivalent entirely server-side.)
      rv$fit <- NULL
      rv$running <- TRUE
      shinyjs::disable(ns("run"))

      session$onFlushed(
        function() {
          fit <- tryCatch(
            {
              set.seed(586)
              if (identical(this_model, "change")) {
                estimate_carbon_stock_change(
                  soc_to_fit,
                  t1 = this_t1,
                  t2 = this_t2,
                  psi = this_psi,
                  z1 = this_z1,
                  prior_type = this_prior_type,
                  n_iter = this_n_iter
                )
              } else {
                estimate_carbon_stock(
                  soc_to_fit,
                  t = as.numeric(this_t),
                  psi = this_psi,
                  z1 = this_z1,
                  prior_type = this_prior_type,
                  n_iter = this_n_iter
                )
              }
            },
            error = function(e) {
              showNotification(
                conditionMessage(e),
                type = "error",
                duration = NULL
              )
              NULL
            }
          )

          if (!is.null(fit)) {
            rv$fit <- fit
            rv_shared$fit <- fit
          }
          rv$running <- FALSE
          shinyjs::enable(ns("run"))
        },
        once = TRUE
      )
    })

    # ---- Results ----
    output$results_ui <- renderUI({
      req(rv$fit)
      fit <- rv$fit
      is_change <- identical(fit$settings$model, "dSu")

      # "S" alone isn't a valid parameter for a change-model fit (it has no
      # single S - only S_from/S_to/dS, plus per-land-use equilibrium
      # stocks) - offering it here would error the moment it's plotted.
      v_param_choices <- if (is_change) {
        c("dS" = "dS", "S (t1)" = "S_from", "S (t2)" = "S_to")
      } else {
        c("S" = "S", "beta" = "beta", "gamma" = "gamma")
      }

      tagList(
        h4("Results"),
        verbatimTextOutput(ns("print_fit")),
        verbatimTextOutput(ns("summary_fit")),
        uiOutput(ns("rhat_badge")),
        h5("Trace"),
        plotOutput(ns("plot_trace")),
        downloadButton(ns("download_trace_png"), "Download trace plot (.png)"),
        h5("Posterior"),
        selectInput(
          ns("posterior_param"),
          "Parameter",
          choices = v_param_choices
        ),
        plotOutput(ns("plot_posterior")),
        downloadButton(
          ns("download_posterior_png"),
          "Download posterior plot (.png)"
        ),
        if (is_change) {
          tagList(
            h5("Trajectory"),
            plotOutput(ns("plot_trajectory")),
            downloadButton(
              ns("download_trajectory_png"),
              "Download trajectory plot (.png)"
            )
          )
        },
        h5("Depth profile"),
        if (is_change) {
          # A depth profile can only be drawn for a year that was actually
          # surveyed and fitted (it needs that year's own beta_t{year}
          # parameter) - t1/t2 are reporting years and don't have to be
          # real survey years at all (that's the whole point of the
          # change model), so only offer whichever of t1/t2 actually is one.
          v_depth_years <- intersect(
            c(fit$settings$t1, fit$settings$t2),
            fit$settings$v_year
          )
          if (length(v_depth_years) == 0) {
            p(
              "Neither t1 nor t2 was an actual survey year for this fit - ",
              "no depth profile is available to show."
            )
          } else {
            radioButtons(
              ns("depth_t"),
              "Year",
              choiceNames = lapply(v_depth_years, function(y) {
                paste0(if (y == fit$settings$t1) "t1" else "t2", " (", y, ")")
              }),
              choiceValues = as.list(v_depth_years),
              inline = TRUE
            )
          }
        },
        plotOutput(ns("plot_depth")),
        downloadButton(ns("download_depth_png"), "Download depth plot (.png)"),
        h4("Downloads"),
        downloadButton(ns("download_fit_rds"), "Fit object (.rds)"),
        downloadButton(ns("download_mcmc_csv"), "Posterior draws (.csv)"),
        downloadButton(ns("download_summary_txt"), "Summary (.txt)")
      )
    })

    output$print_fit <- renderPrint(print(rv$fit))
    output$summary_fit <- renderPrint(summary(rv$fit))

    output$rhat_badge <- renderUI({
      req(rv$fit)
      mpsrf <- rv$fit$settings$rhat$mpsrf
      this_ok <- !is.null(mpsrf) && is.finite(mpsrf) && mpsrf < 1.1
      div(
        style = paste0(
          "display:inline-block;padding:4px 10px;border-radius:4px;color:white;background:",
          if (this_ok) "#2e7d32" else "#e65100;"
        ),
        if (this_ok) {
          paste0("Converged (multivariate psrf = ", round(mpsrf, 3), ")")
        } else {
          paste0(
            "Check convergence (multivariate psrf = ",
            if (is.null(mpsrf)) "NA" else round(mpsrf, 3),
            ") - consider raising n_iter"
          )
        }
      )
    })

    # build the posterior plots
    output$plot_trace <- renderPlot(bayesplot::mcmc_trace(rv$fit$draws))
    output$plot_posterior <- renderPlot({
      is_change <- identical(rv$fit$settings$model, "dSu")
      req(input$posterior_param)
      draws <- rv$fit$draws

      if (!is_change & ("S" %in% input$posterior_param)) {
        draws$S <- exp(draws$log_S)
      } else if (
        is_change & any(c("dS", "S_to", "S_from") %in% input$posterior_param)
      ) {
        draws <- posterior::as_draws(rv$fit$dt_change)
        #      } else{
        #        draws <- posterior::subset_draws(draws, variable = input$posterior_param)
      }
      bayesplot::mcmc_dens(posterior::subset_draws(
        draws,
        variable = input$posterior_param
      ))
    })

    output$plot_trajectory <- renderPlot(plot_trajectory(rv$fit))

    output$plot_depth <- renderPlot({
      is_change <- identical(rv$fit$settings$model, "dSu")
      if (is_change) {
        req(input$depth_t)
        plot_depth(rv$fit, year = input$depth_t)
      } else {
        plot_depth(rv$fit)
      }
    })

    # ---- Downloads ----
    output$download_trace_png <- downloadHandler(
      filename = function() "trace.png",
      content = function(file) {
        grDevices::png(file, width = 800, height = 600)
        on.exit(grDevices::dev.off())
        bayesplot::mcmc_trace(rv$fit$draws)
      }
    )
    output$download_posterior_png <- downloadHandler(
      filename = function() "posterior.png",
      content = function(file) {
        ggplot2::ggsave(
          file,
          plot = bayesplot::mcmc_dens(
            posterior::subset_draws(rv$fit$draws, var = input$posterior_param)
          ),
          width = 8,
          height = 6
        )
      }
    )
    output$download_trajectory_png <- downloadHandler(
      filename = function() "trajectory.png",
      content = function(file) {
        ggplot2::ggsave(
          file,
          plot = plot_trajectory(rv$fit),
          width = 8,
          height = 6
        )
      }
    )
    output$download_depth_png <- downloadHandler(
      filename = function() "depth.png",
      content = function(file) {
        is_change <- identical(rv$fit$settings$model, "dSu")
        if (is_change) {
          req(input$depth_t)
          p <- plot_depth(rv$fit, year = input$depth_t)
        } else {
          p <- plot_depth(rv$fit)
        }
        ggplot2::ggsave(file, plot = p, width = 8, height = 6)
      }
    )
    output$download_fit_rds <- downloadHandler(
      filename = function() paste0("socca_fit_", Sys.Date(), ".rds"),
      content = function(file) saveRDS(rv$fit, file)
    )
    output$download_mcmc_csv <- downloadHandler(
      filename = function() paste0("socca_fit_draws_", Sys.Date(), ".csv"),
      content = function(file) {
        dt_out <- data.table::copy(rv$fit$dt_mcmc)
        if (!is.null(rv$fit$dt_change)) {
          dt_out <- merge(dt_out, rv$fit$dt_change, by = "draw")
        }
        data.table::fwrite(dt_out, file)
      }
    )
    output$download_summary_txt <- downloadHandler(
      filename = function() paste0("socca_fit_summary_", Sys.Date(), ".txt"),
      content = function(file) {
        writeLines(
          c(
            utils::capture.output(print(rv$fit)),
            "",
            utils::capture.output(summary(rv$fit))
          ),
          file
        )
      }
    )
  })
}
