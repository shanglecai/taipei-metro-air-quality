if (!file.exists(file.path("code", "utils.R")) && file.exists("utils.R")) {
  setwd("..")
}
if (!file.exists(file.path("code", "utils.R"))) {
  stop("Open the project folder and run code/01_prepare_data.R.", call. = FALSE)
}
source("code/utils.R")
assert_packages(c("dplyr", "haven"))
ensure_output_dirs()

raw_root <- Sys.getenv("TAIPEI_AIR_QUALITY_RAW_DIR", unset = "data/raw")
source_file <- project_path(
  raw_root,
  "taipei",
  "all_full_report_stations_94_07_hourly_time_series.dta"
)

if (!file.exists(source_file)) {
  stop(
    "Source file not found: ", source_file, "\n",
    "Set TAIPEI_AIR_QUALITY_RAW_DIR to the archive's data directory.",
    call. = FALSE
  )
}

selected_variables <- c(
  "Date", "Hour", "NOx", "CO", "O3", "Wind", "Temp", "humidity",
  "opl1", gas_terms, "dow", "window365"
)

raw <- haven::read_dta(source_file)
missing_variables <- setdiff(selected_variables, names(raw))
if (length(missing_variables) > 0) {
  stop(
    "Missing expected variables: ",
    paste(missing_variables, collapse = ", "),
    call. = FALSE
  )
}

prepared <- raw |>
  # Keep only the Taipei variables used by the distributional analysis.
  dplyr::select(dplyr::all_of(selected_variables)) |>
  dplyr::filter(window365 == 1) |>
  dplyr::mutate(
    calendar_date = as.Date(Date, origin = "1960-01-01"),
    relative_day = Date - opening_date_stata
  )

saveRDS(prepared, region_file(), compress = "xz", version = 3)
message("Derived Taipei data written to ", region_file(), ".")
