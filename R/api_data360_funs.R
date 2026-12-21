
#' Extract Dataset ID from Indicator Name
#'
#' This function extracts the EFI source (dataset ID) required for an API pull
#' from a given indicator name. It identifies and returns the substring between
#' the first and second occurrences of a specified delimiter character.
#'
#' @param input_id A character string representing the full indicator name.
#' @param splitchar A character string used as the delimiter to split the input. Default is \code{'.'}.
#'
#' @return A character string representing the extracted dataset ID. If the delimiter
#'         is not found twice, the original \code{input_id} is returned.
#'
#' @examples
#' extract_dataset_id("WDI.GDP.PC")
#' extract_dataset_id("IMF.WEO.GDP", splitchar = ".")
#'
#' @importFrom stringr str_locate fixed
#'
#' @export
#'
extract_dataset_id <- function(input_id, splitchar = '.') {
  # Find first occurrence of splitchar
  first_dot_index <- str_locate(input_id, fixed(splitchar))[1]

  if (!is.na(first_dot_index)) {
    # Find second occurrence of splitchar
    remaining_string <- substr(input_id, first_dot_index + 1, nchar(input_id))
    second_dot_pos <- str_locate(remaining_string, fixed(splitchar))[1]

    if (!is.na(second_dot_pos)) {
      second_dot_index <- first_dot_index + second_dot_pos
      return(substr(input_id, 1, second_dot_index - 1))
    }
  }

  return(input_id)
}

#' Extract Data from the World Bank Data360 API
#'
#' Retrieves observations from the Data360 API, either for specific indicators
#' or, when `indicator_ids` is `NULL`, for an entire dataset. Results are paged
#' through automatically.
#'
#' @details
#' - Indicators are requested in batches of `batch_size` per call, which keeps
#'   the number of requests low without making URLs too long.
#' - Transient server errors are retried up to three times. Any request that
#'   still fails stops with an error, so a broken pull cannot silently produce
#'   an incomplete dataset.
#' - The number of rows downloaded is checked against the count reported by the
#'   API.
#' - Columns that are empty for every row are dropped.
#'
#' @param dataset_id A character string with the Data360 database ID
#'        (e.g. \code{"WB_WDI"}).
#' @param indicator_ids An optional character vector of indicator IDs
#'        (e.g. \code{"WB_WDI_NY_GDP_MKTP_CD"}). If \code{NULL} (the default),
#'        the entire dataset is downloaded.
#' @param source Kept for backwards compatibility; only \code{"d360"} is
#'        supported since the EFI API was decommissioned.
#' @param verbose Logical; if \code{TRUE}, prints each request URL and retry.
#' @param extra_query Optional named list of additional query filters
#'        (e.g. \code{list(SECTOR = "S13")}).
#' @param batch_size Maximum number of indicators per request.
#'
#' @return A list of length two: the string \code{"SUCCESS"} and a tibble with
#'   the requested observations. The list shape is kept for backwards
#'   compatibility; failures raise an error rather than returning
#'   \code{"ERROR"}.
#'
#' @examples
#' \dontrun{
#' # Specific indicators
#' gdp <- extract_data_from_api(
#'   dataset_id = "WB_WDI",
#'   indicator_ids = "WB_WDI_NY_GDP_MKTP_CD"
#' )[[2]]
#'
#' # Entire dataset
#' gtmi <- extract_data_from_api(dataset_id = "WB_GTMI")[[2]]
#' }
#'
#' @export
#'
extract_data_from_api <- function(dataset_id,
                                  indicator_ids = NULL,
                                  source = "d360",
                                  verbose = FALSE,
                                  extra_query = NULL,
                                  batch_size = 50) {
  if (source != "d360") {
    stop(
      "Only source = \"d360\" is supported: the EFI API was decommissioned.",
      call. = FALSE
    )
  }

  indicator_batches <- if (is.null(indicator_ids)) {
    list(NULL)
  } else {
    indicator_ids <- unique(indicator_ids)
    split(indicator_ids, ceiling(seq_along(indicator_ids) / batch_size))
  }

  data <- lapply(
    indicator_batches,
    \(batch) fetch_data360_pages(dataset_id, batch, extra_query, verbose)
  ) |>
    dplyr::bind_rows() |>
    dplyr::select(dplyr::where(\(column) !all(is.na(column)))) |>
    tibble::as_tibble()

  list("SUCCESS", data)
}

#' Download every page of one Data360 query
#'
#' @inheritParams extract_data_from_api
#' @noRd
fetch_data360_pages <- function(dataset_id, indicator_ids, extra_query, verbose) {
  query <- c(
    list(DATABASE_ID = dataset_id),
    if (!is.null(indicator_ids)) list(INDICATOR = paste(indicator_ids, collapse = ",")),
    extra_query
  )

  pages <- list()
  rows_fetched <- 0

  # The API serves at most 1000 rows per page, so step `skip` by the rows
  # actually returned rather than assuming a page size.
  repeat {
    page <- request_data360_page(c(query, skip = rows_fetched), verbose)
    page_rows <- NROW(page[["value"]])

    if (rows_fetched == 0) {
      expected_rows <- page[["count"]]
    }

    pages <- c(pages, list(page[["value"]]))
    rows_fetched <- rows_fetched + page_rows

    if (page_rows == 0 || rows_fetched >= expected_rows) {
      break
    }
  }

  if (rows_fetched != expected_rows) {
    stop(
      "Data360 reported ", expected_rows, " rows for ", dataset_id,
      " but ", rows_fetched, " were downloaded.",
      call. = FALSE
    )
  }

  dplyr::bind_rows(pages)
}

#' Request one page from the Data360 API
#'
#' @noRd
request_data360_page <- function(query, verbose) {
  url <- httr::modify_url(
    "https://data360api.worldbank.org/data360/data",
    query = query
  )

  if (verbose) {
    message(url)
  }

  # Client errors (4xx, e.g. an unknown dataset) will not fix themselves on
  # retry; server errors and timeouts often do.
  response <- httr::RETRY(
    "GET",
    url,
    times = 3,
    terminate_on = 400:499,
    quiet = !verbose
  )

  if (httr::http_error(response) ||
      !grepl("application/json", httr::http_type(response), fixed = TRUE)) {
    stop(
      "Data360 request failed (HTTP ", httr::status_code(response), "): ",
      url,
      call. = FALSE
    )
  }

  jsonlite::fromJSON(httr::content(response, as = "text", encoding = "UTF-8"))
}
