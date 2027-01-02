# The expected figures were worked out in Python from the UN's own rows, asked for
# directly: every partner and chapter of Australia, and every country's exports.

test_that("the largest products and partners are ranked, with shares of the total", {
  fake_un()
  x <- quiet(ct_top_products("AUS", year = 2023, n = 3))
  expect_equal(x$commodity_code, c("27", "26", "71"))
  expect_equal(x$share_pct, c(34.98, 28.07, 5.43))
  expect_equal(sum(ct_top_products("AUS", year = 2023, n = Inf)$value), truth(36, 0, "TOTAL"))
  y <- ct_top_partners("AUS", year = 2023, n = Inf)
  expect_equal(y$partner_desc[1:3], c("China", "Areas, nes", "Japan"))
  expect_equal(y$share_pct[1:2], c(32.56, 17.30))
  expect_equal(nrow(y), 211)  # the world is not a partner
  expect_equal(sum(y$value), truth(36, 0, "TOTAL"))
})

test_that("the revealed comparative advantage is right", {
  # In the version on CRAN it never returned a row
  fake_un()
  x <- quiet(ct_rca("AUS", year = 2023))
  expect_equal(x$commodity_code[1], "26")
  expect_equal(x$rca[match(c("26", "51", "02", "87"), x$commodity_code)], c(19.9851, 10.9828, 4.5698, 0.0523))
  expect_equal(c(sum(x$reporter_share), sum(x$world_share)), c(1, 1))
  expect_identical(x$has_advantage, x$reporter_share > x$world_share)
  # An index just above 1 is an advantage, though it prints as 1
  db <- un_db[un_db$cmdCode == "TOTAL" | nchar(un_db$cmdCode) == 2, ]
  own <- db$reporterCode == 36 & db$partnerCode == 0 & db$flowCode == "X" & db$period == "2023"
  world <- db$reporterCode == -2
  value <- function(rows, code) db$primaryValue[rows & db$cmdCode == code]
  db$primaryValue[own & db$cmdCode == "87"] <-
    1.00002 * value(world, "87") / sum(db$primaryValue[world & db$cmdCode != "TOTAL"]) * value(own, "TOTAL")
  fake_un(db)
  y <- quiet(ct_rca("AUS", year = 2023))
  y <- y[y$commodity_code == "87", ]
  expect_equal(c(y$rca, y$has_advantage), c(1, 1))
  # A product that the country does not export has 0
  fake_un(un_db[!(un_db$reporterCode == 36 & un_db$cmdCode == "87"), ])
  x <- quiet(ct_rca("AUS", year = 2023))
  expect_equal(x[x$commodity_code == "87", c("reporter_value", "rca")], data.frame(reporter_value = 0, rca = 0), ignore_attr = TRUE)
  # World exports without one of the products are not world exports
  fake_un(un_db[!(un_db$reporterCode == -2 & un_db$cmdCode == "87"), ])
  expect_error(quiet(ct_rca("AUS", year = 2023)), "not complete")
})

test_that("a message says that a year is not complete, for three years", {
  # In January 2027, 18 of the countries that reported for 2023 were missing for 2024
  fake_un()
  local_mocked_bindings(ct_this_year = function() 2026L)
  expect_message(ct_rca("AUS", year = 2023), "Not every country has reported for 2023")
  local_mocked_bindings(ct_this_year = function() 2027L)
  expect_no_message(ct_rca("AUS", year = 2023), message = "Not every country")
})

test_that("a message says that the index of a group of countries compares unlike totals", {
  # Australia's rows under the EU's number, 97, and then ASEAN's, 975
  db <- un_db
  db$reporterCode[db$reporterCode == 36] <- 97
  fake_un(db)
  expect_message(x <- ct_rca("EUR", year = 2023), "exports of the EU leave out trade between its members")
  db$reporterCode[db$reporterCode == 97] <- 975
  fake_un(db)
  expect_message(ct_rca("R4", year = 2023), "exports of ASEAN leave out trade between its members")
  fake_un()
  expect_no_message(y <- ct_rca("AUS", year = 2023), message = "between its members")
  expect_equal(x, y)
})

test_that("the concentration index is right", {
  fake_un()
  x <- quiet(ct_hhi("AUS", year = 2023))
  expect_equal(x, data.frame(year = 2023L, hhi = 1554, concentration = "moderate", n_items = 211L, top_item = "China",
                             top_share_pct = 32.56, unspecified_pct = 17.86))
  x <- ct_hhi("AUS", year = 2023, by = "product")
  expect_equal(c(x$hhi, x$concentration), c("2095", "high"))
  # Shares in per cent, with the sum of their squares worked out by hand. The US guidelines
  # of 2023 call 1,000 to 1,800 moderate
  label <- function(share) {
    db <- un_db[un_db$reporterCode == 36 & un_db$cmdCode == "TOTAL" & un_db$flowCode == "X", ]
    db <- rbind(db[db$partnerCode == 0, ], utils::head(db[db$partnerCode != 0, ], length(share)))
    db$primaryValue <- c(100, share)
    fake_un(db)
    x <- quiet(ct_hhi("AUS", year = 2023))
    paste(x$hhi, x$concentration)
  }
  expect_equal(label(c(20, 20, 10, rep(1, 50))), "950 low")
  expect_equal(label(rep(10, 10)), "1000 moderate")
  expect_equal(label(c(40, 12, rep(2, 4), rep(1, 40))), "1800 moderate")
  expect_equal(label(c(40, 12, rep(2, 5), rep(1, 38))), "1802 high")
})

test_that("nothing reported gives a warning and the same columns", {
  fake_un()
  for (f in list(ct_top_products, ct_top_partners, ct_rca, ct_hhi)) {
    expect_warning(x <- quiet(f("AUS", year = 2020)), "Australia, exports: 2020")
    full <- quiet(f("AUS", year = 2023))
    expect_equal(nrow(x), 0)
    expect_equal(vapply(x, typeof, ""), vapply(full, typeof, ""))
  }
  # Years that are there come without the ones that are not
  expect_warning(x <- quiet(ct_hhi("AUS", year = 2022:2023)), "Australia, exports: 2022")
  expect_equal(x$year, 2023)
})
