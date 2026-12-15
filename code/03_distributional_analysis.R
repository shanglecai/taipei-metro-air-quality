if (!file.exists(file.path("code", "utils.R")) && file.exists("utils.R")) {
  setwd("..")
}
if (!file.exists(file.path("code", "utils.R"))) {
  stop("Open the project folder and run code/03_distributional_analysis.R.", call. = FALSE)
}
source("code/utils.R")
assert_packages(c("broom", "dplyr", "lmtest", "purrr", "readr", "sandwich"))
ensure_output_dirs()

analysis_data <- read_taipei() |>
  dplyr::arrange(Date, Hour) |>
  build_daily_data()
daily <- analysis_data$daily

pollutants <- c(CO = "CO", NOx = "NOx", O3 = "O3")
outcomes <- list(
  mean = list(
    suffix = "mean",
    scale = "log",
    label = "Daily mean"
  ),
  p90 = list(
    suffix = "p90",
    scale = "log",
    label = "Daily 90th percentile"
  ),
  variability = list(
    suffix = "sd",
    scale = "log",
    label = "Within-day standard deviation"
  ),
  high_share = list(
    suffix = "high_share",
    scale = "share",
    label = "Share of high-pollution hours"
  ),
  longest_spell = list(
    suffix = "longest_spell",
    scale = "hours",
    label = "Longest high-pollution spell"
  )
)

# Estimate one common opening-date design for each pollutant-outcome pair.
distributional_effects <- purrr::imap_dfr(
  pollutants,
  function(label, pollutant) {
    purrr::imap_dfr(
      outcomes,
      function(definition, measure) {
        variable <- paste0(pollutant, "_", definition$suffix)
        model_data <- daily

        if (definition$scale == "log") {
          model_variable <- paste0("log_", variable)
          model_data[[model_variable]] <- log(model_data[[variable]])
        } else {
          model_variable <- variable
        }

        result <- fit_clustered_lm(
          stats::reformulate(daily_model_terms, response = model_variable),
          model_data
        )

        extract_term(
          result,
          "open",
          pollutant = label,
          measure = measure,
          measure_label = definition$label,
          scale = definition$scale
        )
      }
    )
  }
) |>
  dplyr::mutate(
    # Convert coefficients to units that can be read directly from the tables.
    effect = dplyr::case_when(
      scale == "log" ~ 100 * (exp(estimate) - 1),
      scale == "share" ~ 100 * estimate,
      TRUE ~ estimate
    ),
    effect_low = dplyr::case_when(
      scale == "log" ~ 100 * (exp(conf_low_cluster_t) - 1),
      scale == "share" ~ 100 * conf_low_cluster_t,
      TRUE ~ conf_low_cluster_t
    ),
    effect_high = dplyr::case_when(
      scale == "log" ~ 100 * (exp(conf_high_cluster_t) - 1),
      scale == "share" ~ 100 * conf_high_cluster_t,
      TRUE ~ conf_high_cluster_t
    ),
    effect_unit = dplyr::case_when(
      scale == "log" ~ "percent",
      scale == "share" ~ "percentage points",
      TRUE ~ "hours"
    ),
    # Report a global false-discovery-rate adjustment alongside raw p-values.
    q_value_bh = stats::p.adjust(p_value_cluster_t, method = "BH")
  ) |>
  dplyr::group_by(pollutant) |>
  dplyr::mutate(
    q_value_within_pollutant = stats::p.adjust(
      p_value_cluster_t,
      method = "BH"
    )
  ) |>
  dplyr::ungroup() |>
  dplyr::select(
    pollutant, measure, measure_label, effect, effect_low, effect_high,
    effect_unit, estimate, std_error, statistic, p_value_cluster_t,
    q_value_bh, q_value_within_pollutant, observations, clusters,
    cluster_df
  )

write_result(distributional_effects, "distributional_effects.csv")

# Directly test whether the upper tail or dispersion changed relative to the
# daily mean, rather than comparing coefficients from separate regressions.
shape_definitions <- list(
  tail_to_mean = list(
    label = "90th percentile relative to mean",
    numerator = "p90"
  ),
  cv = list(
    label = "Coefficient of variation",
    numerator = "sd"
  )
)

distributional_shape_effects <- purrr::imap_dfr(
  pollutants,
  function(label, pollutant) {
    purrr::imap_dfr(
      shape_definitions,
      function(definition, measure) {
        model_data <- daily
        model_data$log_shape_ratio <- log(
          model_data[[paste0(pollutant, "_", definition$numerator)]] /
            model_data[[paste0(pollutant, "_mean")]]
        )
        result <- fit_clustered_lm(
          stats::reformulate(
            daily_model_terms,
            response = "log_shape_ratio"
          ),
          model_data
        )
        extract_term(
          result,
          "open",
          pollutant = label,
          measure = measure,
          measure_label = definition$label
        )
      }
    )
  }
) |>
  dplyr::mutate(
    effect_percent = 100 * (exp(estimate) - 1),
    effect_low_percent = 100 * (exp(conf_low_cluster_t) - 1),
    effect_high_percent = 100 * (exp(conf_high_cluster_t) - 1),
    q_value_bh = stats::p.adjust(p_value_cluster_t, method = "BH")
  ) |>
  dplyr::select(
    pollutant, measure, measure_label, effect_percent, effect_low_percent,
    effect_high_percent, estimate, std_error, statistic, p_value_cluster_t,
    q_value_bh, observations, clusters, cluster_df
  )

write_result(
  distributional_shape_effects,
  "distributional_shape_effects.csv"
)

# Targeted mechanism analysis: test whether the opening reduced NOx episodes
# more on days when weak winds limited atmospheric dispersion. Both the NOx
# and wind cutoffs are fixed using only pre-opening observations.
low_wind_cutoff <- stats::quantile(
  daily$Wind_daily[daily$open == 0],
  probs = 0.25,
  na.rm = TRUE,
  names = FALSE
)
daily$low_wind <- as.integer(daily$Wind_daily <= low_wind_cutoff)

weak_dispersion_model <- fit_clustered_lm(
  stats::reformulate(
    c(daily_model_terms, "low_wind", "open:low_wind"),
    response = "NOx_high_share"
  ),
  daily
)

linear_combination <- function(result, terms, label, low_wind_value) {
  coefficients <- stats::coef(result$model)
  weights <- stats::setNames(numeric(length(coefficients)), names(coefficients))
  weights[names(terms)] <- terms
  estimate <- sum(weights * coefficients)
  std_error <- sqrt(drop(t(weights) %*% result$vcov %*% weights))
  cluster_df <- result$tidy$cluster_df[[1]]
  statistic <- estimate / std_error

  tibble::tibble(
    group = label,
    low_wind = low_wind_value,
    estimate = estimate,
    std_error = std_error,
    statistic = statistic,
    p_value_cluster_t = 2 * stats::pt(-abs(statistic), df = cluster_df),
    conf_low_cluster_t = estimate -
      stats::qt(0.975, df = cluster_df) * std_error,
    conf_high_cluster_t = estimate +
      stats::qt(0.975, df = cluster_df) * std_error,
    observations = result$tidy$observations[[1]],
    clusters = result$tidy$clusters[[1]],
    cluster_df = cluster_df
  )
}

weak_dispersion_effects <- dplyr::bind_rows(
  linear_combination(
    weak_dispersion_model,
    c(open = 1),
    "Other wind conditions",
    0
  ),
  linear_combination(
    weak_dispersion_model,
    c(open = 1, `open:low_wind` = 1),
    "Low-wind days",
    1
  ),
  linear_combination(
    weak_dispersion_model,
    c(`open:low_wind` = 1),
    "Additional low-wind difference",
    NA_integer_
  )
) |>
  dplyr::mutate(
    effect_pp = 100 * estimate,
    effect_low_pp = 100 * conf_low_cluster_t,
    effect_high_pp = 100 * conf_high_cluster_t,
    low_wind_cutoff = low_wind_cutoff,
    low_wind_definition = "Daily wind at or below pre-opening 25th percentile"
  )

raw_wind_summary <- purrr::map_dfr(c(0L, 1L), function(low_wind_value) {
  pre <- daily |>
    dplyr::filter(low_wind == low_wind_value, open == 0)
  post <- daily |>
    dplyr::filter(low_wind == low_wind_value, open == 1)

  tibble::tibble(
    low_wind = low_wind_value,
    raw_pre_share_pp = 100 * mean(pre$NOx_high_share, na.rm = TRUE),
    raw_post_share_pp = 100 * mean(post$NOx_high_share, na.rm = TRUE),
    pre_days = nrow(pre),
    post_days = nrow(post)
  )
})

weak_dispersion_effects <- weak_dispersion_effects |>
  dplyr::left_join(raw_wind_summary, by = "low_wind")

write_result(
  weak_dispersion_effects,
  "nox_low_wind_heterogeneity.csv"
)
