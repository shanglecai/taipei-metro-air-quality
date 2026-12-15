if (!file.exists(file.path("code", "utils.R")) && file.exists("utils.R")) {
  setwd("..")
}
if (!file.exists(file.path("code", "utils.R"))) {
  stop("Open the project folder and run code/00_run_all.R.", call. = FALSE)
}
source("code/utils.R")
assert_packages()
ensure_output_dirs()

if (!file.exists(region_file())) {
  message("Derived data are missing; attempting to build them from the source file.")
  sys.source("code/01_prepare_data.R", envir = new.env(parent = globalenv()))
}

scripts <- c(
  "02_descriptive_statistics.R",
  "03_distributional_analysis.R",
  "04_quantile_analysis.R",
  "05_figures.R"
)

for (script in scripts) {
  message("Running code/", script)
  sys.source(project_path("code", script), envir = new.env(parent = globalenv()))
}

writeLines(
  sub("[[:space:]]+$", "", capture.output(sessionInfo())),
  project_path("results", "session-info.txt")
)
message("Analysis pipeline completed successfully.")
