# What a country trades and with whom, largest first within each year. `share` is of the
# total that the country reported.
ct_ranked <- function(reporter, flow, year, by, level, cache) {
  ct_country(reporter, "reporter", many = FALSE)
  flow <- ct_flow(flow, one = TRUE)
  level <- ct_level(level)
  x <- if (by == "partner") {
    ct_trade(reporter, "all", "TOTAL", flow, year, cache = cache)
  } else {
    ct_trade(reporter, "0", c(level, "TOTAL"), flow, year, cache = cache)
  }
  whole <- if (by == "partner") x$partner == 0L else x$commodity_code == "TOTAL"
  x$share <- x$trade_value_usd / x$trade_value_usd[whole][match(x$year, x$year[whole])]
  x <- x[!whole, ]
  if (anyNA(x$share)) {
    cli::cli_abort("The UN sent no total for {.val {reporter}}, so shares cannot be worked out.",
                   class = "comtrade_http_error", call = NULL)
  }
  x <- x[order(x$year, -x$trade_value_usd, x$commodity_code), ]
  rownames(x) <- NULL
  x
}

ct_top_n <- function(n) {
  if (!is.numeric(n) || length(n) != 1L || is.na(n) || n < 1 || n != round(n)) {
    cli::cli_abort("{.arg n} must be a whole number above zero, or {.val {Inf}} for all.", call = NULL)
  }
}

#' Largest traded products
#'
#' A country's exports or imports by product, largest first, with the share of its total.
#'
#' At 4 and 6 digits, the products can add up to less than the total. Countries hold back
#' some detail, for example where it would show what one company sells. Chapter 99 is trade
#' that was not assigned to a product.
#'
#' @inheritParams ct_balance
#' @param flow `"X"` (exports, the default) or `"M"` (imports).
#' @param year One year from 1988. `NULL` (the default) is the last year reported.
#' @param n Number of rows to return. `Inf` returns all of them.
#' @param level Digits of the Harmonised System: `2` (the default, 97 chapters), `4` or `6`.
#'   Without a key, level 4 takes about 5 requests and level 6 about 20, a few seconds
#'   each.
#' @return A data frame with columns `commodity_code`, `commodity_desc`, `value` (US
#'   dollars), `share_pct` (per cent of all the country's exports or imports) and `rank`.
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
  ct_top_n(n)
  if (!is.null(year)) ct_period(year, one = TRUE)
  x <- ct_ranked(reporter, flow, year, "product", level, cache)
  out <- data.frame(commodity_code = x$commodity_code, commodity_desc = x$commodity_desc, value = x$trade_value_usd,
                    share_pct = round(100 * x$share, 2), rank = seq_len(nrow(x)))
  utils::head(out, min(n, nrow(out)))
}

#' Largest trading partners
#'
#' A country's exports or imports by partner, largest first, with the share of its total.
#'
#' Some trade has no country named, because it was not known or not disclosed. It is
#' under `Areas, nes` ("not elsewhere specified"), `Bunkers`, `Free Zones` and `Special
#' Categories`, and it can be large: 18 per cent of Australia's exports in 2023.
#'
#' For imports, the partner is the country where the goods were made. A country can be its
#' own partner, when goods it exported come back.
#'
#' @inheritParams ct_top_products
#' @return A data frame with columns `partner` (the UN's number), `partner_desc`, `value`
#'   (US dollars), `share_pct` (per cent of all the country's exports or imports) and
#'   `rank`.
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
  ct_top_n(n)
  if (!is.null(year)) ct_period(year, one = TRUE)
  x <- ct_ranked(reporter, flow, year, "partner", 2, cache)
  out <- data.frame(partner = x$partner, partner_desc = x$partner_desc, value = x$trade_value_usd,
                    share_pct = round(100 * x$share, 2), rank = seq_len(nrow(x)))
  utils::head(out, min(n, nrow(out)))
}

#' Revealed comparative advantage
#'
#' The Balassa index: a product's share of a country's exports, divided by its share of
#' world exports. Above 1, the country exports more of the product than its size would
#' suggest.
#'
#' Balassa (1965) looked at manufactured goods only. This function takes all goods.
#'
#' World exports are the sum over the countries that have reported for the year. The UN
#' makes no estimate for the others. So for the last two or three years the index changes as more
#' countries report, and a message says so. Some have stopped: in December 2026 the last
#' year from Russia was 2021 and from Bangladesh 2018. Bangladesh sells mostly clothes, so
#' without it the index for clothes is a little too high for every other country.
#'
#' For the European Union (`"EUR"`) the two shares do not match, and a message says so. Its
#' exports leave out trade between members. World exports include it, as they add up the
#' members one by one. Without that trade in the total for 2023, the index of 39 of the 97
#' chapters would move by more than a tenth, and that of meat would go from 0.92 to 1.07.
#' The same holds for ASEAN (`"R4"`), where it matters less: one chapter would move by
#' more than a tenth. Single countries, such as `"DEU"`, do not have this problem.
#'
#' At 4 and 6 digits, take care with codes that have changed. Countries move to a new
#' edition of the Harmonised System in different years. World exports of a code that only
#' one edition has are those of the countries that use that edition, which makes the index
#' too high. Every edition has the same chapters (`level = 2`).
#'
#' The index runs from 0 to far above 1, and 1 is not its middle. Laursen (2015) suggests
#' `(rca - 1) / (rca + 1)`, which runs from -1 to 1, before you average it or use it in a
#' regression.
#'
#' @inheritParams ct_top_products
#' @param level Digits of the Harmonised System: `2` (the default, 97 chapters), `4` or `6`.
#'   Level 6 takes about 25 requests, and some minutes.
#' @return A data frame with a row for each product that any country exports, and columns
#'   `commodity_code`, `commodity_desc`, `reporter_value` and `world_value` (US dollars),
#'   `reporter_share` and `world_share` (from 0 to 1), `rca` and `has_advantage` (`TRUE` if
#'   `rca` is above 1), highest index first.
#' @references Balassa, B. (1965). Trade liberalisation and "revealed" comparative
#'   advantage. *The Manchester School*, 33(2), 99-123.
#'   \doi{10.1111/j.1467-9957.1965.tb00050.x}
#'
#' Laursen, K. (2015). Revealed comparative advantage and the alternatives as measures of
#'   international specialization. *Eurasian Business Review*, 5(1), 99-115.
#'   \doi{10.1007/s40821-015-0017-1}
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
  if (!is.null(year)) ct_period(year, one = TRUE)
  own <- ct_ranked(reporter, "X", year, "product", level, cache)
  if (nrow(own)) {
    year <- own$year[1L]
    if (year >= ct_this_year() - 3L) {
      cli::cli_inform("Not every country has reported for {year} yet. World exports, and so the index, will change.")
    }
    group <- c("97" = "the EU", "975" = "ASEAN")[as.character(own$reporter[1L])]
    if (!is.na(group)) {
      cli::cli_inform("The exports of {group} leave out trade between its members, and world exports include it, so the two shares do not match: see {.help ct_rca}.")
    }
    # The world is only ever a partner in Comtrade, so have the UN add up the reporters
    world <- ct_fetch("A", "HS", NULL, 0L, c(ct_level(level), "TOTAL"), "X", as.character(year),
                      add_reporters = TRUE, cache = cache, what = "world exports")
  } else {
    world <- ct_rows(NULL)
  }
  total <- world$value[world$code == "TOTAL"]
  world <- world[world$code != "TOTAL", ]
  if (nrow(own) && (length(total) != 1L || !all(own$commodity_code %in% world$code))) {
    cli::cli_abort("The UN's world exports for {year} are not complete. Try again later.",
                   class = "comtrade_http_error", call = NULL)
  }

  i <- match(world$code, own$commodity_code)
  share <- ifelse(is.na(i), 0, own$share[i])
  world_share <- as.numeric(world$value / total)
  out <- data.frame(
    commodity_code = world$code, commodity_desc = world$desc,
    reporter_value = as.numeric(ifelse(is.na(i), 0, own$trade_value_usd[i])), world_value = world$value,
    reporter_share = as.numeric(share), world_share = world_share,
    rca = as.numeric(ifelse(world_share > 0, share / world_share, NA))
  )
  # Before rounding, so that an index just above 1 counts
  out$has_advantage <- out$rca > 1
  out$rca <- round(out$rca, 4)
  out <- out[order(-out$rca, out$commodity_code), ]
  rownames(out) <- NULL
  out
}

#' Trade concentration
#'
#' The Herfindahl-Hirschman index of a country's exports or imports, by partner or by
#' product: the sum of the squared percentage shares. It runs from near 0 (spread evenly
#' over many) to 10,000 (all with one).
#'
#' `concentration` uses the cut-offs of the US merger guidelines of 2023: `"moderate"` from
#' 1,000 to 1,800, `"low"` below that and `"high"` above. They were made for companies in a
#' market, so take the label as a rough guide. Version 0.1.2 used the cut-offs of the 2010
#' guidelines, 1,500 and 2,500. The index itself is not affected.
#'
#' Trade with no partner or product named counts as if it were one more partner or
#' product, which can raise the index. `unspecified_pct` says how much there is. It leaves
#' out `Other Asia, nes`, which for most countries is trade with Taiwan.
#'
#' @inheritParams ct_top_products
#' @param year Years from 1988. `NULL` (the default) is the last year reported.
#' @param by `"partner"` (the default) or `"product"`.
#' @param level Digits of the Harmonised System for `by = "product"`: `2` (the default), `4`
#'   or `6`. The index is higher with fewer digits, so compare like with like.
#' @return A data frame with a row for each year and columns `year`, `hhi`, `concentration`
#'   (`"low"`, `"moderate"` or `"high"`), `n_items` (number of partners or products),
#'   `top_item`, `top_share_pct` and `unspecified_pct`.
#' @references
#' US Department of Justice and Federal Trade Commission (2023). *Merger Guidelines*, section
#'   2.1. The cut-offs are on the department's page on the
#'   [Herfindahl-Hirschman index](https://www.justice.gov/atr/herfindahl-hirschman-index).
#' @export
#' @examples
#' \donttest{
#' op <- options(comtrade.cache_dir = tempdir())
#' try({
#'   ct_hhi("AUS", year = 2023)
#' })
#' options(op)
#' }
ct_hhi <- function(reporter, flow = "X", year = NULL, by = "partner",
                   level = 2L, cache = TRUE) {
  if (identical(by, c("partner", "product"))) by <- "partner"
  if (!is.character(by) || length(by) != 1L || !by %in% c("partner", "product")) {
    cli::cli_abort("{.arg by} must be {.val partner} or {.val product}.")
  }
  x <- ct_ranked(reporter, flow, year, by, level, cache)
  x$item <- if (by == "partner") x$partner_desc else x$commodity_desc
  # Other Asia, nes (490) is Taiwan
  x$unnamed <- if (by == "partner") {
    x$partner %in% c(837L, 838L, 839L) | (grepl(", nes$", x$partner_desc) & x$partner != 490L)
  } else {
    grepl("^99(99)*$", x$commodity_code)
  }
  years <- unique(x$year)
  one <- function(f, type) vapply(split(x, factor(x$year, years)), f, type, USE.NAMES = FALSE)
  hhi <- round(one(function(d) 1e4 * sum((d$trade_value_usd / sum(d$trade_value_usd))^2), 0))
  data.frame(
    year = years, hhi = hhi,
    concentration = c("low", "moderate", "high")[1L + (hhi >= 1000) + (hhi > 1800)],
    n_items = one(nrow, 0L), top_item = one(function(d) d$item[1L], ""),
    top_share_pct = one(function(d) round(100 * d$trade_value_usd[1L] / sum(d$trade_value_usd), 2), 0),
    unspecified_pct = one(function(d) round(100 * sum(d$trade_value_usd[d$unnamed]) / sum(d$trade_value_usd), 2), 0)
  )
}
