test_that("countries get the UN's own number for the year", {
  # The version on CRAN sent the ISO numbers of these five, and returned no data
  expect_equal(ct_country(c("USA", "FRA", "IND", "CHE", "NOR"), "reporter", 2023), c(842, 251, 699, 757, 579))
  expect_equal(ct_country(c(840, 250, 356, 756, 578), "partner", 2023), c(842, 251, 699, 757, 579))
  expect_equal(ct_country(c("chl", " ARG", "36"), "reporter"), c(152, 32, 36))
  expect_equal(ct_country(c("0", "world"), "partner"), 0)
  expect_equal(quiet(ct_country("TWN", "partner")), 490)
  # Countries that split or merged. The UN's list of partners for 1970 has these numbers
  expect_equal(ct_country(c("DEU", "USA", "IND", "PAK", "VNM"), "partner", 1970), c(280, 841, 356, 588, 868))
  expect_setequal(ct_country("DEU", "reporter", 1989:1995), c(276, 280))
})

test_that("a wrong country is an error that names the argument", {
  expect_error(ct_trade(), "reporter")
  for (bad in list(NULL, NA, character(), TRUE, "", "UK", "XYZ", 9999)) expect_error(ct_trade(bad), "reporter")
  expect_error(ct_trade("germany"), "Did you mean.*DEU")
  expect_error(ct_trade("GBR", "XYZ"), "partner")
  expect_error(ct_trade("world"), "only countries do")
  # The UN gives "Europe EU, nes" the code of Monaco
  expect_error(ct_trade("GBR", "MCO"), "MCO")
  for (bad in list(c("GBR", "DEU"), "all")) expect_error(ct_hhi(bad), "one country")
})

test_that("other wrong arguments are caught before anything is sent", {
  seen <- fake_un()
  for (bad in list(2709, "270", "2790", "crude oil", "AG3", NA_character_, "")) {
    expect_error(ct_trade("GBR", commodity = bad, year = 2023), "commodity")
  }
  for (bad in list("AG2", "01,02", c("01", "02"))) expect_error(ct_balance("GBR", commodity = bad, year = 2023), "one product")
  for (bad in list("exports", NA, NULL)) expect_error(ct_trade("GBR", flow = bad, year = 2023), "flow")
  for (bad in list(1961, 2100, 2020.5, NA, "x", numeric(), Inf, 202301)) expect_error(ct_trade("GBR", year = bad), "year")
  for (bad in list(202313, 202300)) expect_error(ct_trade("GBR", year = bad, frequency = "M"), "year")
  expect_error(ct_trade("GBR", year = 1980), "SITC")
  expect_error(ct_trade("GBR", year = 2023, frequency = "Q"), "frequency")
  # The UN answers that there are none
  expect_error(ct_trade("GBR", year = 2023, classification = "H5"), "single editions")
  expect_error(ct_trade("GBR", year = 2023, classification = "NACE"), "classification")
  expect_error(ct_trade("GBR", year = 2023, cache = NA), "cache")
  for (f in list(ct_top_products, ct_top_partners)) {
    for (bad in list(0, NA, "5", 2.5, 1:2)) expect_error(f("GBR", year = 2023, n = bad), "`n`")
    expect_error(f("GBR", year = 2023, flow = c("X", "M")), "one flow")
    expect_error(f("GBR", year = 2022:2023), "one year")
  }
  for (bad in list(3, "2", NA, NULL)) expect_error(ct_rca("GBR", year = 2023, level = bad), "level")
  expect_error(ct_hhi("GBR", year = 2023, by = "country"), "`by`")
  expect_length(seen$query, 0)
})

test_that("periods are years, or months for monthly data", {
  expect_equal(ct_period(c("2023", "2021", "2021")), c("2021", "2023"))
  expect_equal(ct_period(2023, "M"), as.character(202301:202312))
  expect_equal(ct_period(c(202401, 202312), "M"), c("202312", "202401"))
  expect_equal(ct_spans(c(2003, 2001, 2002, 2009)), "2001 to 2003, 2009")
})

test_that("the lists of countries and products are the UN's", {
  x <- ct_reporters()
  expect_false(anyNA(x$name) || anyNA(x$iso3) || anyDuplicated(x$code) > 0)
  expect_equal(x$iso3[match(c(842, 97, 826), x$code)], c("USA", "EUR", "GBR"))
  expect_true("2709" %in% ct_commodities("petroleum")$code)
  expect_equal(ct_commodities("270900")$parent, "2709")
  expect_equal(ct_commodities("3330", classification = "SITC")$parent, "333")
  expect_equal(nrow(ct_commodities("(no such thing")), 0)
  expect_error(ct_commodities(level = 3), "2, 4, and 6")
  expect_error(ct_commodities(classification = "EBOPS"), "classification")
  for (bad in list(NA, c("a", "b"), "", TRUE)) expect_error(ct_commodities(bad), "query")
})

test_that("the key is checked, kept and never printed", {
  withr::local_options(comtrade.key = NULL)
  withr::local_envvar(COMTRADE_API_KEY = NA)
  said <- capture.output(ct_set_key(" made-up-key ", install = TRUE), type = "message")
  expect_no_match(paste(said, collapse = " "), "made-up-key")
  expect_equal(c(ct_get_key(), Sys.getenv("COMTRADE_API_KEY")), c("made-up-key", "made-up-key"))
  for (bad in list("", NA_character_, 1, c("a", "b"), "  ")) expect_error(ct_set_key(bad), "key")
})
