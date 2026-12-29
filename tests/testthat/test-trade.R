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
  expect_warning(x <- ct_trade("USA", year = 2020:2021), "\\* USA: 2020 to 2021$")
  expect_equal(x, full[0, ])
  expect_equal(vapply(x, typeof, ""), vapply(full, typeof, ""))
  expect_warning(x <- ct_trade("BMU", year = 2010), "Bermuda, exports: 2010")
  expect_equal(x$flow, "M")
  expect_warning(ct_trade("AUS", c("CHN", "PRK"), "2601", year = 2023), "Australia with Dem. People's Rep. of Korea, product 2601: 2023")
  expect_warning(ct_trade("AUS", "CHN", c("2601", "2602"), year = 2023), "Australia with China, product 2602: 2023")
})

test_that("every country with every partner gives its rows when something is missing", {
  fake_un()
  expect_warning(x <- quiet(ct_trade("all", partner = "all", commodity = "2601", flow = c("X", "RM"), year = 2023)),
                 "Every country, re-imports, product 2601: 2023")
  expect_equal(nrow(x), sum(un_db$reporterCode != -2 & un_db$cmdCode == "2601" & un_db$flowCode == "X" & un_db$period == "2023"))
  expect_gt(nrow(x), 0)
})

test_that("each gap among what was asked for is named, and once", {
  gaps <- function(have, from, to, commodity, flow, period, ...) {
    x <- data.frame(reporter = have[[1]], partner = have[[2]], flow = have[[3]], code = have[[4]], period = have[[5]])
    w <- tryCatch(ct_warn_missing(x, from, to, commodity, flow, as.character(period), ...), warning = conditionMessage)
    if (is.null(w)) character() else gsub("\n", " ", sub("^[^*]*\\* ", "", cli::ansi_strip(w)))
  }
  # The UK's exports to China are there for all four years, and to South Africa from 2000
  uk <- list(826L, c(rep(156L, 4), 710L, 710L), "X", "TOTAL", as.character(c(1998:2001, 2000:2001)))
  said <- gaps(uk, 826, c(156, 710), "TOTAL", "X", 1998:2001)
  expect_match(said, "^United Kingdom with South Africa, exports: 1998 to 1999 ")
  expect_match(said, "Up to 1999 the UN has South Africa under \"711\", which is Southern African Customs Union")
  # Hong Kong's exports are there and its re-exports are not
  expect_equal(gaps(list(344L, 0L, "X", "TOTAL", "2023"), 344, 0, "TOTAL", c("X", "RX"), 2023), "China, Hong Kong SAR, re-exports: 2023")
  # A country with nothing is named once, whatever else was asked for
  expect_equal(gaps(list(36L, 0L, c("X", "M"), "01", "2023"), c(36, 60), 0, c("AG2", "01"), c("X", "M"), 2023), "Bermuda: 2023")
  expect_equal(gaps(list(integer(), integer(), character(), character(), character()), 36, NULL, c("AG2", "TOTAL"), "X", 202301:202303),
               "Australia, exports: 202301 to 202303")
  # Every country, and nobody has the second product
  expect_equal(gaps(list(36L, 0L, "X", "2601", "2023"), NULL, 0, c("2601", "2602"), "X", 2023), "Every country, exports, product 2602: 2023")
  # Every country with every partner: nobody to name, but the flow, the product or the year
  expect_equal(gaps(list(36L, 0L, "X", "2601", "2023"), NULL, NULL, "2601", c("X", "RM"), 2023), "Every country, re-imports, product 2601: 2023")
  expect_equal(gaps(list(36L, 0L, "X", "2601", "2023"), NULL, NULL, "2601", "X", 2023:2024), "Every country, exports, product 2601: 2024")
  expect_equal(gaps(list(integer(), integer(), character(), character(), character()), NULL, NULL, c("AG2", "TOTAL"), "X", 2023),
               "Every country, exports: 2023")
  # One combination out of 2 x 2 x 2 x 2 is missing, and it is the one that is named
  all <- expand.grid(c(36L, 60L), c(0L, 156L), c("X", "M"), c("01", "02"), "2023", stringsAsFactors = FALSE)
  expect_equal(gaps(all[!(all[[1]] == 60 & all[[2]] == 156 & all[[3]] == "M" & all[[4]] == "02"), ], c(36, 60), c(0, 156), c("01", "02"), c("X", "M"), 2023),
               "Bermuda with China, imports, product 02: 2023")
  # Nothing is missing
  expect_equal(gaps(list(36L, c(0L, 156L), "X", "01", "2023"), 36, NULL, "AG2", "X", 2023), character())
  # Germany has two codes. One of them covers each year.
  expect_equal(gaps(list(c(280L, 276L), 0L, "X", "TOTAL", c("1990", "1991")), c(280, 276), 0, "TOTAL", "X", 1990:1991), character())
  # For a balance, one side without a row is not a gap, unless it is the country's total
  expect_equal(gaps(list(36L, 156L, "X", "2601", "2023"), 36, 156, "2601", c("X", "M"), 2023, by_flow = FALSE), character())
  expect_equal(gaps(list(36L, 0L, "X", "TOTAL", "2023"), 36, 0, "TOTAL", c("X", "M"), 2023, by_flow = FALSE), "Australia, imports: 2023")
})

test_that("countries that were part of another are looked for in the right years", {
  up_to <- function(iso3, year) ct_before(data.frame(iso3 = iso3, year = as.integer(year)))
  expect_match(up_to("RUS", 1990), "\"810\", which is USSR")
  expect_match(up_to(c("CZE", "SVK"), 1992), "Czechia and Slovakia under \"200\"")
  # The UN has figures under 891 up to 2005, and Serbia's own from 2006
  expect_equal(up_to("SRB", 2005), "Up to 2005 the UN has Serbia under \"891\", which is Serbia and Montenegro.")
  expect_equal(up_to("SSD", 2010), "Up to 2010 the UN has South Sudan under \"736\", which is Sudan.")
  expect_match(up_to("SRB", 1985), "\"890\", which is Yugoslavia")
  # In 1991 nobody has Russia. From 2000 South Africa has its own code.
  for (x in list(list("RUS", 1991), list("ZAF", 2000), list("GBR", 1970))) expect_length(up_to(x[[1]], x[[2]]), 0)
})

test_that("the UN's estimates are marked", {
  row <- un_db[un_db$reporterCode == 36 & un_db$partnerCode == 0 & un_db$cmdCode == "26" & un_db$flowCode == "X", ][c(1, 1, 1), ]
  row$cmdCode <- c("2601", "2602", "2603")
  row$netWgt <- c(10, 20, 0)
  row$qty <- c(5, 6, 7)
  row$qtyUnitAbbr <- c("kg", "kg", "N/A")
  row$isNetWgtEstimated <- c(FALSE, TRUE, FALSE)
  row$isQtyEstimated <- c(TRUE, FALSE, TRUE)
  fake_un(row)
  x <- quiet(ct_trade("AUS", commodity = c("2601", "2602", "2603"), flow = "X", year = 2023))
  expect_equal(x$net_weight_kg, c(10, 20, NA))
  expect_equal(x$weight_estimated, c(FALSE, TRUE, NA))
  expect_equal(x$quantity_estimated, c(TRUE, FALSE, NA))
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
