# Expected values are from the UN's file, "HS-SITC-BEC Correlations_2022".

best <- function(...) {
  x <- suppressWarnings(ct_concordance(...))
  x$to_code[!duplicated(x$from_code)]
}

test_that("chapters go to the UN's SITC section and BEC category", {
  # All eight were wrong until 0.1.2.
  expect_equal(best(c("05", "37", "40", "41", "46", "67", "93", "97"), "HS", "SITC"), c("2", "8", "6", "6", "8", "8", "8", "8"))
  # In BEC, 5 is transport equipment and 6 consumption goods. The old table used 5 for consumer goods.
  expect_equal(best(c("61", "64", "87", "88"), "HS", "BEC"), c("6", "6", "5", "5"))
  x <- ct_concordance("40", "HS", "SITC")
  expect_equal(x$products[x$to_code == "6"], 56L)
})

test_that("every level works in every direction", {
  expect_equal(best("270900", "HS", "SITC", digits = 4), "3330")
  expect_equal(best("270900", "HS", "BEC", digits = 2), "31")
  expect_true("27" %in% ct_concordance("3", "SITC", "HS")$to_code)
  expect_true("270900" %in% ct_concordance("333", "SITC", "HS", digits = 6)$to_code)
  expect_true(all(substr(ct_concordance("5", "BEC", "HS", digits = 4)$to_code, 1, 2) != "01"))
  x <- ct_concordance(c("87", "01"), "HS", "SITC")
  expect_equal(unique(x$from_code), c("87", "01"))
  expect_false(anyNA(x$from_desc) || anyNA(x$to_desc))
})

test_that("a six-digit code from an older edition is found", {
  old <- links$hs[links$edition == "92"][1L]
  expect_false(old %in% links$hs[links$edition == "22"])
  expect_gt(nrow(ct_concordance(old, "HS", "SITC")), 0L)
})

test_that("codes with no match are named", {
  expect_warning(x <- ct_concordance(c("27", "77"), "HS", "SITC"), "\"77\"")
  expect_equal(unique(x$from_code), "27")
  expect_warning(x <- ct_concordance("77", "HS", "SITC"))
  expect_named(x, c("from_code", "from_desc", "to_code", "to_desc", "products"))
  expect_equal(nrow(x), 0L)
  expect_error(ct_concordance(1), "must be text")
  expect_error(ct_concordance("01", "HS", "HS"), "different")
  expect_error(ct_concordance("01", "HS", "NACE"), "must be")
  expect_error(ct_concordance("01", "HS", "SITC", digits = 6), "digits")
})
