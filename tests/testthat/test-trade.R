test_that("a request goes out as the UN expects, and its own reply is read", {
  seen <- fake_un()
  reply <- paste(readLines(test_path("files", "reply.json")), collapse = "\n")
  httr2::local_mocked_responses(function(req) {
    seen$url <- httr2::url_parse(req$url)
    json(reply)
  })
  x <- ct_trade("AUS", partner = "CHN", commodity = "2601", flow = "M", year = 2023)
  expect_equal(seen$url$path, "/public/v1/preview/C/A/HS")
  # Totals only: never the parts by transport, customs procedure or second partner
  expect_equal(seen$url$query[c("partner2Code", "customsCode", "motCode")], list(partner2Code = "0", customsCode = "C00", motCode = "0"))
  expect_equal(seen$url$query[c("reporterCode", "partnerCode", "cmdCode", "flowCode", "period")],
               list(reporterCode = "36", partnerCode = "156", cmdCode = "2601", flowCode = "M", period = "2023"))
  expect_equal(x[c("reporter_iso", "partner_iso", "flow_desc", "commodity_code", "year", "period")],
               data.frame(reporter_iso = "AUS", partner_iso = "CHN", flow_desc = "Import", commodity_code = "2601", year = 2023L, period = "2023"))
  expect_equal(round(x$trade_value_usd), 1721253)
})

test_that("a long request is split, and every row comes once", {
  # The version on CRAN took a full reply for the whole answer
  for (limit in c(20, 50, 100)) {
    seen <- fake_un(limit = limit)
    x <- quiet(ct_trade("AUS", commodity = c("AG2", "AG4"), flow = "X", year = 2023))
    expect_equal(nrow(x), 97 + 31)
    expect_equal(sum(x$trade_value_usd[nchar(x$commodity_code) == 2]), truth(36, 0, "TOTAL"))
    y <- quiet(ct_trade("AUS", partner = "all", flow = "X", year = 2023))
    expect_equal(nrow(y), 212)
    expect_equal(sum(y$trade_value_usd[y$partner != 0]), truth(36, 0, "TOTAL"))
  }
  # Asked for by itself and as one of many, a code comes once
  x <- quiet(ct_trade("AUS", commodity = c("2601", "AG4"), flow = "X", year = 2023))
  expect_equal(sum(x$commodity_code == "2601"), 1)
})

test_that("an incomplete answer is an error, and is not saved", {
  fake_un(limit = 50, miscount = 1)
  for (i in 1:2) {
    expect_error(quiet(ct_trade("AUS", partner = "all", flow = "X", year = 2023)), "counts 213 rows .* but sent 212")
  }
  # One row that fills the reply cannot be split
  fake_un(limit = 1)
  expect_error(quiet(ct_trade("USA", flow = "X", year = 2023)), "cut its reply")
  # The same trade twice would be counted twice
  fake_un(rbind(un_db, un_db))
  expect_error(quiet(ct_trade("USA", year = 2023)), "more than one figure")
  # A request that would take an hour stops first
  fake_un(limit = 50)
  withr::local_options(comtrade.max_requests = 3)
  expect_error(quiet(ct_trade("AUS", partner = "all", flow = "X", year = 2023)), "needs about 8 requests without a key")
})

test_that("a key is sent in a header, with longer replies and 12 years at a time", {
  seen <- fake_un(key = "not-a-real-key")
  x <- quiet(ct_trade("USA", partner = "CHN", year = 2022:2023))
  expect_equal(seen$path, "/data/v1/get/C/A/HS")
  expect_equal(seen$query[[1]]$period, c("2022", "2023"))
  expect_false(any(grepl("not-a-real-key", unlist(seen$query))))
  expect_equal(nrow(x), 4)
  httr2::local_mocked_responses(function(req) {
    seen$key <- httr2::req_get_headers(req, "reveal")$`Ocp-Apim-Subscription-Key`
    json('{"data":[],"error":""}')
  })
  suppressWarnings(ct_trade("GBR", year = 2023))
  expect_equal(seen$key, "not-a-real-key")
})

test_that("what is missing is named, and the columns are always the same", {
  fake_un()
  full <- quiet(ct_trade("USA", year = 2023))
  expect_warning(x <- ct_trade("USA", year = 2020:2021), "USA, exports: 2020 to 2021")
  expect_equal(x, full[0, ])
  expect_equal(vapply(x, typeof, ""), vapply(full, typeof, ""))
  expect_warning(x <- ct_trade("BMU", year = 2010), "Bermuda, exports: 2010")
  expect_equal(x$flow, "M")
  expect_warning(ct_trade("AUS", c("CHN", "PRK"), "2601", year = 2023), "Trade with Dem. People's Rep. of Korea")
  expect_warning(ct_trade("AUS", "CHN", c("2601", "2602"), year = 2023), "Product 2602")
})

test_that("a balance is exports less imports, and 0 is not the same as not reported", {
  fake_un()
  x <- quiet(ct_balance("USA", partner = "CHN", year = 2022:2023))
  # The figures on the UN's website on 29 December 2026
  expect_equal(round(x$exports), c(153837022415, 147805519996))
  expect_equal(round(x$imports), c(575688091172, 448017376384))
  expect_equal(x$balance, x$exports - x$imports)
  # Australia bought no iron ore from Korea, so 0
  expect_equal(ct_balance("AUS", "KOR", 2023, "2601")$imports, 0)
  # Bermuda did not report its exports, so they are missing. They were 0.
  x <- suppressWarnings(ct_balance("BMU", "USA", 2010))
  expect_equal(round(x$imports), 695275013)
  expect_true(is.na(x$exports) && is.na(x$balance))
  expect_named(suppressWarnings(ct_balance("USA", year = 2020)), names(x))
})

test_that("the default year is the last that every country has reported", {
  fake_un()
  expect_message(x <- ct_trade("USA", flow = "X"), "2023")
  expect_equal(x$year, 2023)
  expect_equal(quiet(suppressWarnings(ct_trade(c("BMU", "USA"))))$year[1], 2010)
  expect_error(ct_trade("all"), "year")
})
