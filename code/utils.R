required_packages <- c(
  "broom", "dplyr", "ggplot2", "haven", "lmtest", "purrr", "readr",
  "sandwich"
)

assert_packages <- function(packages = required_packages) {
  missing_packages <- packages[
    !vapply(packages, requireNamespace, logical(1), quietly = TRUE)
  ]

  if (length(missing_packages) > 0) {
    stop(
      "Install the required packages before running the pipeline: ",
      paste(missing_packages, collapse = ", "),
      call. = FALSE
    )
  }
}

project_path <- function(...) file.path(...)

ensure_output_dirs <- function() {
  dirs <- c("data/derived", "results/tables", "figures")
  invisible(lapply(dirs, dir.create, recursive = TRUE, showWarnings = FALSE))
}

opening_date_stata <- 13236
opening_date <- as.Date(opening_date_stata, origin = "1960-01-01")
# Only gr2 and gr3 vary within the two-year analysis window.
gas_terms <- c("gr2", "gr3")

region_file <- function(region = "taipei") {
  project_path("data", "derived", paste0(region, "_hourly.rds"))
}

read_taipei <- function() {
  path <- region_file()
  if (!file.exists(path)) {
    stop(
      "Missing ", path,
      ". Run code/01_prepare_data.R with TAIPEI_AIR_QUALITY_RAW_DIR set, ",
      "or use the derived data distributed with this repository.",
      call. = FALSE
    )
  }
  readRDS(path)
}

longest_run <- function(values) {
  values[is.na(values)] <- FALSE
  runs <- rle(values)
  if (!any(runs$values)) return(0L)
  max(runs$lengths[runs$values])
}

build_daily_data <- function(hourly, threshold_probability = 0.90) {
  pollutants <- c("CO", "NOx", "O3")
  thresholds <- vapply(
    pollutants,
    function(variable) {
      stats::quantile(
        hourly[[variable]][hourly$opl1 == 0],
        probs = threshold_probability,
        na.rm = TRUE,
        names = FALSE
      )
    },
    numeric(1)
  )

  # Aggregate first so that each date receives equal weight in the analysis.
  daily <- hourly |>
    dplyr::arrange(Date, Hour) |>
    dplyr::group_by(Date) |>
    dplyr::summarise(
      calendar_date = dplyr::first(calendar_date),
      relative_day = dplyr::first(relative_day),
      open = dplyr::first(opl1),
      dow = dplyr::first(dow),
      month = format(dplyr::first(calendar_date), "%m"),
      Temp_daily = mean(Temp, na.rm = TRUE),
      Wind_daily = mean(Wind, na.rm = TRUE),
      humidity_daily = mean(humidity, na.rm = TRUE),
      dplyr::across(dplyr::all_of(gas_terms), ~max(.x, na.rm = TRUE)),
      CO_mean = mean(CO, na.rm = TRUE),
      CO_p90 = stats::quantile(CO, 0.90, na.rm = TRUE, names = FALSE),
      CO_sd = stats::sd(CO, na.rm = TRUE),
      CO_high_share = mean(CO > thresholds[["CO"]], na.rm = TRUE),
      CO_longest_spell = longest_run(CO > thresholds[["CO"]]),
      NOx_mean = mean(NOx, na.rm = TRUE),
      NOx_p90 = stats::quantile(NOx, 0.90, na.rm = TRUE, names = FALSE),
      NOx_sd = stats::sd(NOx, na.rm = TRUE),
      NOx_high_share = mean(NOx > thresholds[["NOx"]], na.rm = TRUE),
      NOx_longest_spell = longest_run(NOx > thresholds[["NOx"]]),
      O3_mean = mean(O3, na.rm = TRUE),
      O3_p90 = stats::quantile(O3, 0.90, na.rm = TRUE, names = FALSE),
      O3_sd = stats::sd(O3, na.rm = TRUE),
      O3_high_share = mean(O3 > thresholds[["O3"]], na.rm = TRUE),
      O3_longest_spell = longest_run(O3 > thresholds[["O3"]]),
      .groups = "drop"
    ) |>
    dplyr::mutate(calendar_week = floor(relative_day / 7))

  list(daily = daily, thresholds = thresholds)
}

daily_model_terms <- c(
  "open", "relative_day", "open:relative_day",
  "Temp_daily", "I(Temp_daily^2)",
  "Wind_daily", "I(Wind_daily^2)",
  "humidity_daily", "I(humidity_daily^2)",
  gas_terms, "factor(month)", "factor(dow)"
)

fit_clustered_lm <- function(formula, data, cluster_var = "calendar_week") {
  model <- stats::lm(formula, data = data, na.action = stats::na.omit)
  model_rows <- as.integer(rownames(stats::model.frame(model)))
  clusters_used <- data[[cluster_var]][model_rows]
  cluster_vcov <- sandwich::vcovCL(
    model,
    cluster = clusters_used,
    type = "HC1"
  )
  test <- lmtest::coeftest(model, vcov. = cluster_vcov)
  tidy <- broom::tidy(test)
  names(tidy)[names(tidy) == "std.error"] <- "std_error"
  names(tidy)[names(tidy) == "p.value"] <- "p_value"

  cluster_count <- dplyr::n_distinct(clusters_used)
  cluster_df <- cluster_count - 1
  tidy <- tidy |>
    dplyr::mutate(
      observations = stats::nobs(model),
      clusters = cluster_count,
      cluster_df = cluster_df,
      p_value_cluster_t = 2 * stats::pt(-abs(statistic), df = cluster_df),
      conf_low_cluster_t = estimate -
        stats::qt(0.975, df = cluster_df) * std_error,
      conf_high_cluster_t = estimate +
        stats::qt(0.975, df = cluster_df) * std_error
    )

  list(model = model, vcov = cluster_vcov, tidy = tidy)
}

extract_term <- function(result, term, ...) {
  row <- result$tidy |>
    dplyr::filter(.data$term == .env$term)

  if (nrow(row) != 1) {
    stop("Expected one coefficient for term `", term, "`.", call. = FALSE)
  }

  extra <- list(...)
  for (name in names(extra)) row[[name]] <- extra[[name]]
  row
}

write_result <- function(data, filename) {
  readr::write_csv(data, project_path("results", "tables", filename), na = "")
}
