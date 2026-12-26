# Real figures from the UN, checked by hand against its website in December 2026.
# Countries revise old years a little, so they are compared to within 1%.

live <- function() {
  skip_on_cran()
  skip_if_offline("comtradeapi.un.org")
  old <- options(comtrade.cache_dir = tempfile("ct_"), rlib_message_verbosity = "quiet")
  do.call(on.exit, list(bquote(options(.(old))), add = TRUE), envir = parent.frame())
}
busy <- function(code) {
  tryCatch(code, comtrade_offline_error = function(e) skip("UN Comtrade is not answering"),
           comtrade_http_error = function(e) skip(conditionMessage(e)))
}
near <- function(x, y) expect_equal(x, y, tolerance = 0.01)

test_that("countries whose UN number is not their ISO number have data", {
  live()
  x <- busy(ct_trade(c("USA", "FRA", "IND", "CHE", "NOR", "GBR"), flow = "X", year = 2023))
  near(x$trade_value_usd[match(c("USA", "FRA", "IND", "CHE", "NOR", "GBR"), x$reporter_iso)] / 1e9,
       c(2018.5, 660.4, 431.4, 419.9, 177.2, 521.2))
})

test_that("partners add up to the world", {
  live()
  x <- busy(ct_trade("AUS", partner = "all", flow = "X", year = 2023))
  expect_gt(nrow(x), 200L)
  expect_equal(sum(x$trade_value_usd[x$partner != 0]), x$trade_value_usd[x$partner == 0], tolerance = 1e-6)
  p <- ct_top_partners("AUS", year = 2023, n = 1)
  expect_equal(p$partner_desc, "China")
  near(p$share_pct, 32.56)
  near(ct_hhi("AUS", year = 2023)$hhi, 1554)
})

test_that("a request over the limit comes back whole", {
  live()
  # 1,200 or so four-digit products, against the total
  x <- busy(ct_trade("AUS", commodity = c("AG4", "TOTAL"), flow = "X", year = 2023))
  expect_gt(nrow(x), 900L)
  total <- x$commodity_code == "TOTAL"
  expect_equal(sum(x$trade_value_usd[!total]), x$trade_value_usd[total], tolerance = 1e-3)
  near(x$trade_value_usd[x$commodity_code == "2601"] / 1e9, 90.3)
})

test_that("world shares use every reporting country", {
  live()
  near(busy(ct_share("AUS", "2601", year = 2023))$share_pct, 56.3)
})

test_that("months, old years and services", {
  live()
  near(busy(ct_trade("GBR", flow = "X", year = 202301, frequency = "M"))$trade_value_usd / 1e9, 38.33)
  x <- busy(ct_trade("DEU", flow = "X", year = 1989, classification = "SS"))
  expect_equal(x$reporter, 280L)
  near(x$trade_value_usd / 1e9, 341.1)
  near(busy(ct_services("GBR", flow = "X", year = 2015))$trade_value_usd / 1e9, 373.1)
  a <- busy(ct_available("GBR", type = "S"))
  expect_true(all(2000:2019 %in% a$year))
})
