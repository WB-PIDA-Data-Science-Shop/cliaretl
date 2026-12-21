## code to prepare `bready` dataset goes here
# last updated: 12/18/2026
library(openxlsx)
library(janitor)

# download zip file
url <- "https://www.worldbank.org/content/dam/sites/b-ready/documents/excel/B-READY_ALL_DATA_2025.zip"
temp_zip <- tempfile(fileext = ".zip")
download.file(url, destfile = temp_zip)
unzip(temp_zip, exdir = tempdir())

# read in excel file
xlsx_file <- list.files(tempdir(), pattern = "01_B-READY-2025-PILLAR-TOPIC-SCORES.xlsx", full.names = TRUE)
bready_input <- read.xlsx(
  xlsx_file,
  sheet = "00_B-READY_Pillar_Score",
  rows = 1:102
)



# clean data
bready <- bready_input |>
  mutate(year = 2025) |>
  clean_names() |>
  select(
    country_name = economy,
    country_code = economy_code,
    year,
    wb_bready_pillar_1 = pillar_1_regulatory_framework,
    wb_bready_pillar_2 = pillar_2_public_services,
    wb_bready_pillar_3 = pillar_3_operational_efficiency
  ) |>
  as_tibble()

# Dispute Resolution topic scores (Justice Institutions, non-benchmarked) ----
# The topic sheet has a 4-row stacked header (pillar | category | subcategory |
# indicator). Locate the topic and pillar totals by their header text rather than
# by position, so a column added upstream doesn't silently shift what we pull.
dr_input  <- read.xlsx(xlsx_file, sheet = "08_Dispute_Resolution",
                       colNames = FALSE, skipEmptyRows = FALSE)
dr_header <- apply(dr_input[1:4, ], 2, \(x) paste(na.omit(x), collapse = " | "))

dr_cols <- c(
  country_code          = "^Economy Code$",
  wb_bready_dr_overall  = "^Dispute Resolution Overall$",
  wb_bready_dr_pillar_1 = "Pillar 1 Overall$",  # quality of regulations
  wb_bready_dr_pillar_2 = "Pillar 2 Overall$",  # public services
  wb_bready_dr_pillar_3 = "Pillar 3 Overall$"   # ease of resolving a commercial dispute
)
# vapply(..., integer(1)) errors if a header matches zero or several columns
dr_idx <- vapply(dr_cols, \(p) which(grepl(p, dr_header)), integer(1))

bready_dr <- dr_input[-(1:4), dr_idx] |>
  setNames(names(dr_cols)) |>
  filter(grepl("^[A-Z]{3}$", country_code)) |>
  mutate(year = 2025, across(starts_with("wb_bready_dr_"), as.numeric)) |>
  as_tibble()

bready <- bready |>
  left_join(bready_dr, by = c("country_code", "year"))

bready <- bready |>
  add_plmetadata(
    source = url,
    other_info = "The data is from the World Bank B-READY dataset and represents various B-Ready pillar scores for countries."
  )

usethis::use_data(bready, overwrite = TRUE)