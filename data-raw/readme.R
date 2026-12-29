# The README's examples need the UN's service, so they are run here by hand and the
# results are committed. After changing README.Rmd, or for new data, run from the
# package root (it takes a few minutes without a key):
#
#   Rscript data-raw/readme.R
#
# Then read the results: text about the numbers may need changing too. If any chunk
# fails, the script stops and README.md stays as it was. The charts are kept too.

pkgload::load_all(".", quiet = TRUE, helpers = FALSE)
options(httr2_progress = FALSE)
if (is.null(getOption("comtrade.cache_dir"))) options(comtrade.cache_dir = tempfile("ct_"))

figures <- list.files("man/figures", "^README-", full.names = TRUE)
kept <- tempfile("figures_")
dir.create(kept)
file.copy(figures, kept, copy.date = TRUE)
new <- tempfile("README_", fileext = ".md")
knitr::opts_chunk$set(error = FALSE)
tryCatch(
  knitr::knit("README.Rmd", new, quiet = TRUE, envir = new.env(parent = globalenv())),
  error = function(e) {
    file.copy(file.path(kept, basename(figures)), "man/figures", overwrite = TRUE, copy.date = TRUE)
    stop("README.md was not changed. ", conditionMessage(e), call. = FALSE)
  }
)

# Hidden chunks leave empty lines behind
x <- paste(readLines(new), collapse = "\n")
x <- gsub("\n{3,}", "\n\n", gsub("``` r\n", "```r\n", x, fixed = TRUE))
writeLines(x, "README.md")
