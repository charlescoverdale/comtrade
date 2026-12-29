#' Goods trade between countries
#'
#' Exports and imports of goods as each country reports them, by partner and product.
#'
#' Every trade is reported twice: as an export by one country and as an import by the
#' other. The two figures rarely agree. Most countries value exports at their own border
#' and imports with the freight and insurance it took to bring them in. Exports go by the
#' last known destination, and imports by where the goods were made.
#'
#' Without a key the UN sends at most 500 rows for one year at a time, and does not say
#' when it has left some out. This function splits larger requests, and stops if the rows
#' it gets do not match the UN's own count. A free key raises the limit: see [ct_set_key()].
#'
#' @param reporter The country reporting the trade, or several: ISO 3-letter codes such as
#'   `"GBR"`, or the UN's numbers. `"all"` is every country, without the totals the UN has
#'   for the EU and ASEAN.
#' @param partner The country traded with, or several. `"0"` (the default) or `"world"` is
#'   the total over all partners. `"all"` gives every partner and also a row for the
#'   world, so do not add them up.
#' @param commodity Product codes as text: `"TOTAL"` (the default), a Harmonised System
#'   code of 2, 4 or 6 digits such as `"2709"` for crude oil, or `"AG2"`, `"AG4"` or
#'   `"AG6"` for every code with so many digits. [ct_commodities()] searches the codes.
#'   Codes of different lengths overlap, so do not add them up.
#' @param flow `"X"` (exports), `"M"` (imports), `"RX"` (re-exports) or `"RM"`
#'   (re-imports). Re-exports are part of exports, and re-imports part of imports.
#' @param year Years from 1962. For monthly data also months, such as `202301`. `NULL` (the
#'   default) is the last year that all the countries have reported.
#' @param frequency `"A"` (annual) or `"M"` (monthly). The months do not always add up to
#'   the year, because countries revise them separately. Without a key, a year of monthly
#'   data takes twelve requests.
#' @param classification `"HS"` (Harmonised System, from 1988), `"SITC"` (Standard
#'   International Trade Classification, from 1962) or `"BEC"` (Broad Economic Categories,
#'   Revision 4, from 1995). HS and SITC give each country's data in the edition it used.
#'   `"S1"` to `"S4"` is one revision of SITC, and `"B5"` is BEC Revision 5, but the UN has
#'   each for some years only.
#' @param cache If `TRUE` (the default), keep the reply and use it again for a day.
#'   `FALSE` asks the UN again, and never uses a saved copy.
#'
#' @return A data frame with a row for each reporter, partner, flow, product and period:
#' \describe{
#'   \item{reporter, reporter_desc}{The UN's number and name for the reporting country}
#'   \item{partner, partner_desc}{The same for the partner. 0 is the world}
#'   \item{flow, flow_desc}{Trade flow}
#'   \item{commodity_code, commodity_desc}{Product}
#'   \item{year, period}{Year, and the year or month (`"202301"`) as text}
#'   \item{trade_value_usd}{Value in US dollars of the time}
#'   \item{net_weight_kg}{Net weight in kilograms, missing if not reported}
#'   \item{quantity, quantity_unit}{Quantity in the unit for the product, missing if not
#'     reported}
#'   \item{reporter_iso, partner_iso}{ISO 3-letter codes}
#' }
#' The UN keeps no row where there was no trade. A warning names the countries, years and
#' products that you asked for and that have no row.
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
  ct_country(reporter, "reporter")
  ct_country(partner, "partner")
  classification <- ct_classification(classification)
  commodity <- ct_commodity(commodity, classification)
  flow <- ct_flow(flow)
  frequency <- ct_frequency(frequency)
  ct_flag(cache, "cache")
  if (!is.null(year)) ct_period(year, frequency)
  if (is.null(year)) year <- ct_latest_year(reporter, cache)
  period <- ct_period(year, frequency)
  if (classification == "HS" && min(ct_years(period)) < 1988L) {
    cli::cli_abort(c("{.arg year}: the Harmonised System starts in 1988.",
                     i = "Use {.code classification = \"SITC\"} for earlier years."), call = NULL)
  }
  from <- ct_country(reporter, "reporter", ct_years(period))
  to <- ct_country(partner, "partner", ct_years(period))

  what <- paste0("the trade of ", if (is.null(from)) "every country" else ct_list(unique(ct_name(from))))
  x <- ct_fetch(frequency, classification, from, to, commodity, flow, period, cache = cache, what = what)
  ct_warn_missing(x, from, to, commodity, flow, period)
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

# Name what was asked for and has no row. That can mean no trade, or no report.
ct_warn_missing <- function(x, from, to, commodity, flow, period) {
  gaps <- character()
  # A country's total, or all its products, is missing only if it did not report. So
  # then look at exports and imports one by one.
  whole <- (is.null(to) || 0L %in% to) && any(grepl("^(TOTAL|AG.)$", commodity))
  sides <- if (whole) as.list(intersect(flow, c("X", "M")))
  if (!length(sides)) sides <- list(flow)
  name <- function(codes) countries$iso3[match(codes, countries$code)]
  # A country that split or merged has several codes, so go by its ISO code
  for (iso in unique(name(from))) {
    mine <- from[name(from) == iso]
    for (side in sides) {
      none <- setdiff(period, x$period[x$reporter %in% mine & x$flow %in% side])
      if (length(none)) {
        gaps <- c(gaps, paste0(ct_name(mine[length(mine)]), if (length(sides) > 1L) c(X = ", exports", M = ", imports")[[side]],
                               ": ", ct_spans(none)))
      }
    }
  }
  if (nrow(x)) {
    lost <- setdiff(name(to), name(x$partner))
    if (length(lost)) gaps <- c(gaps, paste("Trade with", ct_list(ct_name(to[match(lost, name(to))]))))
    lost <- setdiff(commodity[!grepl("^AG", commodity)], x$code)
    if (length(lost)) gaps <- c(gaps, paste("Product", ct_list(lost)))
  }
  if (length(gaps)) {
    more <- length(gaps) - 6L
    if (more > 1L) gaps <- c(gaps[1:6], paste("and", more, "more"))
    cli::cli_warn(c("The UN has no figures for these. There was no such trade, or it was not reported.",
                    stats::setNames(gsub("([{}])", "\\1\\1", gaps), rep("*", length(gaps)))), call = NULL)
  }
}

# "2001 to 2003, 2009"
ct_spans <- function(x) {
  x <- sort(as.integer(x))
  run <- split(x, cumsum(c(TRUE, diff(x) != 1L)))
  paste(vapply(run, function(r) paste(unique(range(r)), collapse = " to "), ""), collapse = ", ")
}

#' Trade balance
#'
#' Exports less imports of goods, by partner and year.
#'
#' Most countries count freight and insurance in the value of imports but not of exports,
#' so the balance is a little lower than it would be on one basis. Two countries' balances
#' with each other rarely mirror each other either: see [ct_trade()].
#'
#' The UN keeps no row where there was no trade, so a side with no row is 0. If the
#' country did not report its exports or its imports for the year at all, that side is
#' missing, and so is the balance.
#'
#' @inheritParams ct_trade
#' @param reporter The country, as an ISO 3-letter code such as `"GBR"`.
#' @param partner The country traded with, or several. `"0"` (the default) is the world,
#'   and `"all"` is every partner and the world.
#' @param commodity One product code. `"TOTAL"` (the default) is all goods.
#' @param year Years from 1988. `NULL` (the default) is the last year reported.
#' @return A data frame with columns `partner`, `partner_desc`, `year`, `exports`,
#'   `imports` and `balance`, in US dollars. The largest balances of each year, either way,
#'   come first.
#' @export
#' @examples
#' \donttest{
#' op <- options(comtrade.cache_dir = tempdir())
#' try({
#'   # US goods balance with China
#'   ct_balance("USA", partner = "CHN", year = 2023)
#' })
#' options(op)
#' }
ct_balance <- function(reporter, partner = "0", year = NULL, commodity = "TOTAL",
                       cache = TRUE) {
  ct_country(reporter, "reporter", many = FALSE)
  commodity <- ct_commodity(commodity, one = TRUE)
  x <- ct_trade(reporter, partner, commodity, c("X", "M"), year, cache = cache)
  out <- unique(x[c("partner", "partner_desc", "year")])
  side <- function(flow) {
    f <- x[x$flow == flow, ]
    f$trade_value_usd[match(paste(out$partner, out$year), paste(f$partner, f$year))]
  }
  out$exports <- side("X")
  out$imports <- side("M")
  gap <- is.na(out$exports) | is.na(out$imports)
  if (any(gap)) {
    # Was there no trade, or did the country not report that side at all?
    all <- x[x$partner == 0L & x$commodity_code == "TOTAL", ]
    if (!nrow(all)) all <- ct_trade(reporter, "0", "TOTAL", c("X", "M"), unique(out$year[gap]), cache = cache)
    out$exports[is.na(out$exports) & out$year %in% all$year[all$flow == "X"]] <- 0
    out$imports[is.na(out$imports) & out$year %in% all$year[all$flow == "M"]] <- 0
  }
  out$balance <- out$exports - out$imports
  out <- out[order(out$year, -abs(out$balance)), ]
  rownames(out) <- NULL
  out
}
