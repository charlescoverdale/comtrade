# Each indicator against a direct calculation on the stand-in database.

hs2 <- unique(un_db$cmdCode[nchar(un_db$cmdCode) == 2])
hs4 <- unique(un_db$cmdCode[nchar(un_db$cmdCode) == 4])
partners <- setdiff(unique(un_db$partnerCode), 0L)

test_that("top products and partners rank everything and share the total", {
  fake_un()
  x <- ct_top_products("AUS", year = 2023, n = 3, level = 4)
  v <- sapply(hs4, function(k) truth(36, 0, k, "X", 2023))
  expect_equal(x$commodity_code, names(sort(v, decreasing = TRUE))[1:3])
  expect_equal(x$share_pct, round(unname(100 * sort(v, decreasing = TRUE)[1:3] / truth(36, 0, "TOTAL", "X", 2023)), 2))
  expect_equal(x$rank, 1:3)
  y <- ct_top_partners("AUS", year = 2023)
  expect_setequal(y$partner, partners)  # the world is not a partner
  expect_equal(y$value[1L], max(sapply(partners, function(p) truth(36, p, "TOTAL", "X", 2023))))
  expect_equal(sum(y$share_pct), 100, tolerance = 1e-3)
})

test_that("the revealed comparative advantage uses the sum of all reporters", {
  # Until 0.1.2 the world was asked for as a reporter, which it never is.
  fake_un()
  x <- ct_rca("AUS", year = 2023)
  everyone <- unique(un_db$reporterCode)
  want <- sapply(x$commodity_code, function(k) {
    (truth(36, 0, k, "X", 2023) / truth(36, 0, "TOTAL", "X", 2023)) /
      (truth(everyone, 0, k, "X", 2023) / truth(everyone, 0, "TOTAL", "X", 2023))
  })
  expect_equal(x$rca, round(unname(want), 4))
  expect_setequal(x$commodity_code, hs2)
  expect_equal(x$has_advantage, x$rca > 1)
  expect_equal(sum(x$world_share), 1)
  s <- ct_share("AUS", commodity = c("TOTAL", hs2[1]), year = 2023)
  expect_equal(s$share_pct[s$commodity_code == "TOTAL"],
               round(100 * truth(36, 0, "TOTAL", "X", 2023) / truth(everyone, 0, "TOTAL", "X", 2023), 4))
})

test_that("a product the country does not export has an index of 0", {
  db <- un_db[!(un_db$reporterCode == 36 & un_db$cmdCode == hs2[2]), ]
  fake_un(db)
  x <- ct_rca("AUS", year = 2023)
  expect_equal(x$rca[x$commodity_code == hs2[2]], 0)
  expect_false(anyNA(x$commodity_desc))
})

test_that("the concentration index is the sum of squared shares", {
  fake_un()
  x <- ct_hhi("AUS", year = c(2021, 2023))
  v <- sapply(partners, function(p) truth(36, p, "TOTAL", "X", 2023))
  expect_equal(x$year, c(2021L, 2023L))
  expect_equal(x$hhi[2L], round(1e4 * sum((v / sum(v))^2)))
  expect_equal(x$unspecified_pct[2L], round(100 * v[partners == 899] / sum(v), 2))
  y <- ct_hhi("AUS", year = 2023, by = "product")
  w <- sapply(hs2, function(k) truth(36, 0, k, "X", 2023))
  expect_equal(y$hhi, round(1e4 * sum((w / sum(w))^2)))
  expect_equal(y$n_items, length(hs2))
})

test_that("growth is only worked out between neighbouring years", {
  fake_un()
  expect_warning(x <- ct_growth("GBR", years = 2020:2023), "2022")
  v <- sapply(c(2020, 2021, 2023), function(y) truth(826, 0, "TOTAL", "X", y))
  expect_equal(x$year, c(2020L, 2021L, 2023L))
  expect_equal(x$growth_yoy, c(NA, round(100 * (v[2] / v[1] - 1), 2), NA))
  expect_equal(x$index_100, round(100 * v / v[1], 2))
  expect_equal(x$growth_cumulative, round(100 * (v / v[1] - 1), 2))
})

test_that("a balance has both sides", {
  fake_un()
  x <- ct_balance("GBR", partner = "CHN", year = c(2021, 2023))
  expect_equal(x$balance, sapply(c(2021, 2023), function(y) truth(826, 156, "TOTAL", "X", y) - truth(826, 156, "TOTAL", "M", y)))
  # Only exports of this product: no imports, so zero
  code <- hs4[1]
  db <- un_db[!(un_db$cmdCode == code & un_db$flowCode == "M"), ]
  fake_un(db)
  x <- ct_balance("GBR", partner = "CHN", year = 2023, commodity = code)
  expect_equal(c(x$imports, x$balance), c(0, truth(826, 156, code, "X", 2023)))
  # Total imports not reported: not known, so missing
  fake_un(un_db[un_db$flowCode == "X", ])
  x <- ct_balance("GBR", year = 2023)
  expect_true(is.na(x$imports) && is.na(x$balance) && !is.na(x$exports))
})

test_that("countries are compared under their own names, with the index", {
  fake_un()
  code <- hs2[3]
  x <- ct_compare(c("GBR", "FRA"), commodity = code, year = 2023)
  expect_equal(x$reporter_desc, c("United Kingdom", "France"))
  everyone <- unique(un_db$reporterCode)
  want <- sapply(c(826, 251), function(r) {
    (truth(r, 0, code, "X", 2023) / truth(r, 0, "TOTAL", "X", 2023)) /
      (truth(everyone, 0, code, "X", 2023) / truth(everyone, 0, "TOTAL", "X", 2023))
  })
  expect_equal(x$rca, round(want, 4))
  expect_equal(x$balance, x$exports - x$imports)
  expect_equal(ct_compare(c("GBR", "FRA"), year = 2023)$rca, c(1, 1))
  # A country with no data is missing, not zero
  expect_warning(x <- ct_compare(c("GBR", "DEU"), year = 2023), "Germany")
  expect_true(is.na(x$exports[2L]) && is.na(x$rca[2L]))
})

test_that("the default year is the last one reported", {
  seen <- fake_un()
  expect_equal(unique(ct_trade("GBR")$year), 2023L)
  expect_match(seen$path[1L], "getDA")
  expect_equal(ct_growth("GBR", years = NULL)$year, c(2020L, 2021L, 2023L)) |> suppressWarnings()
})

test_that("nothing reported gives a table with no rows and the same columns", {
  fake_un()
  for (call in list(quote(ct_top_products("GBR", year = 2022)), quote(ct_top_partners("GBR", year = 2022)),
                    quote(ct_rca("GBR", year = 2022)), quote(ct_hhi("GBR", year = 2022)),
                    quote(ct_growth("GBR", years = c(2019, 2022))), quote(ct_share("GBR", year = 2022)),
                    quote(ct_balance("GBR", year = 2022)))) {
    x <- suppressWarnings(eval(call))
    full <- call
    full$year <- if ("years" %in% names(call)) NULL else 2023
    if ("years" %in% names(call)) full$years <- c(2020, 2021)
    expect_equal(nrow(x), 0L)
    expect_named(x, names(suppressWarnings(eval(full))))
  }
})

test_that("services totals are found in whichever edition a country uses", {
  db <- data.frame(reporterCode = c(276L, 156L), partnerCode = 0L, flowCode = "X", cmdCode = c("S", "200"),
                   period = "2023", primaryValue = c(440, 330))
  seen <- fake_un(db)
  x <- ct_services(c("DEU", "CHN"), flow = "X", year = 2023)
  expect_equal(seen$path, "/public/v1/preview/S/A/EB")
  expect_equal(x$trade_value_usd[order(x$service_code)], c(330, 440))
  # Never both totals for one country
  fake_un(rbind(db, transform(db[1, ], cmdCode = "200")))
  expect_equal(nrow(ct_services("DEU", flow = "X", year = 2023)), 1L)
})

test_that("ct_available() reads every list asked for", {
  seen <- fake_un()
  x <- ct_available("GBR")
  expect_equal(x$year, c(2023L, 2021L, 2020L))
  expect_equal(basename(seen$path), c("HS", "SS"))
  ct_available("GBR", type = "S")
  expect_equal(seen$path[3L], "/public/v1/getDA/S/A/EB")
  expect_error(ct_available("GBR", type = "x"), "goods")
})
