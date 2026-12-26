#' Countries and areas
#'
#' The UN's codes for the countries and areas that report trade.
#'
#' The UN uses its own number for some countries: 842 for the United States, 251
#' for France, 699 for India, 757 for Switzerland and 579 for Norway. The
#' functions in this package take ISO 3-letter codes and look up the number.
#' Countries that have split or merged have a code for each period, and the one
#' for the year asked for is used.
#'
#' @param cache No longer used. The list comes with the package.
#' @return A data frame with columns `code` (UN number), `iso3`, `name`,
#'   `is_group`, and `from` and `to`, the first and last years of a code that is
#'   limited to a period.
#' @export
#' @examples
#' head(ct_reporters())
#'
#' # Germany before and after 1990
#' subset(ct_reporters(), iso3 == "DEU")
ct_reporters <- function(cache = TRUE) {
  out <- countries[countries$reporter, c("code", "iso3", "name", "is_group", "from", "to")]
  rownames(out) <- NULL
  out
}

#' Search product codes
#'
#' Look for products in the UN's lists, which come with the package.
#'
#' @param query A word or phrase to find in the descriptions, or the first digits
#'   of a code. `NULL` (the default) returns the whole list.
#' @param level Digits of the code: `2`, `4` or `6` for the Harmonised System.
#'   `NULL` (the default) returns all levels.
#' @param classification `"HS"` (Harmonised System) or `"SITC"`, each with all
#'   its editions together, `"BEC"` (Revision 4) or `"EBOPS"` (services).
#' @return A data frame with columns `code`, `description`, `level` (number of
#'   characters in the code) and `parent`.
#' @export
#' @examples
#' ct_commodities("petroleum", level = 4)
#'
#' # Everything under chapter 26, ores
#' ct_commodities("26", level = 4)
#'
#' ct_commodities("transport", classification = "EBOPS")
ct_commodities <- function(query = NULL, level = NULL, classification = "HS") {
  type <- if (is.character(classification) && length(classification) == 1L) toupper(classification) else NA
  tbl <- switch(type, HS = hs, SITC = sitc, BEC = bec, EBOPS = ebops, NULL)
  if (is.null(tbl)) {
    cli::cli_abort("{.arg classification} must be one of {.val {c('HS', 'SITC', 'BEC', 'EBOPS')}}.")
  }
  tbl <- tbl[!grepl("X$|^TOTAL$", tbl$code), ]
  tbl$level <- nchar(tbl$code)
  if (is.null(tbl$parent)) tbl$parent <- ifelse(tbl$level > 1L, substr(tbl$code, 1L, tbl$level - 1L), NA)
  tbl <- tbl[c("code", "description", "level", "parent")]
  if (!is.null(level)) tbl <- tbl[tbl$level %in% level, ]
  if (!is.null(query)) {
    if (length(query) != 1L || is.na(query)) cli::cli_abort("{.arg query} must be one word, phrase or code.")
    query <- trimws(as.character(query))
    tbl <- tbl[startsWith(tbl$code, toupper(query)) |
                 grepl(tolower(query), tolower(tbl$description), fixed = TRUE), ]
  }
  rownames(tbl) <- NULL
  tbl
}

#' What a country has reported
#'
#' The years or months for which a country has data in UN Comtrade.
#'
#' @param reporter ISO 3-letter code of the country, such as `"GBR"`.
#' @param cache If `TRUE` (the default), keep the reply for a day.
#' @param type `"C"` (goods, the default) or `"S"` (services).
#' @param frequency `"A"` (annual, the default) or `"M"` (monthly, goods only).
#' @return A data frame with columns `year`, `period` (year or month, as text),
#'   `classification`, `type` and `frequency`, latest first. There is a row for
#'   each classification the UN holds a period in, so most years have several:
#'   use `unique(x$year)` to list the years. `H0` to `H6` are editions of the
#'   Harmonised System, `S1` to `S4` revisions of SITC, and `B4` and `B5`
#'   revisions of the Broad Economic Categories.
#' @export
#' @examples
#' \donttest{
#' op <- options(comtrade.cache_dir = tempdir())
#' try({
#'   head(ct_available("GBR"))
#' })
#' options(op)
#' }
ct_available <- function(reporter, cache = TRUE, type = "C", frequency = "A") {
  if (missing(reporter)) cli::cli_abort("{.arg reporter} is required, such as {.val GBR}.")
  if (!identical(type, "C") && !identical(type, "S")) {
    cli::cli_abort("{.arg type} must be {.val C} (goods) or {.val S} (services).")
  }
  frequency <- ct_frequency(frequency)
  now <- as.integer(format(Sys.Date(), "%Y"))
  codes <- ct_country(reporter, "reporter", c(1962L, now), many = FALSE)
  if (is.null(codes)) cli::cli_abort("Name one country in {.arg reporter}.")
  lists <- if (type == "S") "EB" else c("HS", "SS")
  out <- do.call(rbind, lapply(codes, ct_availability, type, frequency, lists, cache))
  if (nrow(out) == 0L) ct_warn_missing(codes[1L], integer(), "any year")
  out <- unique(out[order(-as.integer(out$period), out$classification), ])
  rownames(out) <- NULL
  out
}

ct_availability <- function(code, type, frequency, classification, cache) {
  one <- function(class) {
    name <- ct_cache_name("available", list(code, type, frequency, class))
    if (cache && !is.null(hit <- ct_cache_read(name))) return(hit)
    body <- ct_request(paste("public/v1/getDA", type, frequency, class, sep = "/"),
                       list(reporterCode = code), what = paste("the years reported by", ct_name(code)))
    d <- body$data
    if (!is.data.frame(d) || nrow(d) == 0L) return(NULL)
    out <- data.frame(year = ct_years(as.character(d$period)), period = as.character(d$period),
                      classification = as.character(d$classificationCode), type = type, frequency = frequency)
    if (cache) ct_cache_write(name, out)
    out
  }
  out <- do.call(rbind, lapply(classification, one))
  if (is.null(out)) {
    out <- data.frame(year = integer(), period = character(), classification = character(),
                      type = character(), frequency = character())
  }
  out
}
