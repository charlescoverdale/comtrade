#' Goods trade between countries
#'
#' Exports and imports of goods as each country reports them, by partner and product.
#'
#' Every trade is reported twice: as an export by one country and as an import by the
#' other. The two figures rarely agree. Most countries value exports at their own border
#' and imports with the freight and insurance it took to bring them in. Exports go by the
#' last known destination, and imports by where the goods were made. Some countries value
#' imports without freight and insurance. In 2023 they included Canada, Mexico and South
#' Africa.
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
#'   \item{net_weight_kg}{Net weight in kilograms}
#'   \item{quantity, quantity_unit}{Quantity in the unit for the product}
#'   \item{reporter_iso, partner_iso}{ISO 3-letter codes}
#'   \item{weight_estimated, quantity_estimated}{`TRUE` if the country did not report it and
#'     the UN put in an estimate}
#' }
#' The UN keeps no row where there was no trade. A warning names the countries, partners,
#' flows, products and years that you asked for and that have no row.
#'
#' @section Weights and quantities:
#' Many are the UN's estimates, not reports: more than half of the weights in the first
#' 500 rows of China's exports of machinery for 2023. The UN works many of them out from the
#' value and a standard price, so a price per kilogram based on them says nothing new.
#' Leave out the rows where `weight_estimated` or `quantity_estimated` is `TRUE`. Where
#' there is neither a report nor an estimate, the figure is missing.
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
  ct_trade_rows(reporter, partner, commodity, flow, year, frequency, classification, cache)
}

# ct_balance() uses this as well, with `by_flow = FALSE`: see ct_warn_missing()
ct_trade_rows <- function(reporter, partner, commodity, flow, year, frequency = "A", classification = "HS",
                          cache = TRUE, by_flow = TRUE) {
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
  ct_warn_missing(x, from, to, commodity, flow, period, by_flow)
  x <- x[order(x$reporter_iso, x$partner, x$period, match(x$flow, flow), x$code), ]
  out <- data.frame(
    x[c("reporter", "reporter_desc", "partner", "partner_desc", "flow", "flow_desc")],
    commodity_code = x$code, commodity_desc = x$desc, year = x$year, period = x$period,
    trade_value_usd = x$value, net_weight_kg = x$weight, quantity = x$quantity, quantity_unit = x$unit,
    x[c("reporter_iso", "partner_iso", "weight_estimated", "quantity_estimated")]
  )
  rownames(out) <- NULL
  out
}

# Name what was asked for and has no row: a whole country if all of its rows are missing,
# and otherwise the partner, flow or product. That can mean no trade, or no report.
# `by_flow = FALSE` is for ct_balance(), which sees to a missing side itself.
ct_warn_missing <- function(x, from, to, commodity, flow, period, by_flow = TRUE) {
  # A country that split or merged has several codes, so go by its ISO code
  iso <- function(codes) countries$iso3[match(codes, countries$code)]
  name <- stats::setNames(ct_name(rev(c(from, to))), iso(rev(c(from, to))))
  # A country's total is missing only if it did not report, so then do look at each side
  if (!by_flow && !(0L %in% to && "TOTAL" %in% commodity)) flow <- NULL
  have <- data.frame(reporter = iso(x$reporter), partner = iso(x$partner), flow = x$flow, code = x$code, period = x$period)
  gaps <- lost <- empty <- NULL
  groups <- grepl("^AG", commodity)
  # Every country is NULL, and "AG2" is every product: any row will do for those. If there
  # is none at all, leave it at that, and don't go on to single products.
  for (group in sort(unique(groups), decreasing = TRUE)) {
    asked <- list(reporter = unique(iso(from)), partner = unique(iso(to)), flow = flow,
                  code = if (!group) commodity[!groups], period = period)
    asked <- asked[lengths(asked) > 0L]
    # One number for each combination of the columns in `by`. NA is something not asked for.
    key <- function(d, by) Reduce(function(k, b) k * length(asked[[b]]) + match(d[[b]], asked[[b]]), by, 0)
    grid <- expand.grid(asked, stringsAsFactors = FALSE)
    rest <- setdiff(names(asked), "code")
    grid <- grid[!key(grid, rest) %in% empty, , drop = FALSE]
    if (nrow(grid) == 0L) break
    none <- !key(grid, names(asked)) %in% key(have, names(asked))
    # With every country and every partner there is nobody to name, so this adds nothing
    for (who in intersect(c("reporter", "partner"), names(asked))) {
      lost <- rbind(lost, unique(data.frame(iso3 = as.character(grid[[who]][none]), year = as.integer(substr(grid$period[none], 1L, 4L)))))
    }
    if (group) empty <- key(grid, rest)[none]
    # From the least to the most detail, telling each gap once
    told <- !none
    details <- setdiff(names(asked), c("reporter", "period"))
    for (n in 0:length(details)) for (extra in utils::combn(details, n, simplify = FALSE)) {
      by <- intersect(names(asked), c("reporter", extra))
      k <- key(grid, c(by, "period"))
      new <- !told & !k %in% k[!none]
      if (!any(new)) next
      told <- told | new
      gaps <- rbind(gaps, data.frame(what = ct_gap(grid[new, ], by, asked, name), period = grid$period[new]))
    }
  }
  if (is.null(gaps)) return(invisible())
  gaps <- vapply(split(gaps$period, factor(gaps$what, unique(gaps$what))), function(p) ct_spans(unique(p)), "")
  gaps <- paste0(names(gaps), ": ", gaps)
  more <- length(gaps) - 6L
  if (more > 1L) gaps <- c(gaps[1:6], paste("and", more, "more"))
  hints <- ct_before(lost)
  text <- function(x, bullet) stats::setNames(gsub("([{}])", "\\1\\1", x), rep(bullet, length(x)))
  cli::cli_warn(c("The UN has no figures for these. Either there was no such trade, or it was not reported.",
                  text(gaps, "*"), text(hints, "i")), call = NULL)
}

# "United Kingdom with South Africa, exports, product 2601", from rows of a grid. Says
# the things in `by`, and what there was only one of, unless that is the world or the total.
ct_gap <- function(rows, by, asked, name) {
  say <- function(k, before, words = identity) {
    if (!k %in% names(asked)) return("")
    v <- rows[[k]]
    one <- length(asked[[k]]) == 1L
    if (!k %in% by && !one) return("")
    ifelse(one & v %in% c("W00", "TOTAL"), "", paste0(before, words(v)))
  }
  flows <- c(X = "exports", M = "imports", RX = "re-exports", RM = "re-imports")
  paste0(if (!"reporter" %in% names(asked)) "Every country" else say("reporter", "", function(v) name[v]),
         say("partner", " with ", function(v) name[v]),
         say("flow", ", ", function(v) ifelse(v %in% names(flows), flows[v], paste("flow", v))),
         say("code", ", product "))
}

# Where the trade of a country is in the years before it reported by itself
ct_before <- function(lost) {
  parts <- list(`711` = c("ZAF", "BWA", "LSO", "NAM", "SWZ"), `58` = "LUX", `200` = c("CZE", "SVK"),
                `891` = c("SRB", "MNE"), `890` = c("SRB", "MNE", "HRV", "SVN", "BIH", "MKD"), `736` = "SSD", `230` = "ERI",
                `810` = c("RUS", "UKR", "BLR", "MDA", "EST", "LVA", "LTU", "GEO", "ARM", "AZE", "KAZ", "KGZ", "TJK", "TKM", "UZB"))
  out <- character()
  for (code in names(parts)) {
    old <- countries[countries$code == as.integer(code), ]
    start <- countries$from[match(lost$iso3, countries$iso3)]
    hit <- lost$iso3 %in% parts[[code]] & lost$year < start & lost$year <= old$to & (is.na(old$from) | lost$year >= old$from)
    if (any(hit)) {
      who <- countries$name[match(unique(lost$iso3[hit]), countries$iso3)]
      # The two codes can overlap by a year. The UN's name ends in the last year, "(...1999)".
      last <- min(old$to, start[hit] - 1L)
      out <- c(out, sprintf("Up to %d the UN has %s under \"%s\", which is %s.", last, ct_list(who), code,
                            sub(" *\\(\\.\\.\\.[0-9]{4}\\)$", "", old$name)))
    }
  }
  out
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
  x <- ct_trade_rows(reporter, partner, commodity, c("X", "M"), year, cache = cache, by_flow = FALSE)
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
    if (!nrow(all)) all <- ct_trade_rows(reporter, "0", "TOTAL", c("X", "M"), unique(out$year[gap]), cache = cache, by_flow = FALSE)
    out$exports[is.na(out$exports) & out$year %in% all$year[all$flow == "X"]] <- 0
    out$imports[is.na(out$imports) & out$year %in% all$year[all$flow == "M"]] <- 0
  }
  out$balance <- out$exports - out$imports
  out <- out[order(out$year, -abs(out$balance)), ]
  rownames(out) <- NULL
  out
}
