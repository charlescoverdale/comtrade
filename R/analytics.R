# Trade indicators. World totals are the sum over the countries that have
# reported, which the UN adds up (aggregateBy in ct_fetch). "World" is only ever
# a partner in Comtrade, never a reporter.

ct_world <- function(commodity, flow, period, cache, what) {
  ct_fetch("C", "A", "HS", NULL, 0L, commodity, flow, period, add_reporters = TRUE, cache = cache, what = what)
}

ct_level <- function(level) {
  if (!length(level) == 1L || !level %in% c(2, 4, 6)) {
    cli::cli_abort("{.arg level} must be 2, 4 or 6.", call = NULL)
  }
  paste0("AG", level)
}

ct_top_n <- function(n) {
  if (!is.numeric(n) || length(n) != 1L || is.na(n) || n < 1) {
    cli::cli_abort("{.arg n} must be a number above zero.", call = NULL)
  }
  n
}

# One year, defaulting to the last one reported.
ct_one_year <- function(year, reporter, cache) {
  if (is.null(year)) year <- ct_latest_year(reporter, "C", cache)
  if (length(year) != 1L) cli::cli_abort("{.arg year} must be one year here.", call = NULL)
  ct_period(year)
}

ct_blank <- function(x) {
  x <- x[0, , drop = FALSE]
  rownames(x) <- NULL
  x
}

#' Trade balance
#'
#' Exports less imports of goods, by partner and year.
#'
#' Exports are valued free on board and imports with insurance and freight, as
#' countries report them, so a balance is a little lower than one on a common
#' basis.
#'
#' For total trade, `exports` or `imports` is missing if the country did not
#' report it. For a product or a single partner it is zero, since the UN keeps no
#' row where there was no trade.
#'
#' @param reporter ISO 3-letter code of the reporting country, such as `"GBR"`.
#' @param partner The country traded with, or several. `"0"` (the default) is the
#'   world, and `"all"` every partner.
#' @param year One year or more. `NULL` (the default) is the last year reported.
#' @param commodity One product code. `"TOTAL"` (the default) is all goods.
#' @param cache If `TRUE` (the default), keep the reply for 24 hours.
#' @return A data frame with columns `partner`, `partner_desc`, `year`, `exports`,
#'   `imports` and `balance`, in US dollars.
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
  if (length(commodity) != 1L || grepl("^AG|^ALL", toupper(commodity))) {
    cli::cli_abort("{.arg commodity} must be one product code here.")
  }
  x <- ct_trade(reporter, partner, commodity, c("X", "M"), year, cache = cache)
  out <- unique(x[c("partner", "partner_desc", "year")])
  value <- function(flow) {
    f <- x[x$flow == flow, ]
    f$trade_value_usd[match(paste(out$partner, out$year), paste(f$partner, f$year))]
  }
  out$exports <- value("X")
  out$imports <- value("M")
  known <- !(out$partner == 0L & toupper(commodity) == "TOTAL")
  out$exports[known & is.na(out$exports)] <- 0
  out$imports[known & is.na(out$imports)] <- 0
  out$balance <- out$exports - out$imports
  out <- out[order(out$year, -abs(out$balance)), ]
  rownames(out) <- NULL
  out
}

#' Largest traded products
#'
#' A country's exports or imports by product, largest first, with the share of
#' its total trade.
#'
#' @inheritParams ct_balance
#' @param flow `"X"` (exports, the default) or `"M"` (imports).
#' @param year One year. `NULL` (the default) is the last year reported.
#' @param n Number of products to return.
#' @param level Digits of the Harmonised System: `2` (the default, 97 chapters),
#'   `4` or `6`. Without a key, level 6 takes about 15 requests.
#' @return A data frame with columns `commodity_code`, `commodity_desc`, `value`
#'   (US dollars), `share_pct` (percent of all the country's exports or imports)
#'   and `rank`. Chapter 99 is trade the country did not assign to a product.
#' @export
#' @examples
#' \donttest{
#' op <- options(comtrade.cache_dir = tempdir())
#' try({
#'   # Australia's five largest exports
#'   ct_top_products("AUS", year = 2023, n = 5)
#' })
#' options(op)
#' }
ct_top_products <- function(reporter, flow = "X", year = NULL, n = 20L,
                            level = 2L, cache = TRUE) {
  n <- ct_top_n(n)
  x <- ct_products(reporter, flow, year, level, cache)
  out <- data.frame(commodity_code = x$code, commodity_desc = x$desc, value = x$value,
                    share_pct = round(100 * x$share, 2), rank = seq_len(nrow(x)))
  utils::head(out, n)
}

ct_products <- function(reporter, flow, year, level, cache) {
  code <- ct_country(reporter, "reporter", many = FALSE)
  flow <- ct_flow(flow, one = TRUE)
  level <- ct_level(level)
  period <- ct_one_year(year, code, cache)
  code <- ct_country(reporter, "reporter", ct_years(period))
  x <- ct_fetch("C", "A", "HS", code, 0L, c(level, "TOTAL"), flow, period, cache = cache,
                what = paste("products traded by", ct_list(code)))
  if (is.null(x)) x <- ct_no_rows()
  ct_warn_missing(code, x$reporter, period)
  ct_shares(x[x$code != "TOTAL", ], sum(x$value[x$code == "TOTAL"]))
}

ct_shares <- function(x, total) {
  if (total <= 0) total <- sum(x$value)
  x$share <- x$value / total
  x <- x[order(-x$value, x$code), ]
  rownames(x) <- NULL
  x
}

#' Largest trading partners
#'
#' A country's exports or imports by partner, largest first, with the share of
#' its total trade.
#'
#' Some trade has no partner named: `Areas, nes` ("not elsewhere specified"),
#' `Bunkers`, `Free Zones` and `Special Categories`. It can be large. It was 17%
#' of Australia's exports in 2023, when Australia did not say where some of its
#' gas went.
#'
#' @inheritParams ct_top_products
#' @param n Number of partners to return.
#' @return A data frame with columns `partner` (UN code), `partner_desc`, `value`
#'   (US dollars), `share_pct` and `rank`.
#' @export
#' @examples
#' \donttest{
#' op <- options(comtrade.cache_dir = tempdir())
#' try({
#'   # Where the UK's exports go
#'   ct_top_partners("GBR", year = 2023, n = 10)
#' })
#' options(op)
#' }
ct_top_partners <- function(reporter, flow = "X", year = NULL, n = 20L,
                            cache = TRUE) {
  n <- ct_top_n(n)
  x <- ct_partners(reporter, flow, year, cache)
  out <- data.frame(partner = x$partner, partner_desc = x$partner_desc, value = x$value,
                    share_pct = round(100 * x$share, 2), rank = seq_len(nrow(x)))
  utils::head(out, n)
}

ct_partners <- function(reporter, flow, year, cache) {
  code <- ct_country(reporter, "reporter", many = FALSE)
  flow <- ct_flow(flow, one = TRUE)
  period <- ct_one_year(year, code, cache)
  code <- ct_country(reporter, "reporter", ct_years(period))
  x <- ct_fetch("C", "A", "HS", code, NULL, "TOTAL", flow, period, cache = cache,
                what = paste("partners of", ct_list(code)))
  if (is.null(x)) x <- ct_no_rows()
  ct_warn_missing(code, x$reporter, period)
  ct_shares(x[x$partner != 0L, ], sum(x$value[x$partner == 0L]))
}

#' Revealed comparative advantage
#'
#' The Balassa index: a product's share of a country's exports, divided by its
#' share of world exports. Above 1, the country exports relatively more of the
#' product than the world does.
#'
#' World exports are the sum over the countries that have reported for the year,
#' so figures for a recent year change as more report. The UN takes about half a
#' minute to add them up.
#'
#' @inheritParams ct_top_products
#' @return A data frame with a row for each product and columns
#'   `commodity_code`, `commodity_desc`, `reporter_value` and `world_value` (US
#'   dollars), `reporter_share` and `world_share` (from 0 to 1), `rca` and
#'   `has_advantage`, highest index first.
#' @references Balassa, B. (1965). Trade liberalisation and "revealed"
#'   comparative advantage. *The Manchester School*, 33(2), 99-123.
#'   \doi{10.1111/j.1467-9957.1965.tb00050.x}
#' @export
#' @examples
#' \donttest{
#' op <- options(comtrade.cache_dir = tempdir())
#' try({
#'   rca <- ct_rca("AUS", year = 2023)
#'   head(rca[rca$has_advantage, ])
#' })
#' options(op)
#' }
ct_rca <- function(reporter, year = NULL, level = 2L, cache = TRUE) {
  code <- ct_country(reporter, "reporter", many = FALSE)
  commodity <- c(ct_level(level), "TOTAL")
  period <- ct_one_year(year, code, cache)
  own <- ct_products(reporter, "X", as.integer(period), level, cache)
  world <- if (nrow(own)) ct_world(commodity, "X", period, cache, "world exports")
  if (is.null(world)) world <- ct_no_rows()
  total <- sum(world$value[world$code == "TOTAL"])
  world <- world[world$code != "TOTAL", ]

  i <- match(world$code, own$code)
  value <- ifelse(is.na(i), 0, own$value[i])
  share <- ifelse(is.na(i), 0, own$share[i])
  world_share <- world$value / total
  out <- data.frame(
    commodity_code = world$code, commodity_desc = world$desc, reporter_value = value,
    world_value = world$value, reporter_share = share, world_share = world_share,
    rca = round(ifelse(world_share > 0, share / world_share, NA_real_), 4)
  )
  out$has_advantage <- out$rca > 1
  out <- out[order(-out$rca, out$commodity_code), ]
  rownames(out) <- NULL
  out
}

#' Trade concentration
#'
#' The Herfindahl-Hirschman index of a country's exports or imports, by partner
#' or by product: the sum of the squared percentage shares. It runs from near 0
#' (spread evenly over many) to 10,000 (all with one).
#'
#' `concentration` uses the cut-offs of 1,500 and 2,500 from the 2010 US merger
#' guidelines. They were made for markets, so take them as a rough guide.
#'
#' Trade with no partner or product named counts as if it were one more partner
#' or product, which can raise the index. `unspecified_pct` says how much there
#' is.
#'
#' @inheritParams ct_top_products
#' @param year One year or more. `NULL` (the default) is the last year reported.
#' @param by `"partner"` (the default) or `"product"`.
#' @param level Digits of the Harmonised System for `by = "product"`: `2`, `4` or
#'   `6`. An index is higher with fewer digits, so compare like with like.
#' @return A data frame with a row for each year and columns `year`, `hhi`,
#'   `concentration` (`"low"`, `"moderate"` or `"high"`), `n_items`, `top_item`,
#'   `top_share_pct` and `unspecified_pct`.
#' @export
#' @examples
#' \donttest{
#' op <- options(comtrade.cache_dir = tempdir())
#' try({
#'   ct_hhi("AUS", year = 2023)
#' })
#' options(op)
#' }
ct_hhi <- function(reporter, flow = "X", year = NULL, by = c("partner", "product"),
                   level = 2L, cache = TRUE) {
  by <- match.arg(by)
  code <- ct_country(reporter, "reporter", many = FALSE)
  if (is.null(year)) year <- ct_latest_year(code, "C", cache)
  out <- lapply(as.integer(ct_period(year)), function(y) {
    x <- if (by == "partner") ct_partners(reporter, flow, y, cache) else ct_products(reporter, flow, y, level, cache)
    if (nrow(x) == 0L) return(NULL)
    share <- x$value / sum(x$value)
    hhi <- round(1e4 * sum(share^2))
    unnamed <- if (by == "partner") {
      x$partner %in% c(899L, 837L, 838L, 839L) | (grepl(", nes$", x$partner_desc) & x$partner != 490L)
    } else {
      grepl("^99(99)*$", x$code)
    }
    data.frame(
      year = y, hhi = hhi,
      concentration = if (hhi < 1500) "low" else if (hhi < 2500) "moderate" else "high",
      n_items = nrow(x), top_item = if (by == "partner") x$partner_desc[1L] else x$desc[1L],
      top_share_pct = round(100 * share[1L], 2), unspecified_pct = round(100 * sum(share[unnamed]), 2)
    )
  })
  out <- do.call(rbind, out)
  if (is.null(out)) {
    out <- data.frame(year = integer(), hhi = numeric(), concentration = character(), n_items = integer(),
                      top_item = character(), top_share_pct = numeric(), unspecified_pct = numeric())
  }
  out
}

#' Growth in trade
#'
#' The value of a country's trade by year, with growth. Values are in current US
#' dollars, so growth includes changes in prices and exchange rates.
#'
#' @inheritParams ct_balance
#' @param partner The country traded with. `"0"` (the default) is the world.
#' @param flow `"X"` (exports, the default) or `"M"` (imports).
#' @param years Two years or more. `NULL` (the default) is the last five years
#'   reported.
#' @return A data frame with a row for each year reported and columns `year`,
#'   `value` (US dollars), `growth_yoy` (percent change on the year before,
#'   missing if that year is), `growth_cumulative` (percent change since the first
#'   year) and `index_100` (first year = 100).
#' @export
#' @examples
#' \donttest{
#' op <- options(comtrade.cache_dir = tempdir())
#' try({
#'   ct_growth("GBR", years = 2019:2023)
#' })
#' options(op)
#' }
ct_growth <- function(reporter, partner = "0", commodity = "TOTAL",
                      flow = "X", years = NULL, cache = TRUE) {
  code <- ct_country(reporter, "reporter", many = FALSE)
  to <- ct_country(partner, "partner", many = FALSE)
  flow <- ct_flow(flow, one = TRUE)
  if (length(commodity) != 1L || grepl("^AG|^ALL", toupper(commodity))) {
    cli::cli_abort("{.arg commodity} must be one product code here.")
  }
  if (is.null(years)) years <- ct_latest_year(code, "C", cache) - 4:0
  years <- as.integer(ct_period(years, arg = "years"))
  if (length(years) < 2L) cli::cli_abort("{.arg years} must have at least two years.")

  x <- ct_trade(reporter, partner, commodity, flow, year = years, cache = cache)
  value <- as.vector(tapply(x$trade_value_usd, factor(x$year, years), sum))
  gone <- years[is.na(value)]
  if (length(gone) && nrow(x)) cli::cli_warn("No trade was reported for {gone}.")
  ok <- !is.na(value)
  out <- data.frame(year = years[ok], value = value[ok])
  before <- value[match(out$year - 1L, years)]
  out$growth_yoy <- round(100 * (out$value / before - 1), 2)
  out$growth_cumulative <- round(100 * (out$value / out$value[1L] - 1), 2)
  out$index_100 <- round(100 * out$value / out$value[1L], 2)
  if (nrow(out)) out else ct_blank(out)
}

#' Share of world trade
#'
#' A country's share of world exports or imports of a product.
#'
#' The world is the sum over the countries that have reported for the year, so
#' shares for a recent year fall as more report.
#'
#' @inheritParams ct_top_products
#' @param commodity Product codes, one or more. `"TOTAL"` (the default) is all
#'   goods.
#' @return A data frame with columns `commodity_code`, `reporter_value` and
#'   `world_value` (US dollars), `share_pct` and `commodity_desc`, highest share
#'   first.
#' @export
#' @examples
#' \donttest{
#' op <- options(comtrade.cache_dir = tempdir())
#' try({
#'   # Australia's share of world iron ore exports
#'   ct_share("AUS", commodity = "2601", year = 2023)
#' })
#' options(op)
#' }
ct_share <- function(reporter, commodity = "TOTAL", flow = "X",
                     year = NULL, cache = TRUE) {
  code <- ct_country(reporter, "reporter", many = FALSE)
  commodity <- ct_commodity(commodity)
  flow <- ct_flow(flow, one = TRUE)
  period <- ct_one_year(year, code, cache)
  own <- ct_trade(reporter, "0", commodity, flow, as.integer(period), cache = cache)
  world <- if (nrow(own)) ct_world(commodity, flow, period, cache, "world trade")
  if (is.null(world)) world <- ct_no_rows()
  i <- match(own$commodity_code, world$code)
  out <- data.frame(commodity_code = own$commodity_code, reporter_value = own$trade_value_usd,
                    world_value = world$value[i],
                    share_pct = round(100 * own$trade_value_usd / world$value[i], 4),
                    commodity_desc = own$commodity_desc)
  out <- out[order(-out$share_pct), ]
  rownames(out) <- NULL
  out
}

#' Compare countries' trade
#'
#' Exports, imports and the balance of several countries, and for a product their
#' revealed comparative advantage (see [ct_rca()]).
#'
#' @inheritParams ct_balance
#' @param reporters Two countries or more, as ISO 3-letter codes.
#' @param year One year. `NULL` (the default) is the last year they have all
#'   reported.
#' @return A data frame with a row for each country and columns `reporter` (as you
#'   gave it), `reporter_desc`, `exports`, `imports` and `balance` (US dollars),
#'   and `rca`, which is 1 for total trade. Figures a country did not report are
#'   missing.
#' @export
#' @examples
#' \donttest{
#' op <- options(comtrade.cache_dir = tempdir())
#' try({
#'   # Trade in vehicles
#'   ct_compare(c("GBR", "DEU", "FRA"), commodity = "87", year = 2023)
#' })
#' options(op)
#' }
ct_compare <- function(reporters, commodity = "TOTAL", year = NULL,
                       cache = TRUE) {
  if (length(reporters) < 2L) {
    cli::cli_abort("{.arg reporters} must have at least two countries.")
  }
  codes <- ct_country(reporters, "reporters")
  if (is.null(codes)) cli::cli_abort("Name the countries in {.arg reporters}.")
  commodity <- ct_commodity(commodity)
  if (length(commodity) != 1L || grepl("^AG|^ALL", commodity)) {
    cli::cli_abort("{.arg commodity} must be one product code here.")
  }
  period <- ct_one_year(year, codes, cache)
  year <- ct_years(period)
  x <- ct_trade(reporters, "0", unique(c(commodity, "TOTAL")), c("X", "M"), year, cache = cache)
  world <- if (commodity != "TOTAL") ct_world(c(commodity, "TOTAL"), "X", period, cache, "world exports")
  world_share <- if (!is.null(world)) world$value[world$code == commodity] / world$value[world$code == "TOTAL"]

  out <- lapply(reporters, function(r) {
    mine <- x[x$reporter %in% ct_country(r, "reporters", year), ]
    pick <- function(flow, what) {
      v <- mine$trade_value_usd[mine$flow == flow & mine$commodity_code == what]
      # No row for a product means no trade, if the country reported at all
      if (length(v)) sum(v) else if (what != "TOTAL" && !is.na(pick(flow, "TOTAL"))) 0 else NA_real_
    }
    exports <- pick("X", commodity)
    imports <- pick("M", commodity)
    rca <- if (commodity == "TOTAL") 1 else exports / pick("X", "TOTAL") / world_share
    data.frame(reporter = r, reporter_desc = ct_name(ct_country(r, "reporters", year))[1L],
               exports = exports, imports = imports, balance = exports - imports,
               rca = if (length(rca) && !is.na(exports)) round(rca, 4) else NA_real_)
  })
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  out
}
