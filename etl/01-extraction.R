# Title: Extraction Quality Control Report
# Description: This script generates a quality control report for the indicators
# extracted from various databases and updates metadata accordingly. 
# It checks for mismatched and missing indicators against a reference dictionary.

# - Requires:
# `ref_year`, the year of the dictionary being produced. Defined once at the
# top of `_targets.R` (and `etl/main.R`).
# - Input:
# Lazy loaded `data/*.rda` files containing extracted indicators and
# `data-raw/output/db_variables_{ref_year}_updated.rds`, the dictionary
# produced by 00-update_metadata.R.
# - Output:
# `data/db_variables.rda` containing the updated dictionary, plus a
# `db_variables_{ref_year}.rds` snapshot in
# `data-raw/input/cliar/db_variables/`, which is next year's starting point.

# set-up ------------------------------------------------------------------
# Load necessary libraries
library(haven)
library(dplyr)
library(here)
library(readxl)
library(dplyr)
library(purrr)
library(stringr)
library(janitor)

# read-in data ------------------------------------------------------------

# load package
devtools::load_all()


# Every lazyloaded source dataset in data/, named by file (e.g.
# `wdi_indicators`). Pipeline outputs and reference tables are left out (see
# lazyload_exclusions() in R/etl_source_funs.R). A new source is picked up
# automatically once its .rda is saved to data/.
lazyloads <- read_lazyloads(here("data"))

# Dictionary df
db_variables_updated <- readr::read_rds(
  here(
    "data-raw",
    "output",
    glue::glue("db_variables_{ref_year}_updated.rds")
  )
)

# Generate vars_lists object
vars_ctf <- db_variables |>
  filter(
    benchmarked_ctf == "Yes"
  ) |>
  pull(variable)

var_lists <- get_variable_lists(db_variables)

# 1. Conflicting indicators analysis -------------------------------------------

# a. Mismatching -------------------------------------------------------------

# Mismatching Indicators
# Identify indicators in the databases that do not match the reference dictionary (`db_variables`).
# For each flagged indicator, assess the following:
# a. Has the original data source renamed or updated the indicator?
#    If yes, record the change in 00-update_metadata.R.
# b. Is the indicator irrelevant to the current indicator framework?
#    If yes, consider removing it from the database to maintain consistency with `db_variables`.

# Flag dataset columns that are not in the dictionary, for every lazyloaded
# source. `source` records the dataset name (e.g. "wdi_indicators").
all_mismatched_vars <- imap(
  lazyloads,
  \(df, name) flag_mismatched_indicators(df, db_variables_updated)[[1]] |>
    mutate(source = name)
) |>
  list_rbind()

if (nrow(all_mismatched_vars) > 0) {
  message(
    "⚠️ Issue detected:
There are mismatched indicators between extracted data and the dictionary."
  )
  print(all_mismatched_vars)
} else {
  message("✅ All extracted indicators match the dictionary definitions.")
}

# b. Missing Indicators ---------------------------------------------------

# Dictionary variables that are in no lazyloaded dataset are reported by
# map_lazyload_data() in section 2, as a warning listing each one. Because
# etl_source is now derived from the data, a variable is "missing" only if no
# dataset provides it at all (e.g. WDI variables pulled via d360_efi_data are
# found there and are not missing).


# 2. Add important attributes to db_variables ---------------------------------------------------

family_order <- tibble(
  family_order = c(13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1),
  family_name = c(
    "Political Institutions",
    "Social Institutions",
    "Degree of Integrity",
    "Transparency and Accountability Institutions",
    "Justice Institutions",
    "Public Finance Institutions",
    "Public Human Resource Management Institutions",
    "Digital and Data Institutions",
    "Business Environment",
    "SOE Corporate Governance",
    "Labor and Social Protection Institutions",
    "Service Delivery Institutions",
    "Energy and Environment Institutions"
  ),
  Benchmark_static_family_aggregate_download = c(
    "Yes",
    "Yes",
    "Yes",
    "Yes",
    "Yes",
    "Yes",
    "Yes",
    "Yes",
    "Yes",
    "No",
    "No",
    "No",
    "Yes"
  ),
  Benchmark_dynamic_indicator = c(
    "Yes",
    "Yes",
    "Yes",
    "Yes",
    "Yes",
    "No",
    "Yes",
    "Yes",
    "Yes",
    "No",
    "No",
    "Yes",
    "Yes"
  ),
  Benchmark_dynamic_family_aggregate = c(
    "Partial",
    "Partial",
    "Partial",
    "Partial",
    "Partial",
    "No",
    "Partial",
    "No",
    "No",
    "No",
    "No",
    "No",
    "Partial"
  )
)

# Clean and prepare db_variables
db_variables_draft <- db_variables_updated |>
  clean_names() |>
  mutate(
    variable = make_clean_names(variable),
    var_name = str_to_sentence(var_name, locale = "en") # To Sentence
  )

# Rank ID was already created in the previous dictionary, but we can ensure it's present and correct
db_variables_draft <- db_variables_draft |>
  group_by(family_var) |>
  mutate(rank_id = row_number()) |>
  ungroup()

# Assign etl_source from the lazyloaded dataset that holds each variable.
# Variables in no dataset (e.g. provisional RISE indicators) stay NA and are
# listed in a warning.
db_variables_draft <- db_variables_draft |>
  map_lazyload_data(lazyloads = lazyloads)

# Create a family_var column to link family-level vars
family_level_vars <- db_variables_draft |>
  distinct(family_var, family_name) |>
  rowwise() |>
  mutate(
    variable = paste0(family_var, "_avg"),
    var_name = paste0(family_name, " Average"),
    var_level = "indicator",
    description = "The cluster-level average is an unweighted average of the corresponding and included indicators of this cluster. See Methodological note for details on the inclusion criteria.",
    description_short = "The cluster-level average is an unweighted average of the corresponding and included indicators for this cluster.",
    source = "CLIAR",
    benchmarked_ctf = "Yes",
    rank_id = 1
  )

last_updated <- format(Sys.Date(), "%m/%d/%Y")

# Create final db_variables with family-level vars included
db_variables_final <- db_variables_draft |>
  bind_rows(family_level_vars) |>
  arrange(family_var, rank_id) |>
  add_plmetadata(
    source = paste(ref_year, "metadata dictionary"),
    other_info = paste("Last updated:", last_updated)
  )

# Add time stamp
db_variables <- db_variables_draft |>
  add_plmetadata(
    source = paste(ref_year, "metadata dictionary"),
    other_info = paste("Last updated:", last_updated)
  )

# Add year attribute
attr(db_variables, "ref_year") <- ref_year

db_variables <- db_variables |>
  add_plmetadata(
    source = "Own dictionary",
    other_info = paste0(
      "Last updated: ", last_updated, ". Version ", ref_year,
      ", updated with indicators extracted from various sources and cleaned."
    )
  )

# snapshot data ----------------------------------------------------------
db_variables |>
  readr::write_rds(
    here(
      "data-raw",
      "input",
      "cliar",
      "db_variables",
      glue::glue("db_variables_{ref_year}.rds")
    )
  )

# export data -----------------------------------------------------
usethis::use_data(db_variables, overwrite = TRUE)
usethis::use_data(db_variables_final, overwrite = TRUE)
usethis::use_data(family_order, overwrite = TRUE)
