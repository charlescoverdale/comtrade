test_that("ISO codes give the UN's own numbers", {
  # Until 0.1.2 these five used ISO numbers, and returned no data.
  expect_equal(ct_country(c("USA", "FRA", "IND", "CHE", "NOR"), "reporter", 2023), c(842L, 251L, 699L, 757L, 579L))
  expect_equal(ct_country(c(840, 250, 356, 756, 578), "reporter", 2023), c(842L, 251L, 699L, 757L, 579L))
  expect_equal(ct_country(c("840", "36"), "partner", 2023), c(842L, 36L))
  expect_equal(ct_country(c("chl", " ARG", "ARE", "CZE"), "reporter"), c(152L, 32L, 784L, 203L))
  expect_equal(ct_country(c("0", "world", "W00"), "partner"), 0L)
  expect_null(ct_country("all", "reporter"))
  expect_equal(suppressMessages(ct_country("TWN", "reporter")), 490L)
})

test_that("a country that split or merged gets the code for the year", {
  expect_equal(ct_country("DEU", "reporter", 1985), 280L)
  expect_equal(ct_country("DEU", "reporter", 2023), 276L)
  expect_setequal(ct_country("DEU", "reporter", 1989:1995), c(276L, 280L))
  expect_equal(ct_country("USA", "reporter", 1975), 841L)
  expect_equal(ct_country("IND", "reporter", 1970), 356L)
  expect_equal(ct_country("VNM", "partner", 2000), 704L)
})

test_that("a code that is not there is an error with a suggestion", {
  expect_error(ct_country("XYZ", "reporter"), "not a country code")
  expect_error(ct_country("germany", "reporter"), "Did you mean \"DEU\"|DDR")
  expect_error(ct_country("9999", "partner"), "not a country code")
  expect_error(ct_country("world", "reporter"), "not a reporter")
  expect_error(ct_country(NA, "reporter"), "must be a country code")
  expect_error(ct_country(c("GBR", "DEU"), "reporter", many = FALSE), "one country here, not 2")
})

test_that("the list of countries is the UN's", {
  x <- ct_reporters()
  expect_named(x, c("code", "iso3", "name", "is_group", "from", "to"))
  expect_gt(nrow(x), 200L)
  expect_false(anyNA(x$name) || anyNA(x$iso3) || anyDuplicated(x$code) > 0)
  expect_equal(x$name[x$code == 842], "USA")
  expect_true(all(x$is_group[x$code %in% c(97, 975)]))
})

test_that("product codes are checked and expanded", {
  expect_equal(ct_commodity(c("2709", "2709", " 01")), c("2709", "01"))
  expect_equal(ct_commodity("2709,2710"), c("2709", "2710"))
  expect_error(ct_commodity(2709), "must be text")
  expect_error(ct_commodity("270"), "not an HS code")
  expect_error(ct_commodity("crude oil"), "not an HS code")
  expect_equal(ct_commodity("333", "SS"), "333")
  expect_length(ct_expand("AG2", "HS"), 98L)  # chapters 01 to 99, without 77
  expect_true(all(c("00111", "0015X", "TOTAL") %in% ct_expand("AG5", "SS")))
  expect_true(all(nchar(ct_expand("AG4", "HS")) == 4L))
  expect_true("TOTAL" %in% ct_expand(c("AG2", "TOTAL"), "HS"))
})

test_that("periods are years, or months for monthly data", {
  expect_equal(ct_period(c(2023, 2021, 2021)), c("2021", "2023"))
  expect_equal(ct_period("2023"), "2023")
  expect_equal(ct_period(2023, "M"), as.character(202301:202312))
  expect_equal(ct_period(c(202312, 202401), "M"), c("202312", "202401"))
  now <- as.integer(format(Sys.Date(), "%Y"))
  expect_true(all(as.integer(ct_period(now, "M")) <= as.integer(format(Sys.Date(), "%Y%m"))))
  for (bad in list(1961, now + 1, 2020.5, NA, "x", numeric(), 202301)) expect_error(ct_period(bad), "must be a year")
  for (bad in list(202313, 202300)) expect_error(ct_period(bad, "M"), "must be a year")
})

test_that("other arguments are checked before anything is sent", {
  seen <- fake_un()
  expect_error(ct_trade(), "required")
  expect_error(ct_trade("GBR", flow = "exports"), "flow")
  expect_error(ct_trade("GBR", frequency = "Q"), "frequency")
  expect_error(ct_trade("GBR", classification = "NACE"), "classification")
  expect_error(ct_top_products("GBR", level = 3), "level")
  expect_error(ct_top_products("GBR", flow = c("X", "M")), "one flow")
  expect_error(ct_top_products("GBR", n = 0), "above zero")
  expect_error(ct_top_partners("GBR", year = 2020:2023), "one year")
  expect_error(ct_growth("GBR", years = 2023), "at least two")
  expect_error(ct_balance("GBR", commodity = "AG2"), "one product")
  expect_error(ct_compare("GBR"), "at least two")
  expect_length(seen$query, 0L)
})

test_that("product search uses the UN's descriptions", {
  expect_true("2709" %in% ct_commodities("petroleum")$code)
  x <- ct_commodities("26", level = 4)
  expect_true("2601" %in% x$code && all(x$level == 4L))
  expect_equal(nrow(ct_commodities(level = 2)), 98L)
  expect_true(is.na(ct_commodities("27", level = 2)$parent[1L]))
  expect_equal(ct_commodities("270900")$parent, "2709")
  expect_equal(nrow(ct_commodities("(")[0, ]), 0L)  # not a regular expression
  expect_true("S" %in% ct_commodities("total", classification = "EBOPS")$code)
  expect_error(ct_commodities(classification = "NACE"), "classification")
})

test_that("the key is not printed", {
  old <- options(comtrade.key = NULL)
  key <- Sys.getenv("COMTRADE_API_KEY", NA)
  on.exit({
    options(old)
    if (is.na(key)) Sys.unsetenv("COMTRADE_API_KEY") else Sys.setenv(COMTRADE_API_KEY = key)
  })
  said <- capture.output(ct_set_key("made-up-key", install = TRUE), type = "message")
  expect_no_match(paste(said, collapse = " "), "made-up-key")
  expect_equal(ct_get_key(), "made-up-key")
  expect_equal(Sys.getenv("COMTRADE_API_KEY"), "made-up-key")
  for (bad in list("", NA_character_, 1, c("a", "b"), "  ")) expect_error(ct_set_key(bad), "non-empty string")
})
