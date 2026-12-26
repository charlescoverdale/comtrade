# How the package talks to the UN's Comtrade service.
#
# Without a key the service sends at most 500 rows for one period, and says
# nothing when it leaves rows out. With a key the limits are 100,000 rows and 12
# periods. ct_fetch() keeps every request under the limit, and splits a reply
# that comes back full.

ct_base_url <- function() "https://comtradeapi.un.org"

ct_get_key <- function() {
  key <- getOption("comtrade.key", default = Sys.getenv("COMTRADE_API_KEY", ""))
  if (is.null(key) || !nzchar(key)) NULL else key
}

ct_limits <- function(keyed = !is.null(ct_get_key())) {
  if (keyed) list(rows = 100000L, periods = 12L) else list(rows = 500L, periods = 1L)
}

# Send one request and return the parsed reply.
#
# httr2 sets no time limit. The service can take a minute to add up world totals
# before it sends anything, so a request is given up only after two minutes of
# silence. The option comtrade.timeout sets a hard limit in seconds.
ct_request <- function(path, params = list(), what = "this request", keyed = FALSE) {
  req <- httr2::request(paste0(ct_base_url(), "/", path))
  req <- httr2::req_user_agent(req, "comtrade R package (https://github.com/charlescoverdale/comtrade)")
  req <- httr2::req_url_query(req, !!!params, .multi = "comma")
  if (keyed) req <- httr2::req_headers_redacted(req, `Ocp-Apim-Subscription-Key` = ct_get_key())
  req <- httr2::req_options(req, connecttimeout = 20L, low_speed_limit = 1L, low_speed_time = 120L)
  timeout <- getOption("comtrade.timeout")
  if (!is.null(timeout)) {
    if (!is.numeric(timeout) || length(timeout) != 1L || is.na(timeout) || timeout <= 0) {
      cli::cli_abort("Option {.code comtrade.timeout} must be a single positive number of seconds.")
    }
    req <- httr2::req_timeout(req, timeout)
  }
  # Without a key, more than one request in about three seconds is refused
  req <- if (keyed) {
    httr2::req_throttle(req, capacity = 5, fill_time_s = 5, realm = "comtrade-key")
  } else {
    httr2::req_throttle(req, capacity = 1, fill_time_s = 3, realm = "comtrade")
  }
  req <- httr2::req_retry(
    req, max_tries = 5L, max_seconds = 120,
    # httr2 sleeps for as long as the server asks, whatever `max_seconds` says.
    # A long wait is reported, for the user to decide.
    is_transient = function(resp) {
      wait <- httr2::resp_retry_after(resp)
      httr2::resp_status(resp) %in% c(429L, 500L, 502L, 503L, 504L) && (is.na(wait) || wait <= 20)
    }
  )
  req <- httr2::req_error(req, is_error = function(resp) FALSE)

  resp <- tryCatch(httr2::req_perform(req), error = function(e) {
    reason <- conditionMessage(if (is.null(e$parent)) e else e$parent)
    cli::cli_abort(c(
      "Could not reach the UN Comtrade service.",
      i = "It may be busy, or your connection may be down.",
      x = "{reason}"
    ), class = "comtrade_offline_error", call = NULL)
  })

  status <- httr2::resp_status(resp)
  text <- if (httr2::resp_has_body(resp)) httr2::resp_body_string(resp, "UTF-8") else ""
  body <- tryCatch(jsonlite::fromJSON(text), error = function(e) NULL)
  if (status >= 400L) ct_refused(status, body, what)
  if (!is.list(body)) {
    cli::cli_abort(c(
      "The UN's reply to the request for {what} was not data.",
      i = "This usually passes. Try again shortly."
    ), class = "comtrade_http_error", call = NULL)
  }
  if (is.character(body$error) && length(body$error) == 1L && nzchar(body$error)) {
    ct_refused(status, body, what)
  }
  body
}

# Pass on the UN's own explanation.
ct_refused <- function(status, body, what) {
  said <- unlist(c(body[["message"]], body[["error"]], if (is.list(body$details)) body$details$errorMessage))
  said <- unique(said[nzchar(said)])
  hint <- if (any(grepl("quota", said, ignore.case = TRUE))) {
    "Everyone without a key shares limits by address. A free key from {.url https://comtradedeveloper.un.org/} raises them: see {.fn ct_set_key}."
  } else if (status == 401L) {
    "Check the key you gave {.fn ct_set_key} or put in {.envvar COMTRADE_API_KEY}."
  } else if (status == 429L) {
    "Wait a moment and try again."
  } else if (status >= 500L) {
    "The service is having trouble. Try again later."
  }
  bullets <- c("The UN refused the request for {what} (HTTP {status}).",
               if (length(said)) c(x = "{paste(said, collapse = ' ')}"), if (!is.null(hint)) c(i = hint))
  cli::cli_abort(bullets, class = "comtrade_http_error", call = NULL)
}

# --- Fetching rows ------------------------------------------------------------

# Rows from the final database. `reporter` or `partner` NULL means all of them,
# and `add_reporters = TRUE` has the UN add all reporters up. `commodity` is codes
# or one of the UN's shorthands for all codes with so many digits (AG2, AG4, AG6).
ct_fetch <- function(type, frequency, classification, reporter, partner, commodity, flow, period,
                     add_reporters = FALSE, cache = TRUE, what = "this request") {
  name <- ct_cache_name("data", list(type, frequency, classification, reporter, partner,
                                     commodity, flow, period, add_reporters))
  if (cache && !is.null(hit <- ct_cache_read(name))) return(hit)

  keyed <- !is.null(ct_get_key())
  if (!keyed) {
    cli::cli_inform(c(
      i = "Using UN Comtrade without a key. Each request is limited to 500 rows, so large ones are split and slower.",
      i = "Get a free key at {.url https://comtradedeveloper.un.org/} and pass it to {.fn ct_set_key}."
    ), .frequency = "once", .frequency_id = "comtrade_no_key")
  }
  limits <- ct_limits(keyed)
  q <- list(type = type, frequency = frequency, classification = classification, reporter = reporter,
            partner = partner, commodity = commodity, flow = flow, period = period,
            add_reporters = add_reporters)
  plan <- ct_plan(q, limits)
  rows <- NULL
  if (length(plan) > 3L * ceiling(length(period) / limits$periods) && !add_reporters) {
    # That assumed the worst. The UN will say how many rows there really are.
    rows <- vapply(ct_parts(period, limits$periods), function(p) {
      ct_count_rows(utils::modifyList(q, list(period = p)), keyed, what)
    }, numeric(1))
    plan <- ct_plan(q, limits, rows)
  }
  most <- getOption("comtrade.max_requests", if (keyed) 200L else 40L)
  if (length(plan) > most) {
    cli::cli_abort(c(
      "This needs about {length(plan)} requests{if (!keyed) ' without a key'}.",
      i = if (keyed) "Ask for fewer products, countries or years." else
        "Ask for less, or get a free key at {.url https://comtradedeveloper.un.org/} and pass it to {.fn ct_set_key}.",
      i = "To go ahead anyway, set {.code options(comtrade.max_requests = {length(plan)})}."
    ), call = NULL)
  }
  out <- do.call(rbind, lapply(plan, ct_fetch_part, limits = limits, keyed = keyed, what = what))
  if (!is.null(rows) && !identical(as.numeric(NROW(out)), sum(rows))) {
    cli::cli_warn("The UN says there are {sum(rows)} rows for {what}, but sent {NROW(out)}.", call = NULL)
  }
  if (!any(commodity %in% c("TOTAL", "ALL"))) out <- out[out$code != "TOTAL", ]
  if (cache && NROW(out)) ct_cache_write(name, out)  # an empty reply may be filled tomorrow
  out
}

ct_parts <- function(x, size) unname(split(x, ceiling(seq_along(x) / size)))

# The query as it goes to the UN
ct_query <- function(q) {
  x <- list(
    reporterCode = q$reporter, partnerCode = q$partner, cmdCode = q$commodity, flowCode = q$flow,
    period = q$period, includeDesc = "TRUE",
    aggregateBy = if (q$add_reporters) "reporterCode",
    # Totals over transport, customs procedure and second partner, never the parts
    partner2Code = 0L, customsCode = "C00", motCode = 0L
  )
  x[!vapply(x, is.null, logical(1))]
}

ct_path <- function(q, keyed) {
  paste(if (keyed) "data/v1/get" else "public/v1/preview", q$type, q$frequency, q$classification, sep = "/")
}

ct_count_rows <- function(q, keyed, what) {
  n <- ct_request(ct_path(q, keyed), c(ct_query(q), countOnly = "TRUE"), what, keyed)$count
  if (is.numeric(n) && length(n) == 1L) n else NA_real_
}

# Cut a query into requests that should stay under the row limit. `rows` is the
# number of rows for each block of periods, if it is known.
ct_plan <- function(q, limits, rows = NULL) {
  # The most rows one product can have. There are about 200 reporters and 260 partners.
  each <- length(q$flow) *
    (if (q$add_reporters) 1 else if (is.null(q$reporter)) 200 else length(q$reporter)) *
    (if (is.null(q$partner)) 260 else length(q$partner))
  codes <- ct_expand(q$commodity, q$classification)
  blocks <- ct_parts(q$period, limits$periods)
  if (anyNA(rows)) rows <- NULL
  out <- lapply(seq_along(blocks), function(i) {
    if (!is.null(rows) && rows[i] == 0) return(NULL)
    room <- if (is.null(rows)) {
      (limits$rows - 1) %/% (each * length(blocks[[i]]))
    } else if (rows[i] < limits$rows) {
      Inf
    } else {
      # Some products have many more rows than others, so aim for two thirds full
      ceiling(length(codes) / ceiling(rows[i] / (limits$rows * 2 / 3)))
    }
    # Adding up the world takes the UN a while: too many products and it gives up
    if (q$add_reporters) room <- min(room, if (max(nchar(codes)) <= 2L) 50 else 300)
    lots <- if (length(codes) <= room) list(q$commodity) else ct_parts(codes, max(1, min(room, 450)))
    lapply(lots, function(lot) utils::modifyList(q, list(period = blocks[[i]], commodity = lot)))
  })
  unlist(out, recursive = FALSE)
}

ct_fetch_part <- function(q, limits, keyed, what) {
  body <- ct_request(ct_path(q, keyed), ct_query(q), what, keyed)
  rows <- body$data
  if (!is.data.frame(rows) || nrow(rows) == 0L) return(NULL)
  if (nrow(rows) < limits$rows) return(ct_rows(rows))

  # The reply is full, so some rows are missing. Ask again in halves. The UN leaves
  # the EU and ASEAN out of a request for every country, so do the same.
  groups <- c(97L, 975L)
  for (dim in c("period", "commodity", "flow", "reporter", "partner")) {
    x <- q[[dim]]
    if (dim == "commodity") x <- ct_expand(x, q$classification)
    if (dim == "reporter" && is.null(x) && !q$add_reporters) x <- setdiff(countries$code[countries$reporter], groups)
    if (dim == "partner" && is.null(x)) x <- setdiff(countries$code, groups)
    if (length(x) > 1L) {
      half <- seq_along(x) <= length(x) %/% 2L
      one <- two <- q
      one[[dim]] <- x[half]
      two[[dim]] <- x[!half]
      return(rbind(ct_fetch_part(one, limits, keyed, what), ct_fetch_part(two, limits, keyed, what)))
    }
  }
  cli::cli_abort(c(
    "The UN cut its reply to the request for {what} at {limits$rows} rows.",
    i = "Name the countries or products you want, or use a key: see {.fn ct_set_key}."
  ), class = "comtrade_http_error", call = NULL)
}

# The columns the package uses. The UN writes 0 for a weight or quantity that was
# not reported.
ct_rows <- function(x) {
  get <- function(name, type) {
    v <- x[[name]]
    if (is.null(v)) v <- rep(NA, nrow(x))
    as.vector(v, type)
  }
  value <- get("primaryValue", "numeric")
  missing0 <- function(v) ifelse(!is.na(v) & v == 0 & !is.na(value) & value != 0, NA_real_, v)
  text <- function(name) trimws(get(name, "character"))
  unit <- text("qtyUnitAbbr")
  unit[tolower(unit) %in% c("n/a", "")] <- NA
  data.frame(
    reporter = get("reporterCode", "integer"), reporter_desc = text("reporterDesc"),
    partner = get("partnerCode", "integer"), partner_desc = text("partnerDesc"),
    flow = text("flowCode"), flow_desc = text("flowDesc"),
    code = text("cmdCode"), desc = text("cmdDesc"),
    year = get("refYear", "integer"), period = text("period"),
    value = value, weight = missing0(get("netWgt", "numeric")),
    quantity = ifelse(is.na(unit), NA_real_, missing0(get("qty", "numeric"))), unit = unit,
    reporter_iso = text("reporterISO"), partner_iso = text("partnerISO"),
    classification = text("classificationCode")
  )
}

# --- Cache --------------------------------------------------------------------

ct_cache_dir <- function() {
  getOption("comtrade.cache_dir", default = tools::R_user_dir("comtrade", "cache"))
}

# The name says what is inside, and the hash tells two requests apart.
ct_cache_name <- function(kind, about) {
  about <- paste(vapply(about, function(x) paste(x, collapse = ","), character(1)), collapse = "|")
  paste0("comtrade-", kind, "-", cli::hash_md5(enc2utf8(about)), ".rds")
}

ct_cache_read <- function(name, max_age = 86400) {
  path <- file.path(ct_cache_dir(), name)
  age <- as.numeric(difftime(Sys.time(), file.mtime(path), units = "secs"))
  if (is.na(age) || age > max_age) return(NULL)
  tryCatch(readRDS(path), error = function(e) NULL)
}

# Written beside the file and moved into place, so a stop part way leaves no
# broken file behind.
ct_cache_write <- function(name, data) {
  dir <- ct_cache_dir()
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  part <- tempfile("part-", dir)
  tryCatch({
    saveRDS(data, part)
    file.rename(part, file.path(dir, name))
  }, error = function(e) unlink(part), warning = function(w) unlink(part))
  invisible(NULL)
}
