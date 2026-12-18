# Title: Update Metadata Dictionary
# Description: Documents and applies the manual changes made to the
# `db_variables` dictionary for the current reference year, before extraction
# QC (01-extraction.R) compares the extracted indicators against it.

# - Requires:
# `ref_year`, the year of the dictionary being produced. Defined once at the
# top of `_targets.R` (and `etl/main.R`); bump it there at each yearly update.
# - Input:
# `data-raw/input/cliar/db_variables/db_variables_{ref_year - 1}.rds`, the
# previous year's dictionary.
# - Output:
# `data-raw/output/db_variables_{ref_year}_updated.rds`, the dictionary with
# this script's changes applied. Consumed by 01-extraction.R.

# set-up ------------------------------------------------------------------
library(dplyr)
library(here)
library(stringr)

devtools::load_all()

# read-in data ------------------------------------------------------------

db_variables_prev <- readr::read_rds(
  here(
    "data-raw",
    "input",
    "cliar",
    "db_variables",
    glue::glue("db_variables_{ref_year - 1}.rds")
  )
)

# 1. Change log for db_variables -----------------------------------------

# IMPORTANT: This section is for documenting changes made to the db_variables dictionary,
# except for the changes made in etl_source, that process is done afterwards in
# 01-extraction.R (section 2). The entries below are specific to `ref_year`;
# when rolling over to a new year, archive them as
# `data-raw/input/cliar/db_variables/changelog_{ref_year}.R` and start fresh.

# 1.1 WBL indicators: Update benchmark_dynamic_indicator and benchmark_dynamic_family_aggregate

db_variables_updated <- db_variables_prev |>
  mutate( # Apply this renaming only to the variables that start with "wb_wbl_"
    is_wbl = str_starts(variable, "wb_wbl_"),
    benchmark_dynamic_indicator = if_else(
      is_wbl,
      "No",
      benchmark_dynamic_indicator
    ),
    benchmark_dynamic_family_aggregate = if_else(
      is_wbl,
      "No",
      benchmark_dynamic_family_aggregate
    )
  ) |>
  select(-is_wbl)

# print out the changes made
db_variables_updated |>
  filter(str_starts(variable, "wb_wbl_")) |>
  select(variable, benchmark_dynamic_indicator, benchmark_dynamic_family_aggregate)

# 1.2. B-Ready indicators: add pillars 1-3 as static benchmarked
db_variables_updated <- db_variables_updated |>
  addnew_db_variables(
    new_rows = tibble::tibble(
      api_id = NA,
      variable = c(
        "wb_bready_pillar_1",
        "wb_bready_pillar_2",
        "wb_bready_pillar_3"
      ),
      var_name = c(
        "B-Ready Pillar 1: Regulatory Framework",
        "B-Ready Pillar 2: Public Services",
        "B-Ready Pillar 3: Operational Efficiency"
      ),
      var_level = c("indicator", "indicator", "indicator"),
      family_var = rep("vars_mkt", 3),
      family_name = rep("Business Environment", 3),
      family_order = rep(9, 3),
      processing = NA,
      description = c(
        "The B-Ready Pillar 1 focuses on the rules that shape business activity. This pillar examines the laws and regulations that businesses must follow, such as how to register a company, labor protections, and rules for resolving disputes. It also considers how governments set up these rules to promote transparency, fair competition, and property rights.",
        "The B-Ready Pillar 2 measures the support governments provide to help businesses comply with regulations. This includes the availability of online systems for permits, digital tax platforms, and infrastructure at borders for trade",
        "The B-Ready Pillar 3 captures how easy it is for businesses to comply with rules and use public services. This pillar looks at the real-world experience of firms, such as how long it takes to get utilities connected, how easy it is to participate in public procurement, and the reliability of digital payment systems. "
      ),
      description_short = c(
        "The B-Ready Pillar measures rules and regulations that firms must follow as they open, operate, and close a business",
        "The B-Ready Pillar 2 measures the facilities that support regulatory compliance and institutions and infrastructure to enable business activities",
        "The B-Ready Pillar 3 measures the ease of regulatory compliance and effective use of public services directly relevant to firms"
      ),
      source = c("Business Ready", "Business Ready", "Business Ready"),
      benchmarked_ctf = c("Yes", "Yes", "Yes"),
      benchmark_static_family_aggregate_download = c("Yes", "Yes", "Yes"),
      benchmark_dynamic_indicator = rep("No", 3),
      benchmark_dynamic_family_aggregate = rep("No", 3),
      rank_id = c(21, 22, 23),
      etl_source = NA_character_ # assigned by map_lazyload_data() in 01-extraction.R
    )
  )

# export data -----------------------------------------------------
# Written to a separate file rather than over the previous year's dictionary:
# this script always starts from that untouched file, so re-running it stays
# the same instead of re-adding the new rows.
db_variables_updated_path <- here(
  "data-raw",
  "output",
  glue::glue("db_variables_{ref_year}_updated.rds")
)

readr::write_rds(db_variables_updated, db_variables_updated_path)
