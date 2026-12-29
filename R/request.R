# How the package talks to the UN. ct_request() is the only way out, and
# ct_download() is the only way to get trade figures.
#
# Without a key the UN sends at most 500 rows for one year, and does not say when
# it has left rows out. So ct_download() asks first how many rows there are, splits
# the request, and checks that every row has come.

ct_limits <- function(keyed) {
  if (keyed) list(rows = 100000, periods = 12) else list(rows = 500, periods = 1)
}

# Send one request and return the parsed reply. An error of class
# `comtrade_unavailable` means that trying again later may help.
ct_request <- function(path, params, what, keyed = FALSE) {
  req <- httr2::request(paste0("https://comtradeapi.un.org/", path))
  req <- httr2::req_user_agent(req, "comtrade R package (https://github.com/charlescoverdale/comtrade)")
  req <- httr2::req_url_query(req, !!!params, .multi = "comma")
  if (keyed) req <- httr2::req_headers_redacted(req, `Ocp-Apim-Subscription-Key` = ct_get_key())
  # The UN can take a minute to add up the world before it sends anything, so give
  # up only after two minutes of silence. httr2 has no limit of its own.
  req <- httr2::req_options(req, connecttimeout = 20L, low_speed_limit = 1L, low_speed_time = 120L)
  timeout <- getOption("comtrade.timeout")
  if (!is.null(timeout)) {
    if (!is.numeric(timeout) || length(timeout) != 1L || is.na(timeout) || timeout <= 0) {
      cli::cli_abort("The option {.code comtrade.timeout} must be a number of seconds.", call = NULL)
    }
    req <- httr2::req_timeout(req, timeout)
  }
  # Without a key, more than one request in about three seconds is refused
  req <- if (keyed) {
    httr2::req_throttle(req, capacity = 5, fill_time_s = 5, realm = "comtrade-key")
  } else {
    httr2::req_throttle(req, capacity = 1, fill_time_s = 4, realm = "comtrade")
  }
  req <- httr2::req_retry(
    req, max_tries = 5L, retry_on_failure = TRUE, backoff = function(i) 2 * i,
    # httr2 waits as long as the server asks, which can be an hour. Report a long wait.
    is_transient = function(resp) {
      wait <- httr2::resp_retry_after(resp)
      httr2::resp_status(resp) %in% c(429L, 500L, 502L, 503L, 504L) && (is.na(wait) || wait <= 20)
    }
  )
  req <- httr2::req_error(req, is_error = function(resp) FALSE)

  resp <- tryCatch(httr2::req_perform(req), error = function(e) {
    reason <- conditionMessage(if (inherits(e$parent, "error")) e$parent else e)
    cli::cli_abort(c(
      "Could not reach UN Comtrade for {what}.",
      x = "{reason}",
      i = "Check your connection to {.url https://comtradeapi.un.org} and try again later."
    ), class = c("comtrade_offline_error", "comtrade_unavailable"), call = NULL)
  })

  status <- httr2::resp_status(resp)
  text <- if (httr2::resp_has_body(resp)) httr2::resp_body_string(resp, "UTF-8") else ""
  body <- tryCatch(jsonlite::fromJSON(text), error = function(e) NULL)
  said <- if (is.list(body)) unlist(c(body$message, body$error, if (is.list(body$details)) body$details$errorMessage))
  said <- unique(said[nzchar(said)])
  if (status >= 400L || length(said)) ct_refused(status, said, what)
  if (!is.list(body)) {
    cli::cli_abort(c(
      "The UN's reply to the request for {what} was not data.",
      i = "This usually passes. Try again later."
    ), class = c("comtrade_http_error", "comtrade_unavailable"), call = NULL)
  }
  body
}

# Pass on the UN's own explanation.
ct_refused <- function(status, said, what) {
  quota <- any(grepl("quota", said, ignore.case = TRUE))
  hint <- if (quota) {
    "A free key from {.url https://comtradedeveloper.un.org} raises the limits: see {.fn ct_set_key}."
  } else if (status == 401L) {
    "Check the key you gave {.fn ct_set_key} or put in {.envvar COMTRADE_API_KEY}."
  } else if (status == 429L || status >= 500L) {
    "Try again later."
  }
  later <- quota || status == 429L || status >= 500L
  cli::cli_abort(
    c("The UN refused the request for {what} (HTTP {status}).",
      if (length(said)) c(x = "{paste(said, collapse = ' ')}"), if (!is.null(hint)) c(i = hint)),
    class = c("comtrade_http_error", if (later) "comtrade_unavailable"), call = NULL
  )
}

# --- Fetching rows ------------------------------------------------------------

# Trade figures, from the saved copy if there is a fresh one. `reporter` or `partner`
# NULL means all of them. `add_reporters = TRUE` has the UN add all reporters up.
ct_fetch <- function(frequency, classification, reporter, partner, commodity, flow, period,
                     add_reporters = FALSE, cache = TRUE, what = "this trade") {
  q <- list(frequency = frequency, classification = classification, reporter = reporter, partner = partner,
            commodity = commodity, flow = flow, period = period, add_reporters = add_reporters)
  # `layout` goes up when the columns change, so that older saved copies are not used
  ct_cached("data", c(q, layout = 2), cache, what, function() ct_download(q, what))
}

ct_download <- function(q, what) {
  keyed <- !is.null(ct_get_key())
  if (!keyed) {
    cli::cli_inform(c(
      i = "Using UN Comtrade without a key. Large requests are split, which is slower.",
      i = "A free key from {.url https://comtradedeveloper.un.org} helps: see {.fn ct_set_key}."
    ), .frequency = "once", .frequency_id = "comtrade_no_key")
  }
  limits <- ct_limits(keyed)
  # Adding up the world is slow, and with too many products the UN gives up
  if (q$add_reporters) limits$rows <- min(limits$rows, 500)
  q$commodity <- ct_wildcards(q$commodity, q$classification)

  # One block for each period or, with a key, for each 12
  blocks <- lapply(ct_parts(q$period, limits$periods), function(p) replace(q, "period", list(p)))
  ct_check_size(length(blocks), keyed)
  # The most rows a block can have: about 200 countries report trade with 260 partners
  worst <- sum(ct_codes_in_list(q$commodity, q$classification)) * length(q$flow) * length(blocks[[1L]]$period) *
    (if (q$add_reporters) 1 else if (is.null(q$reporter)) 200 else length(q$reporter)) *
    (if (is.null(q$partner)) 260 else length(q$partner))
  rows <- rep(NA_real_, length(blocks))
  if (worst >= limits$rows) {
    rows <- vapply(blocks, ct_count_rows, 0, keyed, what)
    ct_check_size(sum(ceiling(rows / ct_target(limits$rows))), keyed)
  }
  lots <- Map(ct_lots, blocks, rows, limits$rows)
  n <- sum(lengths(lots))
  if (n > 5L) cli::cli_inform("Fetching {what} in {n} parts.")

  out <- Map(function(block, count, lots) {
    x <- do.call(rbind, c(list(ct_rows(NULL)), lapply(lots, ct_fetch_lot, limits$rows, keyed, what)))
    # A reply below the limit is whole. Anything longer must match the UN's count.
    if (is.na(count) && nrow(x) >= limits$rows) count <- ct_count_rows(block, keyed, what)
    if (!is.na(count) && nrow(x) != count) {
      cli::cli_abort(c(
        "The UN counts {count} rows for {what}, but sent {nrow(x)}.",
        i = "Try again later, or ask for fewer countries, products or years at a time.",
        i = "If it goes on, please report it at {.url {ct_issues}}."
      ), class = "comtrade_http_error", call = NULL)
    }
    x
  }, blocks, rows, lots)
  out <- do.call(rbind, out)
  if (anyDuplicated(out[c("reporter", "partner", "flow", "code", "period")])) {
    cli::cli_abort(c(
      "The UN sent more than one figure for the same trade, so {what} would be counted twice.",
      i = "Please report it at {.url {ct_issues}}."
    ), class = "comtrade_http_error", call = NULL)
  }
  out
}

ct_issues <- "https://github.com/charlescoverdale/comtrade/issues"

# Some products have many more rows than others, so aim for replies that are 60% full
ct_target <- function(limit) 0.6 * limit

ct_check_size <- function(n, keyed) {
  most <- getOption("comtrade.max_requests", if (keyed) 200 else 40)
  if (n > most) {
    cli::cli_abort(c(
      "This needs about {n} requests{if (!keyed) ' without a key'}.",
      i = "Ask for fewer products, countries or years.",
      i = if (!keyed) "Or get a free key at {.url https://comtradedeveloper.un.org} and pass it to {.fn ct_set_key}.",
      i = "To go ahead anyway, set {.code options(comtrade.max_requests = {n})}."
    ), call = NULL)
  }
}

ct_parts <- function(x, size) unname(split(x, ceiling(seq_along(x) / size)))

# The query as it goes to the UN
ct_query <- function(q) {
  x <- list(
    reporterCode = q$reporter, partnerCode = q$partner, cmdCode = q$commodity, flowCode = q$flow,
    period = q$period, includeDesc = "TRUE", aggregateBy = if (q$add_reporters) "reporterCode",
    # Totals over transport, customs procedure and second partner, never their parts
    partner2Code = 0L, customsCode = "C00", motCode = 0L
  )
  x[!vapply(x, is.null, logical(1))]
}

ct_path <- function(q, keyed) {
  paste(if (keyed) "data/v1/get" else "public/v1/preview", "C", q$frequency, q$classification, sep = "/")
}

ct_count_rows <- function(q, keyed, what) {
  n <- ct_request(ct_path(q, keyed), c(ct_query(q), countOnly = "TRUE"), what, keyed)$count
  if (!is.numeric(n) || length(n) != 1L || is.na(n)) {
    cli::cli_abort(c("The UN did not say how many rows there are for {what}.", i = "Try again later."),
                   class = c("comtrade_http_error", "comtrade_unavailable"), call = NULL)
  }
  as.numeric(n)
}

# Cut a query into lots of products. `rows` is the UN's count of the rows, or NA if
# they must fit in one reply. What is still too large is cut by ct_fetch_lot().
ct_lots <- function(q, rows, limit) {
  if (is.na(rows) || (rows > 0 && rows < limit)) return(list(q))
  if (rows == 0) return(NULL)
  # The UN's list says roughly how the rows are spread over the products
  size <- function(x) pmax(ct_codes_in_list(x, q$classification), 0.1)
  codes <- q$commodity
  most <- ct_target(limit) * sum(size(codes)) / rows
  while (any(big <- size(codes) > most & grepl("?", codes, fixed = TRUE))) {
    codes <- c(codes[!big], ct_one_more_digit(codes[big]))
  }
  codes <- sort(codes)
  lots <- unname(split(codes, ceiling(cumsum(size(codes)) / most)))
  lapply(lots, function(lot) replace(q, "commodity", list(lot)))
}

# "84??" as "840?" to "849?". In SITC the next character can also be an X.
ct_one_more_digit <- function(x) {
  as.vector(vapply(x, function(p) vapply(c(0:9, "X"), function(d) sub("?", d, p, fixed = TRUE), ""), character(11)))
}

# One reply, or several if the UN fills it up, which means that rows are missing.
ct_fetch_lot <- function(q, limit, keyed, what) {
  body <- ct_request(ct_path(q, keyed), ct_query(q), what, keyed)
  if (!is.data.frame(body$data) && !identical(body$data, list())) {
    cli::cli_abort(c("The UN's reply to the request for {what} was not data.", i = "Try again later."),
                   class = c("comtrade_http_error", "comtrade_unavailable"), call = NULL)
  }
  out <- ct_rows(body$data, q)
  if (nrow(out) < limit) return(out)
  # The UN leaves the EU and ASEAN out when it is asked for every country, so do the same
  all <- setdiff(countries$code, c(97L, 975L))
  if (is.null(q$reporter) && !q$add_reporters) q$reporter <- intersect(all, countries$code[countries$reporter])
  if (is.null(q$partner)) q$partner <- all
  if (length(q$commodity) == 1L && grepl("?", q$commodity, fixed = TRUE)) q$commodity <- ct_one_more_digit(q$commodity)
  for (by in c("period", "commodity", "flow", "reporter", "partner")) {
    x <- q[[by]]
    if (length(x) > 1L) {
      half <- seq_along(x) <= length(x) %/% 2L
      return(rbind(ct_fetch_lot(replace(q, by, list(x[half])), limit, keyed, what),
                   ct_fetch_lot(replace(q, by, list(x[!half])), limit, keyed, what)))
    }
  }
  cli::cli_abort(c(
    "The UN cut its reply to the request for {what} at {limit} rows.",
    i = "Ask for less, or use a key: see {.fn ct_set_key}."
  ), class = "comtrade_http_error", call = NULL)
}

# The columns the package uses, by name. Stops if one has gone, or if the UN sent
# something that was not asked for.
ct_rows <- function(x, q = NULL) {
  columns <- c(
    reporter = "reporterCode", reporter_desc = "reporterDesc", partner = "partnerCode", partner_desc = "partnerDesc",
    flow = "flowCode", flow_desc = "flowDesc", code = "cmdCode", desc = "cmdDesc", year = "refYear",
    period = "period", value = "primaryValue", weight = "netWgt", quantity = "qty", unit = "qtyUnitAbbr",
    reporter_iso = "reporterISO", partner_iso = "partnerISO", classification = "classificationCode"
  )
  if (!is.data.frame(x) || nrow(x) == 0L) x <- as.data.frame(matrix(NA, 0, length(columns), dimnames = list(NULL, columns)))
  gone <- setdiff(columns, names(x))
  if (length(gone)) {
    cli::cli_abort(c(
      "UN Comtrade has changed its data: {.field {gone}} {?has/have} gone.",
      i = "Look for a new version of this package, or report it at {.url {ct_issues}}."
    ), class = "comtrade_http_error", call = NULL)
  }
  out <- stats::setNames(x[columns], names(columns))
  whole <- c("reporter", "partner", "year")
  number <- c("value", "weight", "quantity")
  out[whole] <- lapply(out[whole], as.integer)
  out[number] <- lapply(out[number], as.numeric)
  text <- setdiff(names(out), c(whole, number))
  out[text] <- lapply(out[text], function(v) trimws(as.character(v)))
  flag <- function(name) if (is.null(x[[name]])) rep(NA, nrow(x)) else as.logical(x[[name]])
  out$weight_estimated <- flag("isNetWgtEstimated")
  out$quantity_estimated <- flag("isQtyEstimated")
  # The UN writes 0 for a weight or a quantity that was not reported or estimated
  out$unit[tolower(out$unit) %in% c("n/a", "")] <- NA
  out$weight[out$weight == 0 & out$value != 0] <- NA
  out$quantity[(out$quantity == 0 & out$value != 0) | is.na(out$unit)] <- NA
  out$weight_estimated[is.na(out$weight)] <- NA
  out$quantity_estimated[is.na(out$quantity)] <- NA
  rownames(out) <- NULL

  for (k in c("reporter", "partner", "flow", "period")) {
    if (!is.null(q[[k]]) && !all(out[[k]] %in% q[[k]])) {
      cli::cli_abort(c("The UN sent figures for another {k} than the one asked for.",
                       i = "Please report it at {.url {ct_issues}}."),
                     class = "comtrade_http_error", call = NULL)
    }
  }
  if (anyNA(out$value)) {
    cli::cli_abort("The UN sent rows without a value.", class = "comtrade_http_error", call = NULL)
  }
  out
}
