if (!file.exists(file.path("code", "utils.R")) && file.exists("utils.R")) {
  setwd("..")
}
if (!file.exists(file.path("code", "utils.R"))) {
  stop("Open the project folder and run code/05_figures.R.", call. = FALSE)
}
source("code/utils.R")
assert_packages(c("dplyr", "ggplot2", "readr"))
ensure_output_dirs()

effects <- readr::read_csv(
  project_path("results", "tables", "distributional_effects.csv"),
  show_col_types = FALSE
) |>
  dplyr::mutate(
    pollutant = factor(pollutant, levels = c("CO", "NOx", "O3")),
    measure_label = factor(
      measure_label,
      levels = c(
        "Daily mean",
        "Daily 90th percentile",
        "Within-day standard deviation"
      )
    )
  )

# Use a shared visual style across the two headline figures.
figure_background <- "#F7F5F0"
text_color <- "#25313A"
muted_grid <- "#DEDCD5"
pollutant_colors <- c(CO = "#087E8B", NOx = "#C65321", O3 = "#6656A3")

# Show effect size and statistical uncertainty in three comparable panels.
distribution_data <- effects |>
  dplyr::filter(measure %in% c("mean", "p90", "variability")) |>
  dplyr::mutate(
    precise = effect_low > 0 | effect_high < 0,
    estimate_label = paste0(
      sprintf("%.1f%%", effect),
      ifelse(precise, "*", "")
    ),
    measure_short = dplyr::recode(
      measure,
      mean = "Daily mean",
      p90 = "90th percentile",
      variability = "Within-day SD"
    ),
    measure_short = factor(
      measure_short,
      levels = c("Within-day SD", "90th percentile", "Daily mean")
    )
  )

distribution_plot <- ggplot2::ggplot(
  distribution_data,
  ggplot2::aes(x = effect, y = measure_short, color = pollutant)
) +
  ggplot2::geom_vline(
    xintercept = 0,
    color = "#7F8A90",
    linewidth = 0.65
  ) +
  ggplot2::geom_segment(
    ggplot2::aes(
      x = effect_low,
      xend = effect_high,
      yend = measure_short
    ),
    linewidth = 1.25,
    lineend = "round"
  ) +
  ggplot2::geom_point(size = 4.1) +
  ggplot2::geom_label(
    ggplot2::aes(label = estimate_label),
    x = 19.5,
    hjust = 1,
    fontface = "bold",
    size = 3.4,
    fill = figure_background,
    linewidth = 0,
    label.padding = grid::unit(0.08, "lines"),
    show.legend = FALSE
  ) +
  ggplot2::facet_wrap(~pollutant, nrow = 1) +
  ggplot2::scale_color_manual(values = pollutant_colors) +
  ggplot2::scale_x_continuous(
    limits = c(-55, 20),
    breaks = c(-50, -25, 0),
    labels = function(value) paste0(value, "%"),
    expand = ggplot2::expansion(mult = c(0.01, 0.01))
  ) +
  ggplot2::labs(
    title = "How daily pollution changed after the Metro opened",
    subtitle = "Estimated effects and 95% confidence intervals",
    x = "Estimated change",
    y = NULL,
    caption = paste0(
      "Daily regressions include weather, calendar controls, gasoline rules, ",
      "and segmented trends. * 95% CI excludes zero."
    )
  ) +
  ggplot2::theme_minimal(base_size = 11.5) +
  ggplot2::theme(
    plot.background = ggplot2::element_rect(fill = figure_background, color = NA),
    panel.background = ggplot2::element_rect(fill = figure_background, color = NA),
    panel.grid.major.x = ggplot2::element_line(color = muted_grid, linewidth = 0.4),
    panel.grid.major.y = ggplot2::element_line(color = "#E9E7E1", linewidth = 0.35),
    panel.grid.minor = ggplot2::element_blank(),
    strip.background = ggplot2::element_rect(fill = "#E9E6DE", color = NA),
    strip.text = ggplot2::element_text(face = "bold", color = text_color, size = 12),
    axis.text = ggplot2::element_text(color = text_color),
    axis.title.x = ggplot2::element_text(color = text_color, margin = ggplot2::margin(t = 8)),
    plot.title = ggplot2::element_text(face = "bold", color = text_color, size = 16),
    plot.subtitle = ggplot2::element_text(color = "#5C666C", size = 11.5),
    plot.caption = ggplot2::element_text(color = "#626B70", hjust = 0),
    plot.margin = ggplot2::margin(14, 18, 12, 14),
    legend.position = "none"
  )

ggplot2::ggsave(
  project_path("figures", "distributional-effects.png"),
  distribution_plot,
  width = 11,
  height = 5.8,
  dpi = 300,
  bg = figure_background
)

frequency_plot <- effects |>
  dplyr::filter(measure == "high_share") |>
  ggplot2::ggplot(
    ggplot2::aes(
      x = effect,
      y = pollutant,
      xmin = effect_low,
      xmax = effect_high,
      color = pollutant
    )
  ) +
  ggplot2::geom_vline(xintercept = 0, color = "gray60", linewidth = 0.4) +
  ggplot2::geom_pointrange(linewidth = 0.55) +
  ggplot2::scale_color_manual(values = c(CO = "#005F73", NOx = "#BB3E03", O3 = "#6A4C93")) +
  ggplot2::labs(
    title = "Estimated change in high-pollution-hour frequency",
    subtitle = "High pollution is defined using each pollutant's pre-opening 90th percentile",
    x = "Change in share of hours (percentage points)",
    y = NULL,
    caption = "Point estimates and 95% confidence intervals; weekly clustered standard errors."
  ) +
  ggplot2::theme_minimal(base_size = 11) +
  ggplot2::theme(
    legend.position = "none",
    panel.grid.minor = ggplot2::element_blank(),
    plot.title = ggplot2::element_text(face = "bold")
  )

ggplot2::ggsave(
  project_path("figures", "high-pollution-frequency.png"),
  frequency_plot,
  width = 8,
  height = 4.8,
  dpi = 300
)

spell_plot <- effects |>
  dplyr::filter(measure == "longest_spell") |>
  ggplot2::ggplot(
    ggplot2::aes(
      x = effect,
      y = pollutant,
      xmin = effect_low,
      xmax = effect_high,
      color = pollutant
    )
  ) +
  ggplot2::geom_vline(xintercept = 0, color = "gray60", linewidth = 0.4) +
  ggplot2::geom_pointrange(linewidth = 0.55) +
  ggplot2::scale_color_manual(values = c(CO = "#005F73", NOx = "#BB3E03", O3 = "#6A4C93")) +
  ggplot2::labs(
    title = "Estimated change in pollution-spell duration",
    subtitle = "Longest daily run above the pre-opening 90th percentile",
    x = "Change in duration (hours)",
    y = NULL,
    caption = "Point estimates and 95% confidence intervals; weekly clustered standard errors."
  ) +
  ggplot2::theme_minimal(base_size = 11) +
  ggplot2::theme(
    legend.position = "none",
    panel.grid.minor = ggplot2::element_blank(),
    plot.title = ggplot2::element_text(face = "bold")
  )

ggplot2::ggsave(
  project_path("figures", "pollution-spell-duration.png"),
  spell_plot,
  width = 9,
  height = 4.8,
  dpi = 300
)

quantile_effects <- readr::read_csv(
  project_path("results", "tables", "unconditional_quantile_effects.csv"),
  show_col_types = FALSE
) |>
  dplyr::mutate(
    pollutant = factor(pollutant, levels = c("CO", "NOx", "O3")),
    quantile_label = factor(
      quantile,
      levels = c(0.25, 0.50, 0.75, 0.90),
      labels = c("25th", "50th", "75th", "90th")
    )
  )

quantile_plot <- ggplot2::ggplot(
  quantile_effects,
  ggplot2::aes(
    x = quantile_label,
    y = effect_percent,
    ymin = effect_low_percent,
    ymax = effect_high_percent,
    group = pollutant,
    color = pollutant
  )
) +
  ggplot2::geom_hline(yintercept = 0, color = "gray60", linewidth = 0.4) +
  ggplot2::geom_line(linewidth = 0.6) +
  ggplot2::geom_pointrange(linewidth = 0.5) +
  ggplot2::facet_wrap(~pollutant, nrow = 1) +
  ggplot2::scale_color_manual(values = c(CO = "#005F73", NOx = "#BB3E03", O3 = "#6A4C93")) +
  ggplot2::labs(
    title = "Opening effects across the distribution of daily pollution",
    subtitle = "Unconditional quantile regressions of daily mean concentrations",
    x = "Quantile of daily mean pollution",
    y = "Estimated change (%)",
    caption = "RIF regressions; 95% confidence intervals use calendar-week clustered standard errors."
  ) +
  ggplot2::theme_minimal(base_size = 11) +
  ggplot2::theme(
    legend.position = "none",
    panel.grid.minor = ggplot2::element_blank(),
    plot.title = ggplot2::element_text(face = "bold")
  )

ggplot2::ggsave(
  project_path("figures", "unconditional-quantile-effects.png"),
  quantile_plot,
  width = 11,
  height = 4.8,
  dpi = 300
)

shape_effects <- readr::read_csv(
  project_path("results", "tables", "distributional_shape_effects.csv"),
  show_col_types = FALSE
) |>
  dplyr::mutate(
    pollutant = factor(pollutant, levels = c("CO", "NOx", "O3")),
    measure_label = factor(
      measure_label,
      levels = c(
        "90th percentile relative to mean",
        "Coefficient of variation"
      )
    )
  )

shape_plot <- ggplot2::ggplot(
  shape_effects,
  ggplot2::aes(
    x = effect_percent,
    y = measure_label,
    xmin = effect_low_percent,
    xmax = effect_high_percent,
    color = pollutant
  )
) +
  ggplot2::geom_vline(xintercept = 0, color = "gray60", linewidth = 0.4) +
  ggplot2::geom_pointrange(linewidth = 0.55) +
  ggplot2::facet_wrap(~pollutant, nrow = 1) +
  ggplot2::scale_color_manual(values = c(CO = "#005F73", NOx = "#BB3E03", O3 = "#6A4C93")) +
  ggplot2::labs(
    title = "Formal tests of changes in distributional shape",
    subtitle = "Scale-free ratios separate shape changes from changes in the daily mean",
    x = "Estimated change in ratio (%)",
    y = NULL,
    caption = "Point estimates and 95% confidence intervals; weekly clustered standard errors."
  ) +
  ggplot2::theme_minimal(base_size = 11) +
  ggplot2::theme(
    legend.position = "none",
    panel.grid.minor = ggplot2::element_blank(),
    plot.title = ggplot2::element_text(face = "bold")
  )

ggplot2::ggsave(
  project_path("figures", "distributional-shape-tests.png"),
  shape_plot,
  width = 11,
  height = 4.5,
  dpi = 300
)

wind_effects <- readr::read_csv(
  project_path("results", "tables", "nox_low_wind_heterogeneity.csv"),
  show_col_types = FALSE
)
wind_groups <- wind_effects |>
  dplyr::filter(!is.na(low_wind)) |>
  dplyr::mutate(
    group = factor(
      group,
      levels = c("Other wind conditions", "Low-wind days")
    )
  )
wind_difference <- wind_effects |>
  dplyr::filter(is.na(low_wind))
wind_raw <- wind_groups |>
  dplyr::mutate(
    raw_change_pp = raw_post_share_pp - raw_pre_share_pp,
    change_label = sprintf("%+.1f pp", raw_change_pp),
    pre_hjust = ifelse(raw_pre_share_pp > raw_post_share_pp, -0.25, 1.25),
    post_hjust = ifelse(raw_pre_share_pp > raw_post_share_pp, 1.25, -0.25)
  )

wind_raw_plot <- ggplot2::ggplot(
  wind_raw,
  ggplot2::aes(
    y = group,
    color = group
  )
) +
  ggplot2::geom_segment(
    ggplot2::aes(
      x = raw_pre_share_pp,
      xend = raw_post_share_pp,
      yend = group
    ),
    linewidth = 2.2,
    lineend = "round"
  ) +
  ggplot2::geom_point(
    ggplot2::aes(x = raw_pre_share_pp),
    shape = 21,
    fill = figure_background,
    size = 5,
    stroke = 1.4
  ) +
  ggplot2::geom_point(
    ggplot2::aes(x = raw_post_share_pp, fill = group),
    shape = 21,
    size = 5,
    stroke = 1.2
  ) +
  ggplot2::geom_text(
    ggplot2::aes(
      x = raw_pre_share_pp,
      label = sprintf("%.1f%%", raw_pre_share_pp),
      hjust = pre_hjust
    ),
    vjust = -1.25,
    fontface = "bold",
    size = 3.6,
    show.legend = FALSE
  ) +
  ggplot2::geom_text(
    ggplot2::aes(
      x = raw_post_share_pp,
      label = sprintf("%.1f%%", raw_post_share_pp),
      hjust = post_hjust
    ),
    vjust = -1.25,
    fontface = "bold",
    size = 3.6,
    show.legend = FALSE
  ) +
  ggplot2::geom_label(
    ggplot2::aes(
      x = (raw_pre_share_pp + raw_post_share_pp) / 2,
      label = change_label
    ),
    vjust = 1.7,
    size = 3.1,
    color = text_color,
    fill = "#EEEAE2",
    linewidth = 0,
    label.padding = grid::unit(0.12, "lines"),
    show.legend = FALSE
  ) +
  ggplot2::scale_color_manual(
    values = c("Other wind conditions" = "#687780", "Low-wind days" = "#C65321")
  ) +
  ggplot2::scale_fill_manual(
    values = c("Other wind conditions" = "#687780", "Low-wind days" = "#C65321")
  ) +
  ggplot2::scale_x_continuous(
    limits = c(0, 30),
    breaks = seq(0, 30, 10),
    labels = function(value) paste0(value, "%"),
    expand = ggplot2::expansion(mult = c(0.01, 0.01))
  ) +
  ggplot2::labs(
    title = "A  Observed shares",
    subtitle = "Open circles: before opening   •   Filled circles: after opening",
    x = "Share of high-NOx hours",
    y = NULL
  ) +
  ggplot2::theme_minimal(base_size = 10.5) +
  ggplot2::theme(
    plot.background = ggplot2::element_rect(fill = figure_background, color = NA),
    panel.background = ggplot2::element_rect(fill = figure_background, color = NA),
    panel.grid.major.x = ggplot2::element_line(color = muted_grid, linewidth = 0.4),
    panel.grid.major.y = ggplot2::element_blank(),
    panel.grid.minor = ggplot2::element_blank(),
    axis.text = ggplot2::element_text(color = text_color),
    axis.text.y = ggplot2::element_text(face = "bold"),
    axis.title.x = ggplot2::element_text(color = text_color, margin = ggplot2::margin(t = 7)),
    plot.title = ggplot2::element_text(face = "bold", color = text_color, size = 13),
    plot.subtitle = ggplot2::element_text(color = "#667077", size = 9.3),
    plot.margin = ggplot2::margin(8, 14, 8, 8),
    legend.position = "none"
  )

wind_adjusted <- dplyr::bind_rows(wind_groups, wind_difference) |>
  dplyr::mutate(
    group = factor(
      as.character(group),
      levels = c(
        "Additional low-wind difference",
        "Other wind conditions",
        "Low-wind days"
      )
    ),
    estimate_label = paste0(
      sprintf("%+.1f pp", effect_pp),
      "\np = ",
      sprintf("%.3f", p_value_cluster_t)
    )
  )

wind_adjusted_colors <- c(
  "Other wind conditions" = "#687780",
  "Low-wind days" = "#C65321",
  "Additional low-wind difference" = "#24445A"
)

wind_adjusted_plot <- ggplot2::ggplot(
  wind_adjusted,
  ggplot2::aes(x = effect_pp, y = group, color = group)
) +
  ggplot2::geom_vline(
    xintercept = 0,
    color = "#7F8A90",
    linewidth = 0.65
  ) +
  ggplot2::geom_segment(
    ggplot2::aes(
      x = effect_low_pp,
      xend = effect_high_pp,
      yend = group
    ),
    linewidth = 1.45,
    lineend = "round"
  ) +
  ggplot2::geom_point(size = 4.2) +
  ggplot2::geom_text(
    ggplot2::aes(label = estimate_label),
    x = 9,
    hjust = 1,
    fontface = "bold",
    size = 3.15,
    lineheight = 0.88,
    show.legend = FALSE
  ) +
  ggplot2::scale_color_manual(values = wind_adjusted_colors) +
  ggplot2::scale_x_continuous(
    limits = c(-28, 10),
    breaks = c(-25, -15, -5, 0),
    labels = function(value) paste0(value, " pp"),
    expand = ggplot2::expansion(mult = c(0.01, 0.01))
  ) +
  ggplot2::labs(
    title = "B  Regression-adjusted effects",
    subtitle = "Points and 95% confidence intervals",
    x = "Estimated change",
    y = NULL
  ) +
  ggplot2::theme_minimal(base_size = 10.5) +
  ggplot2::theme(
    plot.background = ggplot2::element_rect(fill = figure_background, color = NA),
    panel.background = ggplot2::element_rect(fill = figure_background, color = NA),
    panel.grid.major.x = ggplot2::element_line(color = muted_grid, linewidth = 0.4),
    panel.grid.major.y = ggplot2::element_line(color = "#E9E7E1", linewidth = 0.35),
    panel.grid.minor = ggplot2::element_blank(),
    axis.text = ggplot2::element_text(color = text_color),
    axis.text.y = ggplot2::element_text(face = "bold", size = 9.2),
    axis.title.x = ggplot2::element_text(color = text_color, margin = ggplot2::margin(t = 7)),
    plot.title = ggplot2::element_text(face = "bold", color = text_color, size = 13),
    plot.subtitle = ggplot2::element_text(color = "#667077", size = 9.3),
    plot.margin = ggplot2::margin(8, 8, 8, 14),
    legend.position = "none"
  )

# Compose the descriptive and regression panels without an extra dependency.
wind_figure_path <- project_path("figures", "nox-low-wind-heterogeneity.png")
grDevices::png(
  wind_figure_path,
  width = 11.6,
  height = 6.3,
  units = "in",
  res = 300,
  bg = figure_background
)
grid::grid.newpage()
wind_layout <- grid::grid.layout(
  nrow = 4,
  ncol = 2,
  widths = grid::unit(c(0.48, 0.52), "null"),
  heights = grid::unit(c(0.11, 0.06, 0.75, 0.08), "null")
)
grid::pushViewport(grid::viewport(layout = wind_layout))
grid::grid.text(
  "When did high-NOx pollution fall?",
  x = grid::unit(0.02, "npc"),
  just = "left",
  gp = grid::gpar(fontsize = 18, fontface = "bold", col = text_color),
  vp = grid::viewport(layout.pos.row = 1, layout.pos.col = 1:2)
)
grid::grid.text(
  paste0(
    "High-NOx hours exceed the pre-opening 90th percentile; low wind is at or below ",
    "the pre-opening 25th percentile (",
    round(wind_groups$low_wind_cutoff[[1]], 2),
    ")."
  ),
  x = grid::unit(0.02, "npc"),
  just = "left",
  gp = grid::gpar(fontsize = 10.5, col = "#5C666C"),
  vp = grid::viewport(layout.pos.row = 2, layout.pos.col = 1:2)
)
print(
  wind_raw_plot,
  vp = grid::viewport(layout.pos.row = 3, layout.pos.col = 1)
)
print(
  wind_adjusted_plot,
  vp = grid::viewport(layout.pos.row = 3, layout.pos.col = 2)
)
grid::grid.text(
  paste0(
    "Models include weather, calendar controls, gasoline rules, and segmented trends. ",
    "Confidence intervals use weekly-clustered standard errors."
  ),
  x = grid::unit(0.02, "npc"),
  just = "left",
  gp = grid::gpar(fontsize = 9.2, col = "#626B70"),
  vp = grid::viewport(layout.pos.row = 4, layout.pos.col = 1:2)
)
grid::popViewport()
grDevices::dev.off()
