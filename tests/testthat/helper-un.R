# A stand-in for the UN service: it answers from a small made-up database with
# the real service's rules. Without a key it sends at most 500 rows for one
# period and does not say when it has left rows out.

un_db <- local({
  set.seed(1)
  codes <- hs$code[nchar(hs$code) == 4L][1:700]
  d <- expand.grid(reporterCode = c(36L, 156L, 251L, 826L, 842L), partnerCode = c(4L, 8L, 12L, 156L, 276L, 899L),
                   flowCode = c("X", "M"), cmdCode = codes[seq(1, 700, 7)], period = c("2020", "2021", "2023"),
                   stringsAsFactors = FALSE)
  d$primaryValue <- round(exp(rnorm(nrow(d), 10, 2)))
  roll <- function(d, by) {
    a <- stats::aggregate(primaryValue ~ ., d[c(setdiff(by, "primaryValue"), "primaryValue")], sum)
    a[names(un_cols)]
  }
  un_cols <- stats::setNames(names(d), names(d))
  chapter <- d
  chapter$cmdCode <- substr(d$cmdCode, 1, 2)
  total <- d
  total$cmdCode <- "TOTAL"
  d <- rbind(d, roll(chapter, names(d)), roll(total, names(d)))
  world <- d
  world$partnerCode <- 0L
  rbind(d, roll(world, names(d)))
})

un_reply <- function(rows) {
  if (nrow(rows)) {
    rows$reporterDesc <- ifelse(rows$reporterCode < 0, "ALL", ct_name(rows$reporterCode))
    rows$reporterISO <- countries$iso3[match(rows$reporterCode, countries$code)]
    rows$partnerDesc <- ct_name(rows$partnerCode)
    rows$partnerISO <- countries$iso3[match(rows$partnerCode, countries$code)]
    rows$flowDesc <- c(X = "Export", M = "Import")[rows$flowCode]
    rows$cmdDesc <- paste("Product", rows$cmdCode)
    rows$refYear <- as.integer(substr(rows$period, 1, 4))
    rows$netWgt <- 0
    rows$qty <- 0
    rows$qtyUnitAbbr <- "N/A"
    rows$classificationCode <- "H6"
  }
  jsonlite::toJSON(list(count = nrow(rows), data = rows, error = ""), auto_unbox = TRUE, na = "null", digits = NA)
}

json <- function(text, status = 200L, headers = list()) {
  httr2::response(status, headers = c(list(`Content-Type` = "application/json"), headers), body = charToRaw(enc2utf8(text)))
}

# Serve un_db until the calling test ends. Returns what was asked for.
fake_un <- function(db = un_db, limit = 500L, miscount = 0L, env = parent.frame()) {
  seen <- new.env()
  seen$query <- list()
  seen$path <- character()
  old <- options(comtrade.cache_dir = tempfile("ct_"), comtrade.key = NULL, rlib_message_verbosity = "quiet")
  key <- Sys.getenv("COMTRADE_API_KEY", NA)
  Sys.unsetenv("COMTRADE_API_KEY")
  do.call(on.exit, list(bquote({
    options(.(old))
    if (!is.na(.(key))) Sys.setenv(COMTRADE_API_KEY = .(key))
  }), add = TRUE), envir = env)
  httr2::local_mocked_responses(function(req) {
    url <- httr2::url_parse(req$url)
    q <- lapply(url$query, function(x) strsplit(x, ",", fixed = TRUE)[[1L]])
    seen$query <- c(seen$query, list(q))
    seen$path <- c(seen$path, url$path)
    if (grepl("getDA", url$path)) {
      have <- unique(db$period[db$reporterCode %in% q$reporterCode])
      return(json(jsonlite::toJSON(list(data = data.frame(period = as.integer(have), classificationCode = rep("H6", length(have)))),
                                   auto_unbox = TRUE)))
    }
    if (grepl("preview", url$path) && length(q$period) > 1L) {
      return(json('{"error":"Maximum number of periods for preview is 1","details":null}', 400L))
    }
    keep <- function(col, want) if (is.null(want)) TRUE else db[[col]] %in% want
    ag <- grepl("^AG", q$cmdCode)
    cmd <- (if (any(ag)) nchar(db$cmdCode) %in% as.integer(substr(q$cmdCode[ag], 3, 3)) else FALSE) |
      db$cmdCode %in% q$cmdCode
    rows <- db[keep("reporterCode", q$reporterCode) & keep("partnerCode", q$partnerCode) &
                 keep("flowCode", q$flowCode) & keep("period", q$period) & cmd, ]
    if (identical(q$aggregateBy, "reporterCode") && nrow(rows)) {
      rows <- stats::aggregate(primaryValue ~ partnerCode + flowCode + cmdCode + period, rows, sum)
      rows$reporterCode <- -2L
    }
    if (identical(q$countOnly, "TRUE")) return(json(sprintf('{"count":%d,"data":{}}', nrow(rows) + miscount)))
    json(un_reply(utils::head(rows[sample(nrow(rows)), ], limit)))
  }, env = env)
  seen
}

# What the database holds, worked out directly.
truth <- function(reporter, partner, code, flow, year) {
  sum(un_db$primaryValue[un_db$reporterCode %in% reporter & un_db$partnerCode %in% partner &
                           un_db$cmdCode %in% code & un_db$flowCode %in% flow & un_db$period %in% year])
}
