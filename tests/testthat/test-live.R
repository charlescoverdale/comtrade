# Run once a week by GitHub, never by CRAN: does the UN still answer as the package
# expects? Countries revise old years a little, so values may differ by 1 per cent.
# By hand, about 25 requests:
#   LIVE_CHECKS=true Rscript -e 'testthat::test_local(".", filter = "live")'

live <- function() Sys.getenv("LIVE_CHECKS") == "true"
near <- function(x, y) expect_equal(x, y, tolerance = 0.01)
withr::local_options(comtrade.cache_dir = withr::local_tempdir(), .local_envir = teardown_env())

test_that("trade by year and month, and the latest year", {
  skip_if(!live())
  x <- quiet(ct_trade(c("USA", "FRA", "IND", "CHE", "NOR", "GBR"), flow = "X", year = 2023))
  near(x$trade_value_usd[match(c("USA", "FRA", "IND", "CHE", "NOR", "GBR"), x$reporter_iso)] / 1e9,
       c(2018.5, 660.4, 431.4, 419.9, 177.2, 521.2))
  near(quiet(ct_trade("GBR", flow = "X", year = 202301, frequency = "M"))$trade_value_usd / 1e9, 38.33)
  near(quiet(ct_trade("DEU", flow = "X", year = 1989, classification = "SITC"))$trade_value_usd / 1e9, 341.1)
  # The United Kingdom reports a year by the following summer
  expect_gte(quiet(ct_trade("GBR"))$year[1], as.integer(format(Sys.Date() - 240, "%Y")) - 1)
})

test_that("balance", {
  skip_if(!live())
  near(quiet(ct_balance("USA", "CHN", 2022))$balance / 1e9, -421.9)
})

test_that("a long request comes back whole", {
  skip_if(!live())
  x <- quiet(ct_top_products("AUS", year = 2023, n = Inf, level = 4))
  expect_gt(nrow(x), 1100)
  expect_equal(x$commodity_code[1], "2601")
  near(x$value[1] / 1e9, 90.3)
  # The headings make up nearly all of what the country says is its total
  expect_gt(sum(x$share_pct), 97)
})

test_that("partners and concentration", {
  skip_if(!live())
  p <- quiet(ct_top_partners("AUS", year = 2023, n = Inf))
  expect_equal(p$partner_desc[1], "China")
  near(sum(p$value), quiet(ct_trade("AUS", flow = "X", year = 2023))$trade_value_usd)
  near(quiet(ct_hhi("AUS", year = 2023))$hhi, 1554)
})

test_that("revealed comparative advantage", {
  skip_if(!live())
  x <- quiet(ct_rca("AUS", year = 2023))
  near(x$rca[x$commodity_code == "26"], 19.99)
})
