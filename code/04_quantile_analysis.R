if (!file.exists(file.path("code", "utils.R")) && file.exists("utils.R")) {
  setwd("..")
}
if (!file.exists(file.path("code", "utils.R"))) {
  stop("Open the project folder and run code/04_quantile_analysis.R.", call. = FALSE)
}
source("code/utils.R")
assert_packages(c("broom", "dplyr", "lmtest", "purrr", "readr", "sandwich"))
ensure_output_dirs()

daily <- read_taipei() |>
  dplyr::arrange(Date, Hour) |>
  build_daily_data() |>
  purrr::pluck("daily")

taus <- c(0.25, 0.50, 0.75, 0.90)

recentered_influence_function <- function(outcome, tau) {
  quantile_value <- stats::quantile(
    outcome,
    probs = tau,
    names = FALSE,
    type = 7
  )
  density_estimate <- stats::density(
    outcome,
    bw = "SJ",
    kernel = "gaussian",
    n = 4096
  )
  density_at_quantile <- stats::approx(
    density_estimate$x,
    density_estimate$y,
    xout = quantile_value
  )$y

  if (!is.finite(density_at_quantile) || density_at_quantile <= 0) {
    stop("The estimated density at the outcome quantile is not positive.")
  }

  list(
    value = quantile_value +
      (tau - as.numeric(outcome <= quantile_value)) / density_at_quantile,
    quantile_value = quantile_value,
    density_at_quantile = density_at_quantile
  )
}

fit_unconditional_quantiles <- function(data, outcome) {
  complete_formula <- stats::reformulate(daily_model_terms, response = outcome)
  complete_frame <- stats::model.frame(
    complete_formula,
    data,
    na.action = stats::na.omit
  )
  model_rows <- as.integer(rownames(complete_frame))
  model_data <- as.data.frame(data[model_rows, , drop = FALSE])
  rownames(model_data) <- NULL
  log_outcome <- log(model_data[[outcome]])

  rif_values <- purrr::map(
    taus,
    ~recentered_influence_function(log_outcome, .x)
  )
  names(rif_values) <- as.character(taus)

  estimates <- purrr::imap_dfr(rif_values, function(rif, tau_name) {
    model_data$rif_outcome <- rif$value

    result <- fit_clustered_lm(
      stats::reformulate(daily_model_terms, response = "rif_outcome"),
      model_data
    )

    extract_term(
      result,
      "open",
      quantile = as.numeric(tau_name),
      outcome_quantile = rif$quantile_value,
      density_at_quantile = rif$density_at_quantile
    )
  })

  model_data$rif_contrast <- rif_values[["0.9"]]$value -
    rif_values[["0.25"]]$value
  contrast_result <- fit_clustered_lm(
    stats::reformulate(daily_model_terms, response = "rif_contrast"),
    model_data
  )
  contrast <- extract_term(
    contrast_result,
    "open",
    contrast = "90th minus 25th percentile"
  )

  list(estimates = estimates, contrast = contrast)
}

quantile_results <- purrr::map(
  c(CO = "CO_mean", NOx = "NOx_mean", O3 = "O3_mean"),
  ~fit_unconditional_quantiles(daily, .x)
)

quantile_effects <- purrr::imap_dfr(
  quantile_results,
  ~dplyr::mutate(.x$estimates, pollutant = .y, .before = 1)
) |>
  dplyr::mutate(
    effect_percent = 100 * (exp(estimate) - 1),
    effect_low_percent = 100 * (exp(conf_low_cluster_t) - 1),
    effect_high_percent = 100 * (exp(conf_high_cluster_t) - 1),
    q_value_bh = stats::p.adjust(p_value_cluster_t, method = "BH")
  ) |>
  dplyr::group_by(pollutant) |>
  dplyr::mutate(
    q_value_within_pollutant = stats::p.adjust(
      p_value_cluster_t,
      method = "BH"
    )
  ) |>
  dplyr::ungroup()

quantile_contrasts <- purrr::imap_dfr(
  quantile_results,
  ~dplyr::mutate(.x$contrast, pollutant = .y, .before = 1)
) |>
  dplyr::mutate(
    contrast_percent = 100 * (exp(estimate) - 1),
    contrast_low_percent = 100 * (exp(conf_low_cluster_t) - 1),
    contrast_high_percent = 100 * (exp(conf_high_cluster_t) - 1),
    q_value_bh = stats::p.adjust(p_value_cluster_t, method = "BH")
  )

write_result(quantile_effects, "unconditional_quantile_effects.csv")
write_result(quantile_contrasts, "unconditional_quantile_contrasts.csv")
