# Country codes, product codes and the other arguments. The lists of countries and
# products are the UN's own, and come with the package (data-raw/reference.R).

#' Countries and areas
#'
#' The UN's codes for the countries and areas that report their trade.
#'
#' The functions in this package take ISO 3-letter codes, and look up the UN's number
#' for the year you ask for. That number is not always the ISO one: it is 842 for the
#' United States, 251 for France, 699 for India, 757 for Switzerland and 579 for Norway.
#' A country that split or merged has a number for each period. South Africa has none
#' before 2000, when the UN has the Southern African Customs Union, 711.
#'
#' The code `EUR` is the European Union as one reporter. It counts trade with the rest of
#' the world only, not trade between members.
#'
#' @return A data frame with columns `code` (the UN's number), `iso3`, `name`,
#'   `is_group` (`TRUE` for a group of countries), and `from` and `to`, the first and last
#'   years of a code that covers only some years.
#' @export
#' @examples
#' head(ct_reporters())
#'
#' # Germany before and after 1990
#' subset(ct_reporters(), iso3 == "DEU")
ct_reporters <- function() {
  out <- countries[countries$reporter, c("code", "iso3", "name", "is_group", "from", "to")]
  rownames(out) <- NULL
  out
}

#' Search product codes
#'
#' Look for products in the UN's lists, which come with the package.
#'
#' @param query A word or phrase to find in the descriptions, or the first digits of a
#'   code. `NULL` (the default) returns the whole list.
#' @param level Digits of the code: `2`, `4` or `6` for the Harmonised System, `1` to `5`
#'   for SITC and `1` to `3` for BEC. `NULL` (the default) returns all of them.
#' @param classification `"HS"` (Harmonised System) or `"SITC"` (Standard International
#'   Trade Classification), each with all its editions together, or `"BEC"` (Broad
#'   Economic Categories, Revision 4).
#' @return A data frame with columns `code`, `description`, `level` (digits in the code)
#'   and `parent` (the code one level up). It has no rows if nothing matches.
#' @export
#' @examples
#' ct_commodities("petroleum", level = 4)
#'
#' # Everything under chapter 26, ores
#' ct_commodities("26", level = 4)
ct_commodities <- function(query = NULL, level = NULL, classification = "HS") {
  type <- if (is.character(classification) && length(classification) == 1L) toupper(classification) else ""
  tbl <- switch(type, HS = hs, SITC = sitc, BEC = bec, NULL)
  if (is.null(tbl)) {
    cli::cli_abort("{.arg classification} must be {.val HS}, {.val SITC} or {.val BEC}.")
  }
  # Leave out the total, and the SITC codes with an X for what was not specified
  tbl <- tbl[!grepl("X$|^TOTAL$", tbl$code), ]
  tbl$level <- nchar(tbl$code)
  if (is.null(tbl$parent)) tbl$parent <- ifelse(tbl$level > 1L, substr(tbl$code, 1L, tbl$level - 1L), NA)
  tbl <- tbl[c("code", "description", "level", "parent")]
  if (!is.null(level)) {
    if (!is.numeric(level) || !length(level) || !all(level %in% tbl$level)) {
      cli::cli_abort("{.arg level} must be one of {.val {sort(unique(tbl$level))}} for {type}.")
    }
    tbl <- tbl[tbl$level %in% level, ]
  }
  if (!is.null(query)) {
    if (!(is.character(query) || is.numeric(query)) || length(query) != 1L || is.na(query) || !nzchar(trimws(query))) {
      cli::cli_abort("{.arg query} must be one word, phrase or code.")
    }
    query <- trimws(as.character(query))
    tbl <- tbl[startsWith(tbl$code, toupper(query)) |
                 grepl(tolower(query), tolower(tbl$description), fixed = TRUE), ]
  }
  rownames(tbl) <- NULL
  tbl
}

# --- Countries ----------------------------------------------------------------

# The UN's numbers for countries given as ISO codes, numbers, "world" or "all". NULL
# means all. A country that split or merged gets the numbers that cover `years`.
ct_country <- function(x, arg, years = NULL, many = TRUE) {
  if (missing(x) || !(is.character(x) || is.numeric(x)) || !length(x) || anyNA(x)) {
    cli::cli_abort("{.arg {arg}} must be a country code, such as {.val GBR}.", call = NULL)
  }
  x <- toupper(trimws(if (is.numeric(x)) format(x, scientific = FALSE, trim = TRUE) else x))
  if (!many && (length(x) > 1L || x == "ALL")) {
    cli::cli_abort("{.arg {arg}} must be one country here.", call = NULL)
  }
  if (any(x == "ALL")) return(NULL)
  codes <- unique(unlist(lapply(x, ct_one_country, arg, years)))
  if (arg == "reporter" && any(codes == 0L)) {
    cli::cli_abort(c("The world does not report trade: only countries do.",
                     i = "Use {.code reporter = \"all\"} for every country."), call = NULL)
  }
  codes
}

ct_one_country <- function(x, arg, years) {
  if (x %in% c("WORLD", "W00", "WLD", "0")) return(0L)
  if (x == "TWN") {
    cli::cli_inform(c(i = "The UN has Taiwan's trade under {.val Other Asia, nes} (code 490)."),
                    .frequency = "once", .frequency_id = "comtrade_taiwan")
    return(490L)
  }
  # ISO numbers of countries where the UN has its own
  iso <- c(`840` = "USA", `250` = "FRA", `356` = "IND", `756` = "CHE", `578` = "NOR")
  if (x %in% names(iso)) x <- iso[[x]]
  if (grepl("^[0-9]+$", x)) {
    hit <- countries[countries$code == as.numeric(x), ]
  } else {
    # The UN gives some leftovers the ISO code of a country, such as Monaco's for
    # "Europe EU, nes". Do not pass one off as the other.
    hit <- countries[countries$iso3 == x & !(grepl(", nes$", countries$name) & countries$code != 490L), ]
    if (any(hit$reporter)) hit <- hit[hit$reporter, ]
  }
  if (nrow(hit) == 0L) {
    near <- if (nchar(x) > 3L) countries[grepl(x, toupper(countries$name), fixed = TRUE) & countries$reporter, ]
    cli::cli_abort(c(
      "{.arg {arg}}: {.val {x}} is not a country code that the UN uses.",
      i = if (NROW(near)) "Did you mean {.val {utils::head(near$iso3, 4)}}?",
      i = "Use ISO 3-letter codes, such as {.val GBR}. {.fn ct_reporters} lists them."
    ), call = NULL)
  }
  if (nrow(hit) > 1L) {
    if (is.null(years)) years <- ct_this_year()
    fits <- (is.na(hit$from) | hit$from <= max(years)) & (is.na(hit$to) | hit$to >= min(years))
    if (any(fits)) hit <- hit[fits, ]
  }
  hit$code
}

ct_name <- function(code) {
  name <- countries$name[match(code, countries$code)]
  ifelse(is.na(name), as.character(code), name)
}

# "France, Germany and 3 others"
ct_list <- function(names) {
  n <- length(names)
  if (n > 3L) names <- c(names[1:2], paste(n - 2L, "others"))
  if (n > 1L) paste(paste(names[-length(names)], collapse = ", "), "and", names[length(names)]) else names
}

# --- Products -----------------------------------------------------------------

ct_classification <- function(x) {
  x <- if (is.character(x) && length(x) == 1L && !is.na(x)) toupper(x) else ""
  if (grepl("^H[0-9]$", x)) {
    cli::cli_abort(c("The UN no longer gives single editions of the Harmonised System, such as {.val {x}}.",
                     i = "{.code classification = \"HS\"} is each country's data in the edition it used."), call = NULL)
  }
  x <- switch(x, SITC = "SS", BEC = "B4", x)
  if (!x %in% c("HS", "SS", paste0("S", 1:4), "B4", "B5")) {
    cli::cli_abort(c("{.arg classification} must be {.val HS}, {.val SITC} or {.val BEC}.",
                     i = "It can also be a revision: {.val {c(paste0('S', 1:4), 'B4', 'B5')}}."), call = NULL)
  }
  x
}

# The UN's list of products, or NULL for BEC Revision 5, which is not in the package
ct_product_list <- function(classification) {
  switch(substr(classification, 1L, 1L), H = hs$code, S = sitc$code, if (classification != "B5") bec$code)
}

ct_commodity <- function(x, classification = "HS", one = FALSE) {
  if (!is.character(x) || !length(x) || anyNA(x)) {
    cli::cli_abort(c("{.arg commodity} must be text, such as {.val 2709} in quotes.",
                     i = "As a number, a code such as 0101 loses its first zero."), call = NULL)
  }
  x <- unique(toupper(trimws(unlist(strsplit(x, ",", fixed = TRUE)))))
  levels <- switch(substr(classification, 1L, 1L), H = c(2, 4, 6), S = 1:5, 1:3)
  short <- x %in% paste0("AG", levels)
  if (one && (length(x) != 1L || any(short))) {
    cli::cli_abort("{.arg commodity} must be one product code here.", call = NULL)
  }
  list <- ct_product_list(classification)
  bad <- x[!short & x != "TOTAL" & !(if (is.null(list)) grepl("^[0-9]{1,6}$", x) else x %in% list)]
  if (!length(x) || length(bad)) {
    cli::cli_abort(c("{.arg commodity}: {.val {bad}} {?is/are} not in the UN's list of products.",
                     i = "Use a code, {.val TOTAL}, or {.val {paste0('AG', levels)}} for every code with so many digits.",
                     i = "{.fn ct_commodities} searches the codes."), call = NULL)
  }
  x
}

# "AG4" as "01??" to "99??", which the UN understands and which can be split. SITC
# starts with one digit. The few categories of BEC stay as they are.
ct_wildcards <- function(x, classification) {
  short <- grepl("^AG[1-6]$", x)
  if (!any(short) || startsWith(classification, "B")) return(x)
  start <- if (classification == "HS") sprintf("%02d", 1:99) else as.character(0:9)
  digits <- as.integer(substr(x[short], 3L, 3L))
  # A code that is asked for by itself as well must not come twice
  c(x[!short & !nchar(x) %in% digits | x == "TOTAL"],
    unlist(lapply(digits, function(n) paste0(start, strrep("?", n - nchar(start[1L]))))))
}

# How many codes in the UN's list each of `x` stands for
ct_codes_in_list <- function(x, classification) {
  codes <- ct_product_list(classification)
  vapply(x, function(p) {
    if (grepl("^AG", p)) return(as.numeric(max(sum(nchar(codes) == as.integer(substr(p, 3L, 3L))), 30)))
    if (!grepl("?", p, fixed = TRUE)) return(1)
    as.numeric(sum(nchar(codes) == nchar(p) & startsWith(codes, sub("[?].*", "", p))))
  }, 0, USE.NAMES = FALSE)
}

# --- Other arguments ----------------------------------------------------------

ct_flag <- function(x, arg) {
  if (!is.logical(x) || length(x) != 1L || is.na(x)) {
    cli::cli_abort("{.arg {arg}} must be {.val {TRUE}} or {.val {FALSE}}.", call = NULL)
  }
}

ct_flow <- function(flow, one = FALSE) {
  valid <- c("X", "M", "RX", "RM", "DX", "FM", "MIP", "MOP", "XIP", "XOP")
  flow <- if (is.character(flow)) unique(toupper(flow))
  if (!length(flow) || !all(flow %in% valid)) {
    cli::cli_abort("{.arg flow} must be {.val X} (exports), {.val M} (imports), {.val RX} (re-exports) or {.val RM} (re-imports).",
                   call = NULL)
  }
  if (one && length(flow) > 1L) cli::cli_abort("{.arg flow} must be one flow here, such as {.val X}.", call = NULL)
  flow
}

ct_frequency <- function(x) {
  x <- if (is.character(x) && length(x) == 1L) toupper(x) else ""
  if (!x %in% c("A", "M")) {
    cli::cli_abort("{.arg frequency} must be {.val A} (annual) or {.val M} (monthly).", call = NULL)
  }
  x
}

ct_level <- function(level) {
  if (!is.numeric(level) || length(level) != 1L || !level %in% c(2, 4, 6)) {
    cli::cli_abort("{.arg level} must be 2, 4 or 6.", call = NULL)
  }
  paste0("AG", level)
}

ct_this_year <- function() as.integer(format(Sys.Date(), "%Y"))

# Whole years, or for monthly data also months such as 202301. Returns the UN's periods.
ct_period <- function(year, frequency = "A", one = FALSE) {
  this <- ct_this_year()
  y <- if (is.numeric(year)) year else suppressWarnings(as.numeric(as.character(year)))
  ok <- length(y) > 0L && all(is.finite(y)) && all(y == round(y))
  month <- ok & y > 9999
  yr <- ifelse(month, y %/% 100, y)
  ok <- ok && all(yr >= 1962 & yr <= this) && all(!month | (y %% 100 >= 1 & y %% 100 <= 12))
  if (!ok || (any(month) && frequency != "M")) {
    cli::cli_abort(c("{.arg year} must be a year from 1962 to {this}.",
                     i = "With {.code frequency = \"M\"} it can also be a month, such as {.val {202301}}."), call = NULL)
  }
  y <- sort(unique(y))
  if (one && length(y) > 1L) cli::cli_abort("{.arg year} must be one year here.", call = NULL)
  if (frequency == "M") {
    y <- unique(unlist(lapply(y, function(v) if (v > 9999) v else v * 100 + 1:12)))
    past <- y <= as.integer(format(Sys.Date(), "%Y%m"))
    if (!any(past)) cli::cli_abort("{.arg year} must not be in the future.", call = NULL)
    y <- y[past]
  }
  as.character(as.integer(y))
}

ct_years <- function(period) unique(as.integer(substr(period, 1L, 4L)))

# The last year that all these countries have reported. The UN publishes a year's trade
# over the months that follow, so last year is often missing.
ct_latest_year <- function(reporter, cache) {
  codes <- ct_country(reporter, "reporter")
  if (is.null(codes)) cli::cli_abort("{.arg year} is needed when {.arg reporter} is {.val all}.", call = NULL)
  years <- vapply(codes, function(code) {
    what <- paste("the years reported by", ct_name(code))
    x <- ct_cached("years", code, cache, what, function() {
      body <- ct_request("public/v1/getDA/C/A/HS", list(reporterCode = code), what)
      d <- body$data
      if (!identical(d, list()) && (!is.data.frame(d) || is.null(d$period))) {
        cli::cli_abort(c("The UN's reply to the request for {what} was not data.", i = "Try again later."),
                       class = c("comtrade_http_error", "comtrade_unavailable"), call = NULL)
      }
      data.frame(year = if (is.data.frame(d)) as.integer(d$period) else integer())
    })
    if (nrow(x) == 0L) {
      cli::cli_abort(c("The UN has no annual data for {ct_name(code)} since 1988.",
                       i = "For earlier years, use {.fn ct_trade} with {.code classification = \"SITC\"}."), call = NULL)
    }
    max(x$year)
  }, 0L)
  year <- min(years)
  cli::cli_inform("The last year reported is {year}.")
  year
}
