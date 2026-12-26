#' Goods trade between countries
#'
#' Imports and exports of goods from the UN Comtrade database, by reporting
#' country, partner and product.
#'
#' Exports are valued free on board and imports with insurance and freight, so
#' one country's exports to another rarely equal the other's reported imports.
#'
#' Without a key the UN sends at most 500 rows for one year at a time. Larger
#' requests are split and joined, which is slower. A free key raises the limit:
#' see [ct_set_key()].
#'
#' @param reporter The country reporting the trade, or several: ISO 3-letter
#'   codes such as `"GBR"`, or the UN's numbers. `"all"` for every country.
#' @param partner The country traded with, or several. `"0"` (the default) or
#'   `"world"` is the total over all partners. `"all"` gives every partner, along
#'   with a row for the world, so do not add them up.
#' @param commodity Product codes as text: `"TOTAL"` (the default), a
#'   Harmonised System code of 2, 4 or 6 digits such as `"2709"` for crude oil,
#'   or `"AG2"`, `"AG4"` or `"AG6"` for every code with so many digits.
#'   [ct_commodities()] searches the codes. SITC also has `"AG1"`, `"AG3"` and
#'   `"AG5"`, but many products stop short of five digits, so those rows do not
#'   add up to the total.
#' @param flow `"X"` (exports), `"M"` (imports), `"RX"` (re-exports) or `"RM"`
#'   (re-imports). Re-exports are part of exports and re-imports part of imports.
#' @param year Years from 1962. With monthly data also months, such as `202301`.
#'   `NULL` (the default) is the last year the country has reported.
#' @param frequency `"A"` (annual) or `"M"` (monthly). A year of monthly data is
#'   twelve requests without a key.
#' @param classification `"HS"` (Harmonised System, from 1988) or `"SS"` (SITC,
#'   from 1962), each in the edition the country used. A single edition is `"H0"`
#'   to `"H6"` or `"S1"` to `"S4"`, and `"B4"` or `"B5"` is Broad Economic
#'   Categories.
#' @param cache If `TRUE` (the default), keep the reply for 24 hours.
#'
#' @return A data frame with a row for each reporter, partner, flow, product and
#'   period:
#' \describe{
#'   \item{reporter, reporter_desc}{UN code and name of the reporting country}
#'   \item{partner, partner_desc}{UN code and name of the partner}
#'   \item{flow, flow_desc}{Trade flow}
#'   \item{commodity_code, commodity_desc}{Product}
#'   \item{year, period}{Year, and the year or month (`"202301"`) as text}
#'   \item{trade_value_usd}{Value in US dollars}
#'   \item{net_weight_kg}{Net weight in kilograms, missing if not reported}
#'   \item{quantity, quantity_unit}{Quantity in the unit for the product, missing
#'     if not reported}
#'   \item{reporter_iso, partner_iso}{ISO 3-letter codes}
#' }
#' No rows means that no trade was reported. A warning names any reporter with
#' none at all.
#' @export
#' @examples
#' \donttest{
#' op <- options(comtrade.cache_dir = tempdir())
#' try({
#'   # UK exports and imports of goods
#'   ct_trade("GBR", year = 2023)
#'
#'   # US imports of crude oil from Saudi Arabia
#'   ct_trade("USA", partner = "SAU", commodity = "2709", flow = "M", year = 2023)
#' })
#' options(op)
#' }
ct_trade <- function(reporter,
                     partner = "0",
                     commodity = "TOTAL",
                     flow = c("X", "M"),
                     year = NULL,
                     frequency = "A",
                     classification = "HS",
                     cache = TRUE) {
  if (missing(reporter)) {
    cli::cli_abort("{.arg reporter} is required, such as {.val GBR}.")
  }
  frequency <- ct_frequency(frequency)
  classification <- ct_classification(classification)
  commodity <- ct_commodity(commodity, classification)
  flow <- ct_flow(flow)
  if (is.null(year)) year <- ct_latest_year(ct_country(reporter, "reporter"), "C", cache)
  period <- ct_period(year, frequency)
  from <- ct_country(reporter, "reporter", ct_years(period))
  to <- ct_country(partner, "partner", ct_years(period))

  what <- paste0("goods trade", if (!is.null(from)) paste0(" of ", ct_list(from)))
  x <- ct_fetch("C", frequency, classification, from, to, commodity, flow, period, cache = cache, what = what)
  if (is.null(x)) x <- ct_no_rows()
  if (nrow(x) == 0L && classification == "HS" && max(ct_years(period)) < 1988L) {
    cli::cli_warn(c("The Harmonised System starts in 1988.",
                    i = "Use {.code classification = \"SS\"} for earlier years."))
  } else {
    ct_warn_missing(from, x$reporter, period)
  }
  x <- x[order(x$reporter_iso, x$partner, x$period, match(x$flow, flow), x$code), ]
  out <- data.frame(
    x[c("reporter", "reporter_desc", "partner", "partner_desc", "flow", "flow_desc")],
    commodity_code = x$code, commodity_desc = x$desc, year = x$year, period = x$period,
    trade_value_usd = x$value, net_weight_kg = x$weight, quantity = x$quantity, quantity_unit = x$unit,
    x[c("reporter_iso", "partner_iso")]
  )
  rownames(out) <- NULL
  out
}

#' Services trade
#'
#' Imports and exports of services from the UN Comtrade database, in the
#' Extended Balance of Payments Services classification (EBOPS).
#'
#' Fewer countries report services than goods, and later: the United Kingdom's
#' figures stop in 2019, for example. Codes changed with the 2010 edition of the
#' classification, and some countries use a third set of letters, so ask
#' [ct_commodities()] with `classification = "EBOPS"` and check which code a
#' country uses.
#'
#' @inheritParams ct_trade
#' @param service EBOPS codes as text. `"TOTAL"` (the default) is all services,
#'   whichever edition a country uses.
#' @param flow `"X"` (exports) or `"M"` (imports).
#' @param year Years from 2000. `NULL` (the default) is the last year the country
#'   has reported.
#'
#' @return A data frame with columns `reporter`, `reporter_desc`, `partner`,
#'   `partner_desc`, `flow`, `flow_desc`, `service_code`, `service_desc`, `year`,
#'   `trade_value_usd`, `reporter_iso` and `partner_iso`.
#' @export
#' @examples
#' \donttest{
#' op <- options(comtrade.cache_dir = tempdir())
#' try({
#'   # German services exports and imports
#'   ct_services("DEU", year = 2023)
#' })
#' options(op)
#' }
ct_services <- function(reporter,
                        partner = "0",
                        service = "TOTAL",
                        flow = c("X", "M"),
                        year = NULL,
                        cache = TRUE) {
  if (missing(reporter)) {
    cli::cli_abort("{.arg reporter} is required, such as {.val GBR}.")
  }
  if (!is.character(service) || length(service) == 0L || anyNA(service)) {
    cli::cli_abort("{.arg service} must be text, such as {.val TOTAL}.")
  }
  service <- unique(toupper(trimws(service)))
  flow <- ct_flow(flow)
  if (is.null(year)) year <- ct_latest_year(ct_country(reporter, "reporter"), "S", cache)
  period <- ct_period(year)
  from <- ct_country(reporter, "reporter", ct_years(period))
  to <- ct_country(partner, "partner", ct_years(period))
  # All services is 200 in the 2002 and 2010 editions, and S in the third set.
  codes <- unique(unlist(lapply(service, function(s) if (s == "TOTAL") c("200", "S") else s)))

  what <- paste0("services trade", if (!is.null(from)) paste0(" of ", ct_list(from)))
  x <- ct_fetch("S", "A", "EB", from, to, codes, flow, period, cache = cache, what = what)
  if (is.null(x)) x <- ct_no_rows()
  ct_warn_missing(from, x$reporter, period)
  x <- x[order(x$reporter_iso, x$partner, x$period, match(x$flow, flow), x$code), ]
  if ("TOTAL" %in% service) {
    # Never both totals for the same trade
    total <- x$code %in% c("200", "S")
    x <- x[!total | !duplicated(paste(x$reporter, x$partner, x$period, x$flow, total)), ]
  }
  out <- data.frame(
    x[c("reporter", "reporter_desc", "partner", "partner_desc", "flow", "flow_desc")],
    service_code = x$code, service_desc = x$desc, year = x$year, trade_value_usd = x$value,
    x[c("reporter_iso", "partner_iso")]
  )
  rownames(out) <- NULL
  out
}

ct_frequency <- function(x) {
  x <- if (is.character(x) && length(x) == 1L) toupper(x) else NA
  if (!x %in% c("A", "M")) {
    cli::cli_abort("{.arg frequency} must be {.val A} (annual) or {.val M} (monthly).", call = NULL)
  }
  x
}

# "France, Germany and 3 others"
ct_list <- function(codes) {
  n <- ct_name(codes)
  if (length(n) > 3L) n <- c(n[1:2], paste(length(n) - 2L, "others"))
  if (length(n) > 1L) paste(paste(n[-length(n)], collapse = ", "), "and", n[length(n)]) else n
}

ct_no_rows <- function() {
  ct_rows(data.frame(reporterCode = integer()))
}
