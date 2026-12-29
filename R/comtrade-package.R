#' International trade data from UN Comtrade
#'
#' Downloads the trade in goods that countries report to the United Nations, and works
#' out the usual measures from it:
#'
#' - [ct_trade()]: exports and imports by country, partner, product and year or month
#' - [ct_balance()]: exports less imports
#' - [ct_top_products()] and [ct_top_partners()]: what a country trades, and with whom
#' - [ct_rca()]: what it exports more of than the rest of the world
#' - [ct_hhi()]: how much it depends on a few partners or products
#' - [ct_commodities()] and [ct_reporters()]: the codes for products and countries
#'
#' No account is needed. A free key makes large requests faster: see [ct_set_key()].
#' Replies are saved for a day, and [ct_cache_clear()] deletes them. If the UN cannot be
#' reached, an older saved copy is used, with a warning that gives its date.
#'
#' The data are the UN's copyright. Its
#' [terms](https://uncomtrade.org/docs/policy-on-comtrade-data-use/) limit passing them
#' on. This package is not made or endorsed by the United Nations.
#'
#' @keywords internal
"_PACKAGE"

# cli's cli_abort(), cli_warn() and cli_inform() call rlang, which cli only suggests
#' @importFrom rlang abort cnd_signal
NULL
