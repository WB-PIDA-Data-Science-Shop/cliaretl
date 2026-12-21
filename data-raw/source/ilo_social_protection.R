##############################################################
##### ILO SDG 1.3.1: SOCIAL PROTECTION EFFECTIVE COVERAGE #####
##############################################################

### SDG indicator 1.3.1, proportion of the population covered by at least one
### social protection benefit (%), from ILOSTAT (series SDG_0131_SEX_SOC_RT_A).
### The UN SDG Global Database republishes the same series as SI_COV_BENFTS;
### ILOSTAT is the primary source and has more country-years. Replaces ASPIRE
### coverage as the benchmarked coverage measure in Labor and Social Protection.

library(dplyr)
library(readr)

url <- "https://rplumber.ilo.org/data/indicator/?id=SDG_0131_SEX_SOC_RT_A&format=.csv"

ilo_raw <- read_csv(url, show_col_types = FALSE)

ilo_social_protection <- ilo_raw |>
  # headline series: both sexes, covered by at least one benefit
  # (the other classif1 values are per-contingency breakdowns: pension, child, etc.)
  filter(sex == "SEX_T", classif1 == "SOC_CONTIG_TOTAL") |>
  transmute(
    country_code = if_else(ref_area == "KOS", "XKX", ref_area), # ILO codes Kosovo as KOS
    year = as.integer(time),
    ilo_si_cov_benfts = as.numeric(obs_value)
  ) |>
  filter(country_code %in% unique(wb_country_list$country_code)) |>
  distinct(country_code, year, .keep_all = TRUE) |>
  arrange(country_code, year)

ilo_social_protection <- ilo_social_protection |>
  add_plmetadata(source = url,
                 other_info = "ILOSTAT bulk API, SDG_0131_SEX_SOC_RT_A (sex = total, at least one benefit), pulled 12/18/2026")

usethis::use_data(ilo_social_protection, overwrite = TRUE)
