test_that("a request goes out as the UN expects", {
  seen <- fake_un()
  x <- ct_trade("GBR", partner = c("CHN", "DEU"), commodity = "TOTAL", year = 2023)
  q <- seen$query[[1L]]
  expect_equal(seen$path, "/public/v1/preview/C/A/HS")
  expect_equal(q$reporterCode, "826")
  expect_setequal(q$partnerCode, c("156", "276"))
  expect_setequal(q$flowCode, c("X", "M"))
  # Totals only: never the parts by transport, customs procedure or second partner
  expect_equal(unlist(q[c("partner2Code", "customsCode", "motCode")], use.names = FALSE), c("0", "C00", "0"))
  expect_equal(nrow(x), 4L)
  expect_named(x, c("reporter", "reporter_desc", "partner", "partner_desc", "flow", "flow_desc",
                    "commodity_code", "commodity_desc", "year", "period", "trade_value_usd", "net_weight_kg",
                    "quantity", "quantity_unit", "reporter_iso", "partner_iso"))
  expect_equal(x$trade_value_usd[1L], truth(826, 156, "TOTAL", "X", 2023))
  # The UN writes 0 for a weight that was not reported
  expect_true(all(is.na(x$net_weight_kg)) && all(is.na(x$quantity)) && all(is.na(x$quantity_unit)))
})

test_that("all partners and all reporters leave the code out", {
  seen <- fake_un()
  ct_trade("GBR", partner = "all", year = 2023)
  expect_null(seen$query[[1L]]$partnerCode)
  ct_trade("all", year = 2023)
  expect_null(seen$query[[2L]]$reporterCode)
})

test_that("a large request is split, and nothing is lost", {
  # Until 0.1.2 a full reply was taken for the whole answer.
  seen <- fake_un()
  expect_no_warning(x <- ct_trade("GBR", partner = "all", commodity = "AG4", year = c(2021, 2023)))
  want <- un_db[un_db$reporterCode == 826 & nchar(un_db$cmdCode) == 4 & un_db$period %in% c("2021", "2023"), ]
  expect_gt(nrow(want), 1000L)
  expect_equal(nrow(x), nrow(want))
  expect_equal(sum(x$trade_value_usd), sum(want$primaryValue))
  expect_false(anyDuplicated(x[c("partner", "flow", "commodity_code", "year")]) > 0)
  expect_true(all(lengths(lapply(seen$query, `[[`, "period")) == 1L))
  # The plan comes from the UN's own count of the rows
  counted <- vapply(seen$query, function(q) identical(q$countOnly, "TRUE"), logical(1))
  expect_equal(which(counted), 1:2)
  expect_lte(length(seen$query), 20L)  # the worst case would be 2,532
})

test_that("a reply with fewer rows than the UN counted gives a warning", {
  fake_un(miscount = 1L)
  expect_warning(ct_trade("GBR", partner = "all", commodity = "AG4", year = 2023), "but sent")
})

test_that("AG5 does not bring the total along with it", {
  # The UN counts characters, and TOTAL has five.
  db <- transform(un_db[un_db$reporterCode == 842 & un_db$partnerCode == 0 & un_db$cmdCode == "TOTAL", ])
  seen <- fake_un(rbind(db, transform(db, cmdCode = "00111")))
  x <- ct_trade("USA", commodity = "AG5", flow = "X", year = 2023, classification = "SS")
  expect_equal(x$commodity_code, "00111")
})

test_that("a reply that fills up unexpectedly is asked for again in halves", {
  fake_un(limit = 50L)
  local_mocked_bindings(ct_limits = function(...) list(rows = 50L, periods = 1L),
                        ct_plan = function(q, limits) lapply(q$period, function(p) utils::modifyList(q, list(period = p))))
  x <- ct_trade("GBR", partner = c("0", "CHN", "DEU"), commodity = "AG4", year = c(2021, 2023))
  expect_equal(sum(x$trade_value_usd), truth(826, c(0, 156, 276), unique(un_db$cmdCode[nchar(un_db$cmdCode) == 4]),
                                             c("X", "M"), c(2021, 2023)))
  # Every partner of every reporter, for one product, is split by country
  fake_un(limit = 7L)
  local_mocked_bindings(ct_limits = function(...) list(rows = 7L, periods = 1L))
  x <- ct_trade("all", partner = "all", flow = "X", year = 2023)
  expect_equal(nrow(x), 35L)
  # A single row that fills the reply cannot be split
  fake_un(limit = 1L)
  local_mocked_bindings(ct_limits = function(...) list(rows = 1L, periods = 1L))
  expect_error(ct_trade("GBR", flow = "X", year = 2023), "cut its reply", class = "comtrade_http_error")
})

test_that("a request that would take hours stops first", {
  seen <- fake_un()
  options(comtrade.max_requests = 5)
  expect_error(ct_trade("all", partner = "all", commodity = "AG4", year = 2023), "requests without a key")
  expect_length(seen$query, 1L)  # the count
})

test_that("a key is sent in a header, with larger limits", {
  seen <- fake_un()
  options(comtrade.key = "not-a-real-key")
  ct_trade("GBR", commodity = "AG4", year = 2020:2023)
  expect_equal(seen$path, "/data/v1/get/C/A/HS")
  expect_equal(seen$query[[1L]]$period, as.character(2020:2023))
  expect_false(any(grepl("not-a-real-key", unlist(seen$query))))
  sent <- NULL
  httr2::local_mocked_responses(function(req) {
    sent <<- req
    json(un_reply(un_db[un_db$reporterCode == 826, ][1, ]))
  })
  ct_trade("GBR", year = 2023, cache = FALSE)
  expect_equal(httr2::req_get_headers(sent, "reveal")$`Ocp-Apim-Subscription-Key`, "not-a-real-key")
})

test_that("replies are kept for a day, but empty ones are not", {
  seen <- fake_un()
  a <- ct_trade("GBR", year = 2023)
  b <- ct_trade("GBR", year = 2023)
  expect_identical(a, b)
  expect_length(seen$query, 1L)
  ct_trade("GBR", year = 2023, cache = FALSE)
  ct_trade("GBR", year = 2021)
  expect_length(seen$query, 3L)
  for (i in 1:2) expect_warning(ct_trade("GBR", year = 2022), "no data here for \"United Kingdom\" \\(2022\\)")
  expect_length(seen$query, 5L)
  # A stale or broken file is fetched again
  file <- list.files(getOption("comtrade.cache_dir"), full.names = TRUE)
  expect_length(file, 2L)
  Sys.setFileTime(file, Sys.time() - 90000)
  ct_trade("GBR", year = 2023)
  expect_length(seen$query, 6L)
  for (f in file) writeLines("broken", f)
  expect_equal(ct_trade("GBR", year = 2023), a)
})

test_that("the UN's own explanation is passed on", {
  fake_un()
  say <- function(status, text, headers = list()) {
    httr2::local_mocked_responses(function(req) json(text, status, headers))
    tryCatch(ct_trade("GBR", year = 2023), error = identity)
  }
  e <- say(403L, '{"statusCode":403,"message":"Out of call volume quota. Quota will be replenished in 00:08:25."}')
  expect_s3_class(e, "comtrade_http_error")
  expect_match(conditionMessage(e), "replenished in 00:08:25")
  expect_no_match(conditionMessage(e), "authentication|Check the key")
  e <- say(400L, '{"error":"Invalid parameter value","details":[{"memberNames":["reporterCode"],"errorMessage":"The field reporterCode is invalid"}]}')
  expect_match(conditionMessage(e), "Invalid parameter value.*The field reporterCode is invalid")
  expect_match(conditionMessage(say(401L, '{"statusCode":401,"message":"Access denied due to invalid subscription key."}')), "invalid.*Check the key")
  # A message with braces must not be run as code
  expect_match(conditionMessage(say(400L, '{"message":"bad {x}"}')), "bad \\{x\\}")
  # httr2 would sleep for the whole hour
  expect_match(conditionMessage(say(503L, "", list(`Retry-After` = "3600"))), "HTTP 503")
})

test_that("a reply that is not data, and no connection, are told apart", {
  fake_un()
  httr2::local_mocked_responses(function(req) httr2::response(200L))
  expect_error(ct_trade("GBR", year = 2023), "was not data", class = "comtrade_http_error")
  httr2::local_mocked_responses(function(req) httr2::response(200L, body = charToRaw("<html>Down</html>")))
  expect_error(ct_trade("GBR", year = 2023), "was not data", class = "comtrade_http_error")
  httr2::local_mocked_responses(function(req) stop("Could not resolve host"))
  expect_error(ct_trade("GBR", year = 2023), "Could not reach.*resolve host", class = "comtrade_offline_error")
})
