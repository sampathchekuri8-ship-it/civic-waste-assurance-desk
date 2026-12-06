library(shiny)
library(bslib)
library(DT)
library(plotly)
library(magrittr)

project_root <- if (file.exists(file.path(getwd(), "app", "app.R"))) {
  getwd()
} else {
  normalizePath("..", mustWork = TRUE)
}
summary_path <- file.path(project_root, "build", "authority_summary.csv")
flags_path <- file.path(project_root, "build", "review_flags.csv")
demo_summary <- file.path(project_root, "data", "demo", "authority_summary.csv")
demo_flags <- file.path(project_root, "data", "demo", "review_flags.csv")
using_demo <- !file.exists(summary_path) || !file.exists(flags_path)

summary_data <- read.csv(if (using_demo) demo_summary else summary_path,
                         stringsAsFactors = FALSE)
flag_data <- read.csv(if (using_demo) demo_flags else flags_path,
                      stringsAsFactors = FALSE, na.strings = c("", "NA"))
summary_data$missing_rate_pct <- as.numeric(summary_data$missing_rate_pct)
summary_data$review_flag_count <- as.numeric(summary_data$review_flag_count)
flag_data$value <- as.numeric(flag_data$value)
flag_data$previous_year_value <- as.numeric(flag_data$previous_year_value)
flag_data$relative_change_pct <- as.numeric(flag_data$relative_change_pct)

ui <- page_navbar(
  title = "Civic Waste Assurance Desk",
  theme = bs_theme(version = 5, bootswatch = "minty"),
  header = tags$head(tags$style(HTML("
    body { background: #f5f7f2; }
    .page-title { color: #183d36; font-weight: 700; }
    .caveat { border-left: 4px solid #d38b46; background: #fff8ed;
      padding: 12px 16px; border-radius: 8px; margin-bottom: 18px; }
    .metric, .section-card { background: white; border: 1px solid #e1e8e0;
      border-radius: 12px; padding: 16px; margin-bottom: 16px; }
    .metric-value { color: #183d36; font-size: 26px; font-weight: 700; }
    .small-note { color: #65766d; font-size: 13px; }
  "))),
  nav_panel(
    "Overview",
    h2(class = "page-title", "Where should an analyst look first?"),
    if (using_demo) div(class = "caveat",
      strong("Synthetic demo data. "),
      "Run the Python pipeline to load Defra records."
    ) else div(class = "caveat",
      strong("Review prompts, not findings. "),
      "Inspect context before drawing conclusions."
    ),
    uiOutput("metrics"),
    fluidRow(
      column(7, div(class = "section-card",
        h4("Data coverage by authority"),
        p(class = "small-note", "Share of observations with no parseable numeric value."),
        plotlyOutput("coverage_plot", height = "330px")
      )),
      column(5, div(class = "section-card",
        h4("Review prompts"),
        p(class = "small-note", "Screening counts, not a performance league table."),
        plotlyOutput("flag_plot", height = "330px")
      ))
    ),
    div(class = "section-card",
      h4("How to read this"),
      p("Checks cover completeness, repeated reporting keys, and large same-quarter year-on-year changes. Categories can change and large movements can be genuine."),
      p(class = "small-note", "A flag is a prompt to investigate, not evidence of error or misconduct.")
    )
  ),
  nav_panel(
    "Review rows",
    h2(class = "page-title", "Inspect flagged observations"),
    div(class = "caveat",
      "Confirm the measure definition, reporting context, and official notes before drawing conclusions."
    ),
    fluidRow(
      column(4, selectInput("authority", "Authority",
        choices = c("All authorities", sort(unique(flag_data$authority))))),
      column(4, selectInput("flag_type", "Prompt type",
        choices = c("All prompt types", sort(unique(flag_data$flag_type))))),
      column(4, selectInput("question", "Question",
        choices = c("All questions", sort(unique(flag_data$question_number)))))
    ),
    DTOutput("flags_table")
  ),
  nav_panel(
    "Method",
    h2(class = "page-title", "A small, transparent workflow"),
    div(class = "section-card",
      tags$ol(
        tags$li("Python downloads and standardises the official quarterly CSV."),
        tags$li("DuckDB SQL checks missing values, duplicate keys, and same-quarter year-on-year changes."),
        tags$li("R/Shiny displays the summaries and source labels for review.")
      ),
      h4("Threshold and limitations"),
      p("The year-on-year prompt starts at an absolute relative change of 50%, divided by max(abs(previous value), 1). This is an illustrative portfolio threshold, not an official Defra rule."),
      p("The 2024/25 raw data may be revised or incomplete. Reporting categories and definitions can vary. The included demo rows are fictional."),
      p("Source: ",
        a("Defra WasteDataFlow",
          href = "https://www.data.gov.uk/dataset/0e0c12d8-24f6-461f-b4bc-f6d6a5bf2de5/waste-data-flow",
          target = "_blank"),
        ", published under the UK Open Government Licence."
      )
    )
  )
)

server <- function(input, output, session) {
  output$metrics <- renderUI({
    total_obs <- sum(summary_data$observations, na.rm = TRUE)
    total_flags <- sum(summary_data$review_flag_count, na.rm = TRUE)
    mean_missing <- mean(summary_data$missing_rate_pct, na.rm = TRUE)
    metric <- function(label, value) div(class = "metric",
      div(class = "small-note", label),
      div(class = "metric-value", value)
    )
    fluidRow(
      column(3, metric("Authorities", format(nrow(summary_data), big.mark = ","))),
      column(3, metric("Quarterly observations", format(total_obs, big.mark = ","))),
      column(3, metric("Review prompts", format(total_flags, big.mark = ","))),
      column(3, metric("Mean missing rate", paste0(round(mean_missing, 2), "%")))
    )
  })

  output$coverage_plot <- renderPlotly({
    data <- head(summary_data[order(-summary_data$missing_rate_pct), ], 15)
    plot_ly(data, x = ~missing_rate_pct,
      y = ~reorder(authority, missing_rate_pct), type = "bar",
      orientation = "h", marker = list(color = "#4f8a78"),
      hovertemplate = "%{y}<br>Missing: %{x:.2f}%<extra></extra>") %>%
      layout(xaxis = list(title = "Missing numeric values (%)"),
        yaxis = list(title = ""), showlegend = FALSE) %>%
      config(displayModeBar = FALSE)
  })

  output$flag_plot <- renderPlotly({
    counts <- as.data.frame(table(flag_data$flag_type), stringsAsFactors = FALSE)
    names(counts) <- c("flag_type", "count")
    counts <- counts[counts$count > 0, ]
    plot_ly(counts, x = ~count, y = ~reorder(flag_type, count),
      type = "bar", orientation = "h", marker = list(color = "#d38b46"),
      hovertemplate = "%{y}<br>Rows: %{x}<extra></extra>") %>%
      layout(xaxis = list(title = "Flagged rows"),
        yaxis = list(title = ""), showlegend = FALSE) %>%
      config(displayModeBar = FALSE)
  })

  filtered_flags <- reactive({
    data <- flag_data
    if (!is.null(input$authority) && input$authority != "All authorities")
      data <- data[data$authority == input$authority, ]
    if (!is.null(input$flag_type) && input$flag_type != "All prompt types")
      data <- data[data$flag_type == input$flag_type, ]
    if (!is.null(input$question) && input$question != "All questions")
      data <- data[data$question_number == input$question, ]
    data
  })

  output$flags_table <- renderDT({
    datatable(filtered_flags(), rownames = FALSE, filter = "top",
      options = list(pageLength = 12, scrollX = TRUE))
  })
}

shinyApp(ui, server)
