# A stand-in for the UN's service, so that no test needs the internet. It has the real
# service's rules: without a key, at most `limit` rows for one period, and no word about
# rows it left out. files/un.csv holds figures that the UN sent on 29 December 2026:
# - Australia's exports in 2023 by chapter, by partner, and by heading in chapters 26 and 27
# - world exports in 2023 by chapter, which have the reporter code -2
# - a few trades of the United States, Bermuda (which reported only imports) and Australia

un_db <- utils::read.csv(testthat::test_path("files", "un.csv"), colClasses = c(cmdCode = "character", period = "character"),
                         na.strings = "", encoding = "UTF-8")

json <- function(text, status = 200L, headers = list()) {
  httr2::response(status, headers = headers, body = charToRaw(enc2utf8(text)))
}

quiet <- function(x) suppressMessages(x)

# Serve `db` until the calling test ends. Returns an environment with what was asked for.
fake_un <- function(db = un_db, limit = 500, miscount = 0, key = NULL, env = parent.frame()) {
  seen <- new.env()
  seen$query <- list()
  seen$path <- character()
  withr::local_options(comtrade.cache_dir = withr::local_tempdir(.local_envir = env), comtrade.key = key, .local_envir = env)
  withr::local_envvar(COMTRADE_API_KEY = NA, .local_envir = env)
  testthat::local_mocked_bindings(ct_limits = function(keyed) list(rows = if (keyed) 1e5 else limit, periods = if (keyed) 12 else 1),
                                  .package = "comtrade", .env = env)
  httr2::local_mocked_responses(function(req) {
    url <- httr2::url_parse(req$url)
    q <- lapply(url$query, function(x) strsplit(x, ",", fixed = TRUE)[[1L]])
    seen$query <- c(seen$query, list(q))
    seen$path <- c(seen$path, url$path)
    if (grepl("getDA", url$path)) {
      have <- unique(db$period[db$reporterCode %in% q$reporterCode])
      return(json(sprintf('{"count":%d,"data":[%s],"error":""}', length(have), paste0('{"period":', have, "}", collapse = ","))))
    }
    if (grepl("preview", url$path) && length(q$period) > 1L) {
      return(json('{"error":"Maximum number of periods for preview is 1","details":null}', 400L))
    }
    keep <- function(col, want) if (is.null(want)) TRUE else db[[col]] %in% want
    pattern <- paste0("^(", paste(gsub("?", ".", q$cmdCode, fixed = TRUE), collapse = "|"), ")$")
    rows <- db[(if (is.null(q$aggregateBy)) db$reporterCode != -2 else db$reporterCode == -2) &
                 keep("reporterCode", q$reporterCode) & keep("partnerCode", q$partnerCode) &
                 keep("flowCode", q$flowCode) & keep("period", q$period) & grepl(pattern, db$cmdCode), ]
    if (identical(q$countOnly, "TRUE")) return(json(sprintf('{"count":%d,"data":{}}', nrow(rows) + miscount)))
    if (grepl("preview", url$path)) rows <- utils::head(rows, limit)
    json(jsonlite::toJSON(list(count = nrow(rows), data = rows, error = ""), auto_unbox = TRUE, na = "null", digits = NA))
  }, env = env)
  seen
}

# The rows of the UN's figures for one question, looked up directly
truth <- function(reporter, partner, code, flow = "X", year = 2023) {
  un_db$primaryValue[un_db$reporterCode == reporter & un_db$partnerCode %in% partner & un_db$cmdCode %in% code &
                       un_db$flowCode == flow & un_db$period == year]
}
