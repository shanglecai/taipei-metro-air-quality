if (!file.exists(file.path("code", "utils.R")) && file.exists("utils.R")) {
  setwd("..")
}
if (!file.exists(file.path("code", "utils.R"))) {
  stop("Open the project folder and run code/02_descriptive_statistics.R.", call. = FALSE)
}
source("code/utils.R")
assert_packages(c("dplyr", "purrr", "readr"))
ensure_output_dirs()

hourly <- read_taipei() |>
  dplyr::arrange(Date, Hour)
analysis_data <- build_daily_data(hourly)
daily <- analysis_data$daily
thresholds <- analysis_data$thresholds

pollutant_labels <- c(
  CO = "Carbon monoxide (CO)",
  NOx = "Nitrogen oxides (NOx)",
  O3 = "Ground-level ozone (O3)"
)

sample_overview <- tibble::tibble(
  opening_date = as.character(opening_date),
  sample_start = as.character(min(hourly$calendar_date)),
  sample_end = as.character(max(hourly$calendar_date)),
  hourly_observations = nrow(hourly),
  calendar_days = dplyr::n_distinct(hourly$calendar_date),
  pre_opening_days = dplyr::n_distinct(hourly$calendar_date[hourly$opl1 == 0]),
  post_opening_days = dplyr::n_distinct(hourly$calendar_date[hourly$opl1 == 1])
)
write_result(sample_overview, "sample_overview.csv")

threshold_table <- tibble::tibble(
  pollutant = names(thresholds),
  pollutant_label = unname(pollutant_labels[names(thresholds)]),
  threshold_definition = "Pre-opening hourly 90th percentile",
  threshold = unname(thresholds)
)
write_result(threshold_table, "high_pollution_thresholds.csv")

# Summarize the daily outcomes before regression adjustment. The high-pollution
# cutoff remains fixed at its pre-opening value in both periods.
episode_summary <- purrr::imap_dfr(
  pollutant_labels,
  function(label, pollutant) {
    daily |>
      dplyr::group_by(open) |>
      dplyr::summarise(
        daily_mean = mean(.data[[paste0(pollutant, "_mean")]], na.rm = TRUE),
        daily_p90 = mean(.data[[paste0(pollutant, "_p90")]], na.rm = TRUE),
        within_day_sd = mean(.data[[paste0(pollutant, "_sd")]], na.rm = TRUE),
        high_hour_share_pp = 100 * mean(
          .data[[paste0(pollutant, "_high_share")]],
          na.rm = TRUE
        ),
        days_with_high_pollution_percent = 100 * mean(
          .data[[paste0(pollutant, "_high_share")]] > 0,
          na.rm = TRUE
        ),
        mean_longest_spell_hours = mean(
          .data[[paste0(pollutant, "_longest_spell")]],
          na.rm = TRUE
        ),
        days = dplyr::n(),
        .groups = "drop"
      ) |>
      dplyr::mutate(
        pollutant = .env$pollutant,
        pollutant_label = .env$label,
        period = ifelse(open == 0, "Pre-opening", "Post-opening"),
        threshold = thresholds[[.env$pollutant]],
        .before = 1
      ) |>
      dplyr::select(-open)
  }
)
write_result(episode_summary, "episode_descriptive_statistics.csv")
