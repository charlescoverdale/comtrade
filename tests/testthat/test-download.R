# Sites that are down, changed or slow, and the saved copies

test_that("the UN's own explanation is passed on", {
  fake_un()
  say <- function(status, text, headers = list()) {
    httr2::local_mocked_responses(function(req) json(text, status, headers))
    tryCatch(ct_trade("GBR", year = 2023), error = identity)
  }
  # Texts that the UN sent. The version on CRAN called the first a bad key.
  e <- say(403L, '{"statusCode":403,"message":"Out of call volume quota. Quota will be replenished in 00:08:25."}')
  expect_s3_class(e, "comtrade_unavailable")
  expect_match(conditionMessage(e), "the trade of United Kingdom.*replenished in 00:08:25")
  e <- say(400L, '{"error":"Invalid parameter value","details":[{"memberNames":["reporterCode"],"errorMessage":"The field reporterCode is invalid"}]}')
  expect_match(conditionMessage(e), "Invalid parameter value The field reporterCode is invalid")
  expect_match(conditionMessage(say(401L, '{"statusCode":401,"message":"Access denied due to invalid subscription key."}')), "Check the key")
  # A message with braces must not be run as code
  expect_match(conditionMessage(say(400L, '{"message":"bad {x}"}')), "bad \\{x\\}")
  # httr2 would sleep for the whole hour
  expect_match(conditionMessage(say(503L, "", list(`Retry-After` = "3600"))), "HTTP 503")
})

test_that("a reply that is not the data asked for is an error", {
  fake_un()
  say <- function(text) {
    httr2::local_mocked_responses(function(req) json(text))
    ct_trade("AUS", year = 2023)
  }
  for (text in c("", "<html>We have moved</html>", "{}", '"yes"', '{"data":{"a":1}}')) expect_error(say(text), "not data")
  row <- un_db[un_db$reporterCode == 842 & un_db$period == 2023 & un_db$partnerCode == 0, ]
  reply <- function(x) as.character(jsonlite::toJSON(list(data = x), na = "null", digits = NA))
  expect_error(say(reply(row)), "another reporter")
  row$reporterCode <- 36
  expect_equal(nrow(say(reply(row))), 2)
  withr::local_options(comtrade.cache_dir = withr::local_tempdir())
  expect_error(say(reply(row[names(row) != "primaryValue"])), "primaryValue has gone")
  row$primaryValue <- "about a million"
  expect_error(suppressWarnings(say(reply(row))), "without a value")
})

test_that("replies are kept for a day, but empty ones are not", {
  seen <- fake_un()
  a <- quiet(ct_trade("USA", year = 2023))
  expect_identical(ct_trade("USA", year = 2023), a)
  expect_length(seen$query, 1)
  ct_trade("USA", year = 2023, cache = FALSE)
  expect_length(seen$query, 2)
  for (i in 1:2) expect_warning(ct_trade("USA", year = 2020))
  expect_length(seen$query, 4)
  # A broken file is fetched again
  file <- list.files(getOption("comtrade.cache_dir"), full.names = TRUE)
  expect_length(file, 1)
  writeLines("broken", file)
  expect_identical(ct_trade("USA", year = 2023), a)
})

test_that("when the UN is down, an older copy is used with its date", {
  fake_un()
  a <- quiet(ct_trade("USA", year = 2023))
  Sys.setFileTime(list.files(getOption("comtrade.cache_dir"), full.names = TRUE), as.POSIXct("2026-12-01 12:00"))
  httr2::local_mocked_responses(function(req) json('{"message":"Out of call volume quota."}', 403L))
  expect_warning(x <- ct_trade("USA", year = 2023), "saved on 2026-12-01.*quota")
  expect_identical(x, a)
  expect_error(ct_trade("USA", year = 2023, cache = FALSE), class = "comtrade_unavailable")
  expect_error(ct_trade("USA", year = 2022), class = "comtrade_unavailable")
  # A copy does not hide a request that the UN will never answer
  httr2::local_mocked_responses(function(req) json('{"error":"Invalid parameter value"}', 400L))
  expect_error(ct_trade("USA", year = 2023), "Invalid parameter")
})

test_that("no connection gives one clear message", {
  fake_un()
  # Port 9 answers nobody
  withr::local_envvar(http_proxy = "http://127.0.0.1:9", https_proxy = "http://127.0.0.1:9")
  httr2::local_mocked_responses(NULL)
  local_mocked_bindings(req_retry = function(req, ...) req, .package = "httr2")
  expect_error(quiet(ct_trade("GBR", year = 2023)), "Could not reach UN Comtrade for the trade of United Kingdom", class = "comtrade_offline_error")
})

test_that("clearing the cache leaves other files alone", {
  dir <- withr::local_tempdir()
  withr::local_options(comtrade.cache_dir = dir)
  own <- c("thesis.docx", "my_data.rds", "comtrade-notes.rds")
  hash <- strrep("0a", 16)
  file.create(file.path(dir, c(own, "endpoint=trade_reporter=826_partner=0.rds", paste0("comtrade-", c("data", "years"), "-", hash, ".rds"))))
  expect_message(expect_true(ct_cache_clear()), "3 saved")
  expect_setequal(list.files(dir), own)
  expect_message(expect_false(ct_cache_clear()), "no saved")
})
