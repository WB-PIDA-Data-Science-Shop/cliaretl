# ========== Import Section
library(readxl)
library(dplyr)
library(tidyr)
library(httr)
library(jsonlite)
library(stringr)
library(lubridate)
library(janitor)
library(here)

# ============= Dummy Inputs for Testing
start_year <- 1990
end_year <- 2024
patch_bool <- 'TRUE'
patch_bool <- ifelse(patch_bool == 'FALSE', FALSE, TRUE)
og_file_path <- "/data-raw/cliar/"

# =================== Data Read
dbv_df <- read_excel(
  here("data-raw", "input", "cliar", "CLIAR_Metadata_Prod_D360.xlsx")
)

dbvars_dt <- read_excel("data-raw/input/cliar/db_variables.xlsx")

# ======== OBJECT INITIALIZATION
# Dictionary of country names for conversion later on in the code
Country_DICT <- c(
  'DZA' = 'Algeria', 'AFG' = 'Afghanistan', 'ALB' = 'Albania', 'ASM' = 'American Samoa',
  'AND' = 'Andorra', 'AGO' = 'Angola', 'ATG' = 'Antigua and Barbuda', 'ARG' = 'Argentina',
  'ARM' = 'Armenia', 'ABW' = 'Aruba', 'AUS' = 'Australia', 'AUT' = 'Austria',
  'AZE' = 'Azerbaijan', 'BHS' = 'Bahamas', 'BHR' = 'Bahrain', 'BGD' = 'Bangladesh',
  'BRB' = 'Barbados', 'BLR' = 'Belarus', 'BEL' = 'Belgium', 'BLZ' = 'Belize',
  'BEN' = 'Benin', 'BMU' = 'Bermuda', 'BTN' = 'Bhutan', 'BOL' = 'Bolivia',
  'BIH' = 'Bosnia and Herzegovina', 'BWA' = 'Botswana', 'BRA' = 'Brazil',
  'BRN' = 'Brunei Darussalam', 'BGR' = 'Bulgaria', 'BFA' = 'Burkina Faso',
  'BDI' = 'Burundi', 'KHM' = 'Cambodia', 'CMR' = 'Cameroon', 'CAN' = 'Canada',
  'CPV' = 'Cape Verde', 'CYM' = 'Cayman Islands', 'CAF' = 'Central African Republic',
  'TCD' = 'Chad', 'CHL' = 'Chile', 'CHN' = 'China', 'COL' = 'Colombia', 'COM' = 'Comoros',
  'COG' = 'Congo', 'COD' = 'Congo, The Democratic Republic of ', 'CRI' = 'Costa Rica',
  'CIV' = "Cote d'Ivoire", 'HRV' = 'Croatia', 'CUB' = 'Cuba', 'CUW' = 'Curaçao',
  'CYP' = 'Cyprus', 'CZE' = 'Czechia', 'DNK' = 'Denmark', 'DJI' = 'Djibouti',
  'DMA' = 'Dominica', 'DOM' = 'Dominican Republic', 'ECU' = 'Ecuador',
  'EGY' = 'Egypt', 'SLV' = 'El Salvador', 'GNQ' = 'Equatorial Guinea',
  'ERI' = 'Eritrea', 'EST' = 'Estonia', 'ETH' = 'Ethiopia', 'FRO' = 'Faroe Islands',
  'FJI' = 'Fiji', 'FIN' = 'Finland', 'FRA' = 'France', 'PYF' = 'French Polynesia',
  'GAB' = 'Gabon', 'GMB' = 'Gambia', 'GEO' = 'Georgia', 'DEU' = 'Germany',
  'GHA' = 'Ghana', 'GIB' = 'Gibraltar', 'GRC' = 'Greece', 'GRL' = 'Greenland',
  'GRD' = 'Grenada', 'GUM' = 'Guam', 'GTM' = 'Guatemala', 'GIN' = 'Guinea',
  'GNB' = 'Guinea-Bissau', 'GUY' = 'Guyana', 'HTI' = 'Haiti', 'HND' = 'Honduras',
  'HKG' = 'Hong Kong', 'HUN' = 'Hungary', 'ISL' = 'Iceland', 'IND' = 'India',
  'IDN' = 'Indonesia', 'IRN' = 'Iran, Islamic Republic of', 'IRQ' = 'Iraq',
  'IRL' = 'Ireland', 'IMN' = 'Isle of Man', 'ISR' = 'Israel', 'ITA' = 'Italy',
  'JAM' = 'Jamaica', 'JPN' = 'Japan', 'JOR' = 'Jordan', 'KAZ' = 'Kazakstan',
  'KEN' = 'Kenya', 'KIR' = 'Kiribati', 'PRK' = "Korea, Democratic People's Republic of",
  'KOR' = 'Korea, Republic of', 'XKX' = 'Kosovo (temporary code)', 'KWT' = 'Kuwait',
  'KGZ' = 'Kyrgyzstan', 'LAO' = "Lao, People's Democratic Republic", 'LVA' = 'Latvia',
  'LBN' = 'Lebanon', 'LSO' = 'Lesotho', 'LBR' = 'Liberia', 'LBY' = 'Libyan Arab Jamahiriya',
  'LIE' = 'Liechtenstein', 'LTU' = 'Lithuania', 'LUX' = 'Luxembourg',
  'MAC' = 'Macao', 'MKD' = 'Macedonia, The Former Yugoslav Republic Of', 'MDG' = 'Madagascar',
  'MWI' = 'Malawi', 'MYS' = 'Malaysia', 'MDV' = 'Maldives', 'MLI' = 'Mali', 'MLT' = 'Malta',
  'MHL' = 'Marshall Islands', 'MRT' = 'Mauritania', 'MUS' = 'Mauritius', 'MEX' = 'Mexico',
  'FSM' = 'Micronesia, Federated States of', 'MDA' = 'Moldova, Republic of', 'MCO' = 'Monaco',
  'MNG' = 'Mongolia', 'MNE' = 'Montenegro', 'MAR' = 'Morocco', 'MOZ' = 'Mozambique',
  'MMR' = 'Myanmar', 'NAM' = 'Namibia', 'NRU' = 'Nauru', 'NPL' = 'Nepal',
  'NLD' = 'Netherlands', 'NCL' = 'New Caledonia', 'NZL' = 'New Zealand',
  'NIC' = 'Nicaragua', 'NER' = 'Niger', 'NGA' = 'Nigeria', 'MNP' = 'Northern Mariana Islands',
  'NOR' = 'Norway', 'OMN' = 'Oman', 'PAK' = 'Pakistan', 'PLW' = 'Palau',
  'PSE' = 'Palestinian Territory, Occupied', 'PAN' = 'Panama', 'PNG' = 'Papua New Guinea',
  'PRY' = 'Paraguay', 'PER' = 'Peru', 'PHL' = 'Philippines', 'POL' = 'Poland',
  'PRT' = 'Portugal', 'PRI' = 'Puerto Rico', 'QAT' = 'Qatar', 'SRB' = 'Republic of Serbia',
  'ROU' = 'Romania', 'RUS' = 'Russia Federation', 'RWA' = 'Rwanda',
  'KNA' = 'Saint Kitts & Nevis', 'LCA' = 'Saint Lucia', 'MAF' = 'Saint Martin',
  'VCT' = 'Saint Vincent and the Grenadines', 'WSM' = 'Samoa',
  'SMR' = 'San Marino', 'STP' = 'Sao Tome and Principe',
  'SAU' = 'Saudi Arabia', 'SEN' = 'Senegal', 'SYC' = 'Seychelles',
  'SLE' = 'Sierra Leone', 'SGP' = 'Singapore', 'SXM' = 'Sint Maarten', 'SVK' = 'Slovakia',
  'SVN' = 'Slovenia', 'SLB' = 'Solomon Islands', 'SOM' = 'Somalia', 'ZAF' = 'South Africa',
  'SSD' = 'South Sudan', 'ESP' = 'Spain', 'LKA' = 'Sri Lanka', 'SDN' = 'Sudan',
  'SUR' = 'Suriname', 'SWZ' = 'Swaziland', 'SWE' = 'Sweden', 'CHE' = 'Switzerland',
  'SYR' = 'Syrian Arab Republic', 'TWN' = 'Taiwan, Province of China',
  'TJK' = 'Tajikistan', 'TZA' = 'Tanzania, United Republic of',
  'THA' = 'Thailand', 'TLS' = 'Timor-Leste', 'TGO' = 'Togo', 'TON' = 'Tonga',
  'TTO' = 'Trinidad and Tobago', 'TUN' = 'Tunisia', 'TUR' = 'Turkey',
  'TKM' = 'Turkmenistan', 'TCA' = 'Turks and Caicos Islands', 'TUV' = 'Tuvalu',
  'UGA' = 'Uganda', 'UKR' = 'Ukraine', 'ARE' = 'United Arab Emirates',
  'GBR' = 'United Kingdom', 'USA' = 'United States', 'URY' = 'Uruguay',
  'UZB' = 'Uzbekistan', 'VUT' = 'Vanuatu', 'VEN' = 'Venezuela', 'VNM' = 'Vietnam',
  'VGB' = 'Virgin Islands, British', 'VIR' = 'Virgin Islands, U.S.',
  'YEM' = 'Yemen', 'ZMB' = 'Zambia', 'ZWE' = 'Zimbabwe'
)

# =====================================
# Create the Source List for The API calls
d360_SOURCE_DICT <- list()

# The EFI API was decommissioned, so metadata rows tagged "EFI" are now pulled
# from Data360. These EFI datasets have no Data360 counterpart under the same
# indicator IDs and are skipped:
# - WB.gti (GTMI vintages before 2022) is not published in Data360
retired_efi_datasets <- c("WB.gti")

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
# the filter, the later distinct() would silently keep an arbitrary split.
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

# Data360 does not publish these under the metadata IDs, but they are already
# built elsewhere: SPI in spi.R (SPI_DIM4_1_INDEX, SPI_DIM5_2_INDEX), WBL in
# wbl.R (WBL bulk files), and the LPI customs score by the WDI pull at the end
# of this script.
sourced_elsewhere <- c(
  "WB.SPI.DIM4.1.CEN.INDEX",
  "WB.SPI.DIM4.1.SVY.INDEX",
  "WB.SPI.DIM5.2.INDEX",
  "WB.WBL.SG.LAW.INDX",
  "WB.LPI.LP.LPI.CUST.XQ"
)

pullable_rows <- dbv_df |>
  filter(
    !is.na(Indicator_ID),
    Process %in% c("Data360", "EFI"),
    !Indicator_ID %in% sourced_elsewhere
  ) |>
  mutate(
    dataset_key = vapply(as.character(Indicator_ID), extract_dataset_id, character(1)),
    variable = gsub("[.-]", "_", Indicator_ID)
  )

# WWBI indicators without a breakdown rule are skipped rather than pulled with
# an arbitrary split.
skipped_indicators <- pullable_rows |>
  filter(
    dataset_key %in% retired_efi_datasets |
      (dataset_key == "WB.WWBI" & !variable %in% wwbi_breakdowns[["variable"]]) |
      (dataset_key == "IMF.GFSCOFOG" & !variable %in% cofog_breakdowns[["variable"]])
  ) |>
  pull(Indicator_ID)

expected_variables <- character()

for (row_index in seq_len(nrow(pullable_rows))) {
  current_row <- pullable_rows[row_index, ]
  dataset_key <- current_row[["dataset_key"]]
  indicator_id <- current_row[["Indicator_ID"]]

  if (indicator_id %in% skipped_indicators || is.na(dataset_key) || dataset_key == "nan") {
    next
  }

  expected_variables <- c(expected_variables, current_row[["variable"]])

  # Data360 spells hyphens as underscores (e.g. GTMI I-12)
  request_id <- gsub("-", ".", indicator_id)

  if (dataset_key == "WB.WWBI") {
    request_id <- wwbi_breakdowns[["indicator"]][wwbi_breakdowns[["variable"]] == current_row[["variable"]]]
  }

  if (dataset_key == "IMF.GFSCOFOG") {
    request_id <- cofog_breakdowns[["indicator"]][cofog_breakdowns[["variable"]] == current_row[["variable"]]]
    # Data360 spells the database IMF_GFS_COFOG; the dots become underscores below
    dataset_key <- "IMF.GFS.COFOG"
  }

  if (!request_id %in% d360_SOURCE_DICT[[dataset_key]]) {
    d360_SOURCE_DICT[[dataset_key]] <- append(d360_SOURCE_DICT[[dataset_key]], request_id)
  }
}

# ------------------ Initialize Variables ------------------

year_range <- start_year:end_year

# ------------------ Convert Dictionary to Data Frame ------------------

Indicator_Dict <- lapply(d360_SOURCE_DICT, function(vals) gsub("\\.", "_", vals))
names(Indicator_Dict) <- gsub("\\.", "_", names(d360_SOURCE_DICT))

df_d360 <- tibble::tibble(
  DATABASE_ID = rep(names(Indicator_Dict), lengths(Indicator_Dict)),
  INDICATOR = unlist(Indicator_Dict)
) %>% mutate(Status = 0)

# ------------------ D360 API Pull ------------------

d360_full_data <- data.frame()

for (row_index in seq_len(nrow(df_d360))) {
  current_dataset <- df_d360$DATABASE_ID[row_index]
  current_indicators <- df_d360$INDICATOR[row_index]

  extra_query <- if (current_dataset == "IMF_GFS_COFOG") list(SECTOR = cofog_sector)

  result <- extract_data_from_api(current_dataset, current_indicators, 'd360', extra_query = extra_query)

  if (result[[1]] == 'ERROR') {
    next
  } else {
    api_pull <- result[[2]]
    d360_full_data <- bind_rows(d360_full_data, api_pull)
    df_d360$Status[row_index] <- 1
  }
}

d360_full_data <- distinct(d360_full_data)

wwbi_data <- d360_full_data |>
  filter(DATABASE_ID == "WB_WWBI") |>
  inner_join(
    wwbi_breakdowns,
    by = c(
      "INDICATOR" = "indicator",
      "SEX" = "sex",
      "COMP_BREAKDOWN_1" = "breakdown_1",
      "COMP_BREAKDOWN_2" = "breakdown_2"
    )
  ) |>
  mutate(INDICATOR = variable) |>
  select(-variable)

cofog_data <- d360_full_data |>
  filter(DATABASE_ID == "IMF_GFS_COFOG") |>
  inner_join(
    cofog_breakdowns,
    by = c("INDICATOR" = "indicator", "UNIT_MEASURE" = "unit")
  ) |>
  mutate(INDICATOR = variable) |>
  select(-variable)

d360_full_data <- d360_full_data |>
  filter(!DATABASE_ID %in% c("WB_WWBI", "IMF_GFS_COFOG")) |>
  bind_rows(wwbi_data, cofog_data)

# A request can succeed (HTTP 200) and still return zero rows when an indicator
# ID is stale, so check what actually came back and not just the status codes.
missing_indicators <- setdiff(expected_variables, unique(d360_full_data[["INDICATOR"]]))

if (length(missing_indicators) > 0) {
  warning(
    length(missing_indicators), " requested indicator(s) returned no data:\n",
    paste0("  - ", missing_indicators, collapse = "\n"),
    call. = FALSE
  )
}

if (length(skipped_indicators) > 0) {
  warning(
    length(skipped_indicators), " metadata indicator(s) were skipped (no Data360 equivalent):\n",
    paste0("  - ", skipped_indicators, collapse = "\n"),
    call. = FALSE
  )
}

d360_data <- d360_full_data %>%
  select(INDICATOR, REF_AREA, TIME_PERIOD, OBS_VALUE) %>%
  rename(ISO3 = REF_AREA, Year = TIME_PERIOD)%>%
  distinct(INDICATOR, ISO3, Year, .keep_all = TRUE)

d360_wide_df <- d360_data %>%
  pivot_wider(names_from = INDICATOR, values_from = OBS_VALUE)

d360_wide_df$Year <- as.integer(d360_wide_df$Year)

d360_efi_data <- d360_wide_df %>%
  filter(Year >= start_year & Year <= end_year) %>%
  filter(ISO3 != "AGGREGATE")

d360_efi_data_pre_clean <- d360_efi_data %>%
  mutate(across(
    .cols = where(is.character) & !c("ISO3", "Year"),
    .fns = ~ as.numeric(.)
  ))


#### prepare the data to match db_variables specifications
d360_efi_data_clean <-
d360_efi_data_pre_clean |>
  clean_names() |>
  # fix enterprise surveys variable name
  rename_with(
    \(x) str_replace(x, "wb_survey", "wb_es_ic_frm"),
    .cols = starts_with("wb_survey")
  ) |>
  # create PFM MIS indicator by summing over the following and rescaling:
  # GTMI_I-12       Is there an e-Procurement System in place? (foreign and domestic debt)
  # GTMI_I-13       Is there a Debt Management System (DMS) in place? (foreign and domestic debt)
  # GTMI_I-14       Is there a Public Investment Management System (PIMS) in place?
  # GTMI_I-8        Is there a Customs System in place?
  # GTMI_I-7        Is there a Tax Management Information System in place?
  # GTMI_I-6        Is there a TSA supported by FMIS to automate payments and bank reconciliation?
  # GTMI_I-5        Is there an operational FMIS in place to support core PFM functions?
  rowwise() |>
  mutate(
    wb_gtmi_pfm_mis = sum(
      # wb_gtmi_i_12,
      wb_gtmi_i_13,
      wb_gtmi_i_14,
      wb_gtmi_i_8,
      wb_gtmi_i_7,
      wb_gtmi_i_6,
      wb_gtmi_i_5
    )
  ) |>
  ungroup() |>
  mutate(
    wb_gtmi_pfm_mis = scale_values(wb_gtmi_pfm_mis)
  ) |>
  # edit WJP indicators to: (1) use 2018 data for 2017 in WJP and drop data if year < 2015
  arrange(
    iso3, year
  ) |>
  mutate(
    across(
      starts_with("wjp_rol"),
      ~ case_when(
        year == 2017 ~ lead(.), # use 2018 data for 2017
        year < 2015 ~ NA, # drop data if year < 2015
        T ~ .
      )
    )
  ) |>
  select(
    country_code = iso3,
    year,
    everything()
  )

d360_efi_data <- d360_efi_data_clean 

# |>
#   # Generate an average index of the census and survey indexes
#   mutate(
#     wb_spi_census_and_survey_index = rowMeans(
#       cbind(wb_spi_dim4_1_cen_index, wb_spi_dim4_1_svy_index),
#       na.rm = TRUE
#     )
#   ) |>
#   select(-wb_spi_dim4_1_cen_index, -wb_spi_dim4_1_svy_index
#   ) |>
#   rename(
#     wb_spi_std_and_methods = wb_spi_dim5_2_index
#   )

### include a couple more indicators
wdi_dt <- get_data360_api(dataset_id = "WB_WDI", indicator_id = c("WB_WDI_LP_LPI_CUST_XQ"))
# spi_dt <- get_data360_api(dataset_id = "WB_SPI", indicator_id = c("SPI_DIM4_1_INDEX", "SPI_DIM5_2_INDEX"))
# wbl_dt <- get_data360_api(dataset_id = "WB_WBL", indicator_id = "GD_WBL_OVL")
wdi_dt <- 
  wdi_dt |>
  mutate(year = as.numeric(as.integer(year)),
         wb_wdi_lp_lpi_cust_xq = as.numeric(wb_wdi_lp_lpi_cust_xq))

d360_efi_data <- 
  d360_efi_data |>
  full_join(wdi_dt, by = c("country_code", "year"))
### quickly add pipeline metadata to the d360_efi_data
d360_efi_data <-
  d360_efi_data |>
  add_plmetadata(source = "World Bank & EFI Data 360 API",
                 other_info = "Data collected for EFI and Data 360 indicators")

d360_efi_data <- 
  d360_efi_data |>
  rename(wb_lpi_lp_lpi_cust_xq = "wb_wdi_lp_lpi_cust_xq")


### write package data for lazy loading
usethis::use_data(d360_efi_data, overwrite = TRUE)

