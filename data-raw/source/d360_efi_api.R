# Pulls every indicator tagged "Data360" in CLIAR_Metadata_Prod_D360.xlsx and
# saves the country-year panel as `d360_efi_data`. The `efi` in the name is
# historical: the EFI API was decommissioned and its indicators now come from
# Data360 as well (see etl/00-update_metadata.R, section 1.3).

library(dplyr)
library(tidyr)
library(purrr)
library(stringr)
library(readxl)
library(janitor)
library(here)

if (!exists("ref_year")) {
  stop("`ref_year` must be set before sourcing d360_efi_api.R (see _targets.R).", call. = FALSE)
}

# Stop at the last completed year: some sources (e.g. IMF) publish projections
# for the current and future years.
start_year <- 1990
end_year <- ref_year - 1

metadata <- read_excel(
  here("data-raw", "input", "cliar", "CLIAR_Metadata_Prod_D360.xlsx")
)

# Indicators with no Data360 series under their metadata ID ----------------

# Data360 publishes IMF COFOG expenditure as IMF_GFS_COFOG, keyed by COFOG
# function code, sector and unit. It covers general government (S13) from 2017
# only, whereas the EFI series ("G14") ran from 1990 and mixed central and
# general government coverage, so levels and history differ from earlier
# vintages. The `G14` in the variable names is kept for downstream continuity.
cofog_sector <- "S13"
cofog_breakdowns <- tibble::tribble(
  ~variable, ~indicator, ~unit,
  "IMF_GFSCOFOG_GEAF_G14_GDP_PT",  "IMF_GFS_GF043_T", "PT_GDP",
  "IMF_GFSCOFOG_GED_G14_GDP_PT",   "IMF_GFS_GF02_T",  "PT_GDP",
  "IMF_GFSCOFOG_GEDC_G14_GDP_PT",  "IMF_GFS_GF0220_T", "PT_GDP",
  "IMF_GFSCOFOG_GEDM_G14_GDP_PT",  "IMF_GFS_GF0210_T", "PT_GDP",
  "IMF_GFSCOFOG_GEDNEC_G14_GDP_PT", "IMF_GFS_GF025_T", "PT_GDP",
  "IMF_GFSCOFOG_GEDR_G14_GDP_PT",  "IMF_GFS_GF0240_T", "PT_GDP",
  "IMF_GFSCOFOG_GEDTO_G14_PT",     "IMF_GFS_GF02_T",  "PT_POTO",
  "IMF_GFSCOFOG_GEE_G14_GDP_PT",   "IMF_GFS_GF09_T",  "PT_GDP",
  "IMF_GFSCOFOG_GEEE_G14_GDP_PT",  "IMF_GFS_GF0960_T", "PT_GDP",
  "IMF_GFSCOFOG_GEEL_G14_GDP_PT",  "IMF_GFS_GF0950_T", "PT_GDP",
  "IMF_GFSCOFOG_GEEN_G14_GDP_PT",  "IMF_GFS_GF0930_T", "PT_GDP",
  "IMF_GFSCOFOG_GEEO_G14_GDP_PT",  "IMF_GFS_GF0980_T", "PT_GDP",
  "IMF_GFSCOFOG_GEEP_G14_GDP_PT",  "IMF_GFS_GF091_T", "PT_GDP",
  "IMF_GFSCOFOG_GEER_G14_GDP_PT",  "IMF_GFS_GF0970_T", "PT_GDP",
  "IMF_GFSCOFOG_GEES_G14_GDP_PT",  "IMF_GFS_GF092_T", "PT_GDP",
  "IMF_GFSCOFOG_GEET_G14_GDP_PT",  "IMF_GFS_GF094_T", "PT_GDP",
  "IMF_GFSCOFOG_GEETO_G14_PT",     "IMF_GFS_GF09_T",  "PT_POTO",
  "IMF_GFSCOFOG_GEGPB_G14_GDP_PT", "IMF_GFS_GF0140_T", "PT_GDP",
  "IMF_GFSCOFOG_GEGPC_G14_GDP_PT", "IMF_GFS_GF011_T", "PT_GDP",
  "IMF_GFSCOFOG_GEGPT_G14_GDP_PT", "IMF_GFS_GF0180_T", "PT_GDP",
  "IMF_GFSCOFOG_GEHW_G14_GDP_PT",  "IMF_GFS_GF0630_T", "PT_GDP",
  "IMF_GFSCOFOG_GEL_G14_GDP_PT",   "IMF_GFS_GF07_T",  "PT_GDP",
  "IMF_GFSCOFOG_GELH_G14_GDP_PT",  "IMF_GFS_GF073_T", "PT_GDP",
  "IMF_GFSCOFOG_GELM_G14_GDP_PT",  "IMF_GFS_GF0712_T", "PT_GDP",
  "IMF_GFSCOFOG_GELP_G14_GDP_PT",  "IMF_GFS_GF074_T", "PT_GDP",
  "IMF_GFSCOFOG_GELR_G14_GDP_PT",  "IMF_GFS_GF075_T", "PT_GDP",
  "IMF_GFSCOFOG_GELTO_G14_PT",     "IMF_GFS_GF07_T",  "PT_POTO",
  "IMF_GFSCOFOG_GENB_G14_GDP_PT",  "IMF_GFS_GF0540_T", "PT_GDP",
  "IMF_GFSCOFOG_GENM_G14_GDP_PT",  "IMF_GFS_GF0510_T", "PT_GDP",
  "IMF_GFSCOFOG_GENO_G14_GDP_PT",  "IMF_GFS_GF0560_T", "PT_GDP",
  "IMF_GFSCOFOG_GENP_G14_GDP_PT",  "IMF_GFS_GF0530_T", "PT_GDP",
  "IMF_GFSCOFOG_GENR_G14_GDP_PT",  "IMF_GFS_GF0550_T", "PT_GDP",
  "IMF_GFSCOFOG_GENTO_G14_PT",     "IMF_GFS_GF05_T",  "PT_POTO",
  "IMF_GFSCOFOG_GENW_G14_GDP_PT",  "IMF_GFS_GF0520_T", "PT_GDP",
  "IMF_GFSCOFOG_GEP_G14_GDP_PT",   "IMF_GFS_GF03_T",  "PT_GDP",
  "IMF_GFSCOFOG_GEPF_G14_GDP_PT",  "IMF_GFS_GF0320_T", "PT_GDP",
  "IMF_GFSCOFOG_GEPL_G14_GDP_PT",  "IMF_GFS_GF0330_T", "PT_GDP",
  "IMF_GFSCOFOG_GEPO_G14_GDP_PT",  "IMF_GFS_GF0360_T", "PT_GDP",
  "IMF_GFSCOFOG_GEPP_G14_GDP_PT",  "IMF_GFS_GF0340_T", "PT_GDP",
  "IMF_GFSCOFOG_GEPR_G14_GDP_PT",  "IMF_GFS_GF0350_T", "PT_GDP",
  "IMF_GFSCOFOG_GEPS_G14_GDP_PT",  "IMF_GFS_GF0310_T", "PT_GDP",
  "IMF_GFSCOFOG_GEPTO_G14_PT",     "IMF_GFS_GF03_T",  "PT_POTO",
  "IMF_GFSCOFOG_GESP_G14_GDP_PT",  "IMF_GFS_GF10_T",  "PT_GDP",
  "IMF_GFSCOFOG_GESPP_G14_GDP_PT", "IMF_GFS_GF1090_T", "PT_GDP",
  "IMF_GFSCOFOG_GESPR_G14_GDP_PT", "IMF_GFS_GF1080_T", "PT_GDP",
  "IMF_GFSCOFOG_GESPS_G14_GDP_PT", "IMF_GFS_GF101_T", "PT_GDP",
  "IMF_GFSCOFOG_GESPTO_G14_PT",    "IMF_GFS_GF10_T",  "PT_POTO",
  "IMF_GFSCOFOG_GESPU_G14_GDP_PT", "IMF_GFS_GF1050_T", "PT_GDP",
  "IMF_GFSCOFOG_GETO_G14_GDP_PT",  "IMF_GFS_TOTOUT_T", "PT_GDP"
)

# Data360 serves WWBI as one indicator split by dimensions (sex, industry,
# education, occupation), where EFI had one indicator per split. Each former
# EFI indicator is recovered by filtering the matching dimension values; without
# the filter, an arbitrary split would be kept.
# Dimension codes: _T = total, _Z = not applicable, INED/INHE/INPA = education/
# health/public administration industry, OCSN = senior officials,
# ISCED11_5T8 = tertiary education. The public female-to-male wage ratio
# (WAG_PUBS_FM) uses the mean rather than the median.
wwbi_breakdowns <- tibble::tribble(
  ~variable,                      ~indicator,                  ~sex, ~breakdown_1,    ~breakdown_2,
  "WB_WWBI_BI_EMP_FRML_PB_ED_ZS", "WB_WWBI_BI_EMP_FRML_PB",    "_T", "WB_WWBI_INED", "_Z",
  "WB_WWBI_BI_EMP_FRML_PB_HE_ZS", "WB_WWBI_BI_EMP_FRML_PB",    "_T", "WB_WWBI_INHE", "_Z",
  "WB_WWBI_BI_EMP_FRML_PB_ZS",    "WB_WWBI_BI_EMP_FRML_PB",    "_T", "_Z",           "_Z",
  "WB_WWBI_BI_EMP_PWRK_ED_PB_ZS", "WB_WWBI_BI_EMP_PWRK",       "_T", "WB_WWBI_INED", "_Z",
  "WB_WWBI_BI_EMP_PWRK_HE_PB_ZS", "WB_WWBI_BI_EMP_PWRK",       "_T", "WB_WWBI_INHE", "_Z",
  "WB_WWBI_BI_EMP_TOTL_NO",       "WB_WWBI_BI_EMP_TOTL_NO",    "_T", "_Z",           "_Z",
  "WB_WWBI_BI_EMP_TOTL_NO_ED",    "WB_WWBI_BI_EMP_TOTL_NO",    "_T", "WB_WWBI_INED", "_Z",
  "WB_WWBI_BI_EMP_TOTL_NO_HE",    "WB_WWBI_BI_EMP_TOTL_NO",    "_T", "WB_WWBI_INHE", "_Z",
  "WB_WWBI_BI_EMP_TOTL_NO_PA",    "WB_WWBI_BI_EMP_TOTL_NO",    "_T", "WB_WWBI_INPA", "_Z",
  "WB_WWBI_BI_EMP_TOTL_PB_TT_ZS", "WB_WWBI_BI_EMP_TOTL_PB_TT_ZS", "_T", "ISCED11_5T8", "_Z",
  "WB_WWBI_BI_PWK_PRVS_TT_ZS",    "WB_WWBI_BI_PWK_PRVS_ED",    "_T", "ISCED11_5T8",  "_Z",
  "WB_WWBI_BI_PWK_PUBS_TT_ZS",    "WB_WWBI_BI_PWK_PUBS_ED",    "_T", "ISCED11_5T8",  "_Z",
  "WB_WWBI_BI_PWK_PUBS_FE_ZS",    "WB_WWBI_BI_PWK_PUBS_FE",    "F",  "_Z",           "_Z",
  "WB_WWBI_BI_PWK_PUBS_SN_FE_ZS", "WB_WWBI_BI_PWK_PUBS_FE",    "F",  "WB_WWBI_OCSN", "_Z",
  "WB_WWBI_BI_PWK_PUBS_NO",       "WB_WWBI_BI_PWK_PUBS_NO",    "_T", "_Z",           "_Z",
  "WB_WWBI_BI_PWK_PUBS_NO_ED",    "WB_WWBI_BI_PWK_PUBS_NO",    "_T", "WB_WWBI_INED", "_Z",
  "WB_WWBI_BI_PWK_PUBS_NO_HE",    "WB_WWBI_BI_PWK_PUBS_NO",    "_T", "WB_WWBI_INHE", "_Z",
  "WB_WWBI_BI_PWK_PUBS_NO_PA",    "WB_WWBI_BI_PWK_PUBS_NO",    "_T", "WB_WWBI_INPA", "_Z",
  "WB_WWBI_BI_PWK_TOTL_NO",       "WB_WWBI_BI_PWK_TOTL_NO",    "_T", "_Z",           "_Z",
  "WB_WWBI_BI_PWK_TOTL_NO_ED",    "WB_WWBI_BI_PWK_TOTL_NO",    "_T", "WB_WWBI_INED", "_Z",
  "WB_WWBI_BI_PWK_TOTL_NO_HE",    "WB_WWBI_BI_PWK_TOTL_NO",    "_T", "WB_WWBI_INHE", "_Z",
  "WB_WWBI_BI_PWK_TOTL_NO_PA",    "WB_WWBI_BI_PWK_TOTL_NO",    "_T", "WB_WWBI_INPA", "_Z",
  "WB_WWBI_BI_WAG_CPRS_PB_ZS",    "WB_WWBI_BI_WAG_CPRS_PB_ZS", "_T", "_Z",           "_Z",
  "WB_WWBI_BI_WAG_CPRS_PV_ZS",    "WB_WWBI_BI_WAG_CPRS_PV_ZS", "_T", "_Z",           "_Z",
  "WB_WWBI_BI_WAG_PREM_ED_GP",    "WB_WWBI_BI_WAG_PREM_PE",    "_T", "WB_WWBI_INED", "_Z",
  "WB_WWBI_BI_WAG_PREM_HE_GP",    "WB_WWBI_BI_WAG_PREM_PE",    "_T", "WB_WWBI_INHE", "_Z",
  "WB_WWBI_BI_WAG_PREM_PB_GP",    "WB_WWBI_BI_WAG_PREM_PE",    "_T", "_Z",           "_Z",
  "WB_WWBI_BI_WAG_PUBS_FM",       "WB_WWBI_BI_WAG_PUBS_FM",    "_T", "WB_WWBI_MEAN", "_Z",
  "WB_WWBI_BI_WAG_TOTL_GD_ZS",    "WB_WWBI_BI_WAG_TOTL_GD_ZS", "_T", "_Z",           "_Z",
  "WB_WWBI_BI_WAG_TOTL_PB_ZS",    "WB_WWBI_BI_WAG_TOTL_PB_ZS", "_T", "_Z",           "_Z"
)

# Data360 dropped the LPI database; WDI republishes the customs score.
lpi_variable <- "WB_LPI_LP_LPI_CUST_XQ"
lpi_wdi_indicator <- "WB_WDI_LP_LPI_CUST_XQ"

# Built in their own scripts from other sources: SPI in spi.R, WBL in wbl.R.
sourced_elsewhere <- c(
  "WB.SPI.DIM4.1.CEN.INDEX",
  "WB.SPI.DIM4.1.SVY.INDEX",
  "WB.SPI.DIM5.2.INDEX",
  "WB.WBL.SG.LAW.INDX"
)

# Requests -------------------------------------------------------------------

indicators <- metadata |>
  filter(
    Process == "Data360",
    !is.na(Indicator_ID),
    !Indicator_ID %in% sourced_elsewhere
  ) |>
  select(Indicator_ID) |>
  mutate(
    dataset = map_chr(Indicator_ID, extract_dataset_id),
    variable = str_replace_all(Indicator_ID, "[.-]", "_")
  )

# Pulling a WWBI or COFOG indicator without a breakdown rule would keep an
# arbitrary split, so it is skipped instead.
unmapped_indicators <- indicators |>
  filter(
    (dataset == "WB.WWBI" & !variable %in% wwbi_breakdowns[["variable"]]) |
      (dataset == "IMF.GFSCOFOG" & !variable %in% cofog_breakdowns[["variable"]])
  ) |>
  pull(Indicator_ID)

indicators <- indicators |>
  filter(!Indicator_ID %in% unmapped_indicators)

# Data360 IDs are the metadata IDs with dots and hyphens as underscores
# (e.g. WB.GTMI.I-12 -> WB_GTMI_I_12), except for the remapped indicators.
requests <- indicators |>
  left_join(
    select(wwbi_breakdowns, variable, wwbi_indicator = indicator),
    by = "variable"
  ) |>
  left_join(
    select(cofog_breakdowns, variable, cofog_indicator = indicator),
    by = "variable"
  ) |>
  mutate(
    database_id = case_when(
      dataset == "IMF.GFSCOFOG" ~ "IMF_GFS_COFOG",
      variable == lpi_variable ~ "WB_WDI",
      .default = str_replace_all(dataset, fixed("."), "_")
    ),
    indicator = case_when(
      variable == lpi_variable ~ lpi_wdi_indicator,
      .default = coalesce(wwbi_indicator, cofog_indicator, variable)
    )
  ) |>
  distinct(database_id, indicator)

# API pull -------------------------------------------------------------------

fetch_database <- function(database_id, indicators) {
  # Filtering years on the server skips pages that would be dropped anyway
  # (WDI goes back to 1960, IMF series include projections).
  extra_query <- c(
    list(timePeriodFrom = start_year, timePeriodTo = end_year),
    if (database_id == "IMF_GFS_COFOG") list(SECTOR = cofog_sector)
  )

  extract_data_from_api(
    dataset_id = database_id,
    indicator_ids = indicators,
    extra_query = extra_query,
    batch_size = indicators_per_request
  )[[2]]
}

# The API slows down sharply on deep pages of a query with many indicators:
# batching every indicator of a database took 17 minutes, one request per
# indicator about 3 (batches of 5 were no faster).
indicators_per_request <- 1

requests_by_database <- requests |>
  summarise(indicators = list(indicator), .by = database_id)

d360_raw <- map2(
  requests_by_database[["database_id"]],
  requests_by_database[["indicators"]],
  fetch_database
) |>
  list_rbind()

# Map Data360 series back to metadata variables ------------------------------

wwbi_data <- d360_raw |>
  filter(DATABASE_ID == "WB_WWBI") |>
  inner_join(
    wwbi_breakdowns,
    by = c(
      "INDICATOR" = "indicator",
      "SEX" = "sex",
      "COMP_BREAKDOWN_1" = "breakdown_1",
      "COMP_BREAKDOWN_2" = "breakdown_2"
    )
  )

cofog_data <- d360_raw |>
  filter(DATABASE_ID == "IMF_GFS_COFOG") |>
  inner_join(
    cofog_breakdowns,
    by = c("INDICATOR" = "indicator", "UNIT_MEASURE" = "unit")
  )

other_data <- d360_raw |>
  filter(!DATABASE_ID %in% c("WB_WWBI", "IMF_GFS_COFOG")) |>
  mutate(
    variable = if_else(INDICATOR == lpi_wdi_indicator, lpi_variable, INDICATOR)
  )

d360_long <- bind_rows(other_data, wwbi_data, cofog_data) |>
  filter(REF_AREA != "AGGREGATE") |>
  transmute(
    country_code = REF_AREA,
    year = as.integer(TIME_PERIOD),
    variable,
    value = as.numeric(OBS_VALUE)
  ) |>
  filter(between(year, start_year, end_year)) |>
  distinct()

# Two values for the same series, country and year would mean a breakdown is
# missing from the rules above; failing beats keeping whichever row the API
# happened to return first.
conflicting_keys <- d360_long |>
  count(country_code, year, variable) |>
  filter(n > 1)

if (nrow(conflicting_keys) > 0) {
  stop(
    "Data360 returned conflicting values for ",
    n_distinct(conflicting_keys[["variable"]]), " indicator(s): ",
    paste(unique(conflicting_keys[["variable"]]), collapse = ", "),
    call. = FALSE
  )
}

# A request can succeed (HTTP 200) and still return zero rows when an
# indicator ID is stale, so check what actually came back.
missing_variables <- setdiff(indicators[["variable"]], d360_long[["variable"]])

if (length(missing_variables) > 0) {
  warning(
    length(missing_variables), " requested indicator(s) returned no data:\n",
    paste0("  - ", missing_variables, collapse = "\n"),
    call. = FALSE
  )
}

if (length(unmapped_indicators) > 0) {
  warning(
    length(unmapped_indicators), " WWBI/COFOG indicator(s) were skipped ",
    "because they have no breakdown rule:\n",
    paste0("  - ", unmapped_indicators, collapse = "\n"),
    call. = FALSE
  )
}

# Wide panel and derived indicators -----------------------------------------

# PFM MIS index: count of GTMI systems in place, rescaled to 0-1.
# I-5 FMIS, I-6 TSA, I-7 tax MIS, I-8 customs, I-13 debt management,
# I-14 public investment management.
# TODO: I-12 (e-procurement) has been left out since commit c3e2543 without a
# recorded reason; confirm whether that is intended.
d360_efi_data <- d360_long |>
  pivot_wider(names_from = variable, values_from = value) |>
  clean_names() |>
  mutate(
    wb_gtmi_pfm_mis = scale_values(
      wb_gtmi_i_5 + wb_gtmi_i_6 + wb_gtmi_i_7 + wb_gtmi_i_8 +
        wb_gtmi_i_13 + wb_gtmi_i_14
    )
  ) |>
  arrange(country_code, year) |>
  add_plmetadata(
    source = "World Bank Data360 API",
    other_info = "Data360 indicators from CLIAR_Metadata_Prod_D360.xlsx, including those formerly pulled from the EFI API"
  )

usethis::use_data(d360_efi_data, overwrite = TRUE)
