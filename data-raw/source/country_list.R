## code to prepare `country_list` dataset goes here
library(readxl)
library(here)
library(dplyr)
library(readr)
library(stringr)
library(openxlsx)
library(janitor)
library(countrycode)

# read-in -----------------------------------------------------------------
# read in world bank standard country codes and mutate them to be compatible
# with the other files

# Download the file
# last updated: 12/10/2026
wb_country_list_temp <- curl::curl_download(
  "https://ddh-openapi.worldbank.org/resources/DR0095333/download",
  destfile = tempfile(fileext = ".xlsx")
)

wb_country_list <- wb_country_list_temp |>
  read_xlsx(
   sheet = "composition"
) |>
  transmute(
    country_code = WB_Country_Code,
    country_name = WB_Country_Name,
    group = WB_Group_Name,
    group_code = WB_Group_Code
  ) |>
  # exclude non-WB member countries
  filter(
    country_code != "CUB" &
      country_code != "PRK"
  )

# country income group and region
wb_country_income_and_region <- read_xlsx(
  wb_country_list_temp,
  sheet = "List of economies"
) |>
  transmute(
    country_code = Code,
    country_name = Economy,
    region = Region,
    income_group = `Income group`
  ) |>
  # exclude non-WB member countries
  filter(
    country_code != "CUB" &
      country_code != "PRK"
  )

# fcv: duplicated from data-raw/source/fcv.R so that the fcv group can be
# merged into wb_country_list and wb_country_groups within this script
# note that starting in FY2027, the World Bank publishes two separate lists:
# 1. Public FCV List and 2. Institutional Fragility List
# for simplicity, we combine them
# last updated: 7/21/2026
fcv_input <- read.xlsx(
  here("data-raw", "input", "wb", "fcv.xlsx")
)

wb_country_list_original <- read_rds(
  here("data-raw", "input", "wb", "wb_country_list.rds")
)

# process -----------------------------------------------------------------
# note that North America is not included in this list
wb_regions <- c(
  "Africa Eastern and Southern",
  "Africa Western and Central",
  "East Asia & Pacific",
  "Europe & Central Asia",
  "Latin America & Caribbean",
  "Middle East & North Africa",
  "South Asia"
)

wb_country_groups_economic <- tibble(
  group_name = c("European Union", "OECD members"),
  group_category = "Economic"
)

wb_country_groups_income <- wb_country_list |>
  filter(
    str_detect(group, "income$")
  ) |>
  distinct(group) |>
  transmute(
    group_name = group,
    group_category = "Income"
  ) |>
  arrange(
    group_name
  )

wb_country_groups_region <- tibble(
    group_name = c(wb_regions, "North America"),
    group_category = "Region"
  ) |>
  add_row(
    group_name = c("Arab World", "Central Europe and the Baltics"),
    group_category = "Region"
  ) |>
  arrange(
    group_name
  )

wb_country_groups_fcv <- tibble(
  group_name = "Fragile, Conflict and Violence (FCV)",
  group_category = "Fragility"
)

wb_country_groups <- bind_rows(
  wb_country_groups_economic,
  wb_country_groups_income,
  wb_country_groups_region,
  wb_country_groups_fcv
)

# the fcv source uses its own country names (e.g. "Democratic Republic of
# Congo"), so names are aligned to the WB standard to keep country_name
# consistent across groups within wb_country_list
fcv <- fcv_input |>
  clean_names() |>
  transmute(
    country_name = country,
    group = wb_country_groups_fcv[["group_name"]],
    group_code = "FCV"
  ) |>
  mutate(
    country_code = countrycode(country_name, origin = "country.name", dest = "wb")
  ) |>
  select(-country_name) |>
  left_join(
    wb_country_list |> distinct(country_code, country_name),
    by = "country_code"
  ) |>
  transmute(
    country_code,
    country_name,
    group,
    group_code
  )

wb_country_list <- wb_country_list |>
  inner_join(
    wb_country_groups |> select(group = group_name),
    by = "group"
  ) |>
  bind_rows(fcv) |>
  mutate(
    country_name = if_else(
      country_name == "Vietnam",
      "Viet Nam",
      country_name
    )
  )

# these are the countries that have had their income classification modified
wb_country_list |>
  distinct(country_code, group) |>
  anti_join(
    wb_country_list_original |> distinct(country_code, group_name) |> rename(group = group_name)
  )

# quality control --------------------------------------------------------
# verify that country codes and names combinations are unique
wb_country_list |>
  distinct(country_code, country_name) |>
  count(country_code) |>
  filter(n > 1)


wb_income_and_region |>
  distinct(country_code, country_name) |>
  count(country_code) |>
  filter(n > 1)

# add metadata ------------------------------------------------------------

wb_country_list <- wb_country_list |>
  add_plmetadata(source = "https://ddh-openapi.worldbank.org/resources/DR0095333/download (Country group classification) and https://www.worldbank.org/en/topic/fragilityconflictviolence/brief/classification-of-fragile-and-conflict-affected-situations (FCV classification)",
                 other_info = "2026 classification")

wb_country_groups <- wb_country_groups |>
  add_plmetadata(source = "https://ddh-openapi.worldbank.org/resources/DR0095333/download (Country group classification) and https://www.worldbank.org/en/topic/fragilityconflictviolence/brief/classification-of-fragile-and-conflict-affected-situations (FCV classification)",
                 other_info = "2026 classification")

wb_income_and_region <- wb_country_income_and_region |>
  add_plmetadata(source = "https://ddh-openapi.worldbank.org/resources/DR0095333/download",
                 other_info = "2026 classification")

# write-out ---------------------------------------------------------------
usethis::use_data(wb_country_list, overwrite = TRUE)
usethis::use_data(wb_country_groups, overwrite = TRUE)
usethis::use_data(wb_income_and_region, overwrite = TRUE)
