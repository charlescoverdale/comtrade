# Country and product codes. The tables are the UN's own (data-raw/reference.R).

# The UN codes for countries given as ISO codes, UN codes, "world" or "all". NULL
# means all. A country that split or merged has one code for each period, and gets
# those that cover `years`.
ct_country <- function(x, arg, years = NULL, many = TRUE) {
  if (is.null(x) || length(x) == 0L || anyNA(x) || !(is.character(x) || is.numeric(x))) {
    cli::cli_abort("{.arg {arg}} must be a country code such as {.val GBR}.", call = NULL)
  }
  if (!many && length(x) > 1L) {
    cli::cli_abort("{.arg {arg}} must be one country here, not {length(x)}.", call = NULL)
  }
  x <- toupper(trimws(if (is.numeric(x)) format(x, scientific = FALSE, trim = TRUE) else x))
  if (any(x == "ALL")) {
    if (!many) cli::cli_abort("{.arg {arg}} must be one country here.", call = NULL)
    return(NULL)
  }
  codes <- lapply(x, function(one) {
    if (one %in% c("WORLD", "W00", "WLD", "0")) return(0L)
    if (one == "TWN") {
      cli::cli_inform(c(i = "The UN reports Taiwan's trade under {.val Other Asia, nes} (code 490)."),
                      .frequency = "once", .frequency_id = "comtrade_taiwan")
      return(490L)
    }
    if (grepl("^[0-9]+$", one)) {
      hit <- countries[countries$code == as.integer(one), ]
      # ISO numbers for countries where the UN has its own
      iso <- c(`840` = 842L, `250` = 251L, `356` = 699L, `756` = 757L, `578` = 579L)
      if (one %in% names(iso) && !(one == "356" && !is.null(years) && min(years) < 1975L)) {
        return(ct_codes_in(countries[countries$iso3 == hit$iso3, ], years))
      }
    } else {
      hit <- ct_codes_in(countries[countries$iso3 == one, ], years)
      if (length(hit)) return(hit)
      hit <- countries[0, ]
    }
    if (nrow(hit) == 0L) {
      near <- countries[grepl(one, toupper(countries$name), fixed = TRUE) & !is.na(countries$iso3), ]
      cli::cli_abort(c(
        "{.val {one}} is not a country code the UN uses.",
        i = if (nrow(near)) "Did you mean {.val {utils::head(near$iso3, 4)}}?",
        i = "{.fn ct_reporters} lists them."
      ), call = NULL)
    }
    hit$code
  })
  codes <- unique(unlist(codes))
  if (arg == "reporter" && any(codes == 0L)) {
    cli::cli_abort(c("The world is not a reporter in UN Comtrade.",
                     i = "Use {.code reporter = \"all\"} for every country, or {.fn ct_share} for a share of the world."),
                   call = NULL)
  }
  codes
}

# Several codes can share an ISO code. Prefer those that report, in the years asked for.
ct_codes_in <- function(hit, years) {
  if (any(hit$reporter)) hit <- hit[hit$reporter, ]
  if (nrow(hit) > 1L) {
    now <- if (is.null(years)) as.integer(format(Sys.Date(), "%Y")) else years
    fits <- (is.na(hit$from) | hit$from <= max(now)) & (is.na(hit$to) | hit$to >= min(now))
    if (any(fits)) hit <- hit[fits, ]
  }
  hit$code
}

ct_name <- function(code) {
  name <- countries$name[match(code, countries$code)]
  ifelse(is.na(name), as.character(code), name)
}

# --- Products -----------------------------------------------------------------

ct_classification <- function(x) {
  ok <- c("HS", paste0("H", 0:6), "SS", paste0("S", 1:4), "B4", "B5")
  x <- if (is.character(x) && length(x) == 1L) toupper(x) else NA
  x <- switch(x, SITC = "SS", BEC = "B4", x)
  if (is.na(x) || !x %in% ok) {
    cli::cli_abort(c("{.arg classification} must be one of {.val {ok}}.",
                     i = "{.val HS} and {.val SS} (SITC) take each country's data in the edition it used."), call = NULL)
  }
  x
}

ct_commodity <- function(x, classification = "HS") {
  if (!is.character(x) || length(x) == 0L || anyNA(x)) {
    cli::cli_abort(c("{.arg commodity} must be text, such as {.val 2709} in quotes.",
                     i = "As a number, a code such as 0101 loses its first zero."), call = NULL)
  }
  x <- unique(toupper(trimws(unlist(strsplit(x, ",", fixed = TRUE)))))
  hs <- grepl("^H", classification)
  digits <- if (hs) "^([0-9]{2}|[0-9]{4}|[0-9]{6})$" else "^[0-9A-Z.]{1,8}$"
  bad <- x[!grepl(digits, x) & !x %in% c("TOTAL", "ALL", paste0("AG", 1:6))]
  if (length(bad)) {
    cli::cli_abort(c("{.val {bad}} {?is/are} not {if (hs) 'an HS code' else 'a product code'}.",
                     i = if (hs) "HS codes have 2, 4 or 6 digits. {.fn ct_commodities} searches them."), call = NULL)
  }
  x
}

# The codes behind a shorthand such as AG4, for HS and SITC.
ct_expand <- function(x, classification) {
  short <- grepl("^AG[1-6]$", x)
  if (!any(short)) return(x)
  tbl <- if (grepl("^H", classification)) hs$code else if (grepl("^S", classification)) sitc$code else return(x)
  # The UN counts characters, so AG5 includes the row for TOTAL. ct_fetch() drops it.
  unique(c(x[!short], tbl[nchar(tbl) %in% as.integer(substr(x[short], 3, 3))]))
}

# --- Other arguments ------------------------------------------------------------

ct_flow <- function(flow, one = FALSE) {
  valid <- c("X", "M", "RX", "RM", "DX", "FM", "MIP", "MOP", "XIP", "XOP")
  flow <- if (is.character(flow)) unique(toupper(flow)) else NA
  if (length(flow) == 0L || !all(flow %in% valid)) {
    cli::cli_abort("{.arg flow} must be {.val X} (exports), {.val M} (imports), {.val RX} (re-exports) or {.val RM} (re-imports).",
                   call = NULL)
  }
  if (one && length(flow) > 1L) cli::cli_abort("{.arg flow} must be one flow here, such as {.val X}.", call = NULL)
  flow
}

# Whole years, or for monthly data also months as YYYYMM. Returns the UN's periods.
ct_period <- function(year, frequency = "A", arg = "year") {
  this <- as.integer(format(Sys.Date(), "%Y"))
  y <- if (is.numeric(year)) year else suppressWarnings(as.numeric(as.character(year)))
  whole <- length(y) > 0L && !anyNA(y) && all(y == round(y))
  is_month <- whole & y > 9999
  yr <- ifelse(is_month, y %/% 100, y)
  ok <- whole && all(yr >= 1962 & yr <= this) && all(!is_month | (y %% 100 >= 1 & y %% 100 <= 12))
  if (!ok || (any(is_month) && frequency != "M")) {
    cli::cli_abort(c("{.arg {arg}} must be a year from 1962 to {this}.",
                     i = "With {.code frequency = \"M\"} it can also be months, such as {.val {202301}}."), call = NULL)
  }
  if (frequency == "A") return(as.character(sort(unique(as.integer(yr)))))
  now <- as.integer(format(Sys.Date(), "%Y%m"))
  months <- unlist(lapply(y, function(v) if (v > 9999) v else v * 100 + 1:12))
  as.character(as.integer(sort(unique(months[months <= now]))))
}

ct_years <- function(period) as.integer(substr(period, 1L, 4L))

# The last year a country has reported. The UN publishes a year's trade over the
# following months, so the last calendar year is often missing.
ct_latest_year <- function(reporter, type = "C", cache = TRUE) {
  last <- as.integer(format(Sys.Date(), "%Y")) - 1L
  if (length(reporter) == 0L) return(last - 1L)
  years <- vapply(reporter, function(r) {
    a <- ct_availability(r, type, "A", if (type == "C") "HS" else "EB", cache)
    a <- a$year[a$year <= last]
    if (length(a)) max(a) else NA_integer_
  }, integer(1))
  if (all(is.na(years))) last else min(years, na.rm = TRUE)
}

ct_warn_missing <- function(codes, got, period) {
  gone <- setdiff(codes, got)
  if (length(gone)) {
    when <- if (length(period) > 1L) paste(range(period), collapse = " to ") else period
    cli::cli_warn("The UN has no data here for {.val {ct_name(gone)}} ({when}).", call = NULL)
  }
}
