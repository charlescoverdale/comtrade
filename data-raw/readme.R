# The README's examples need the UN's service, so they are run here by hand and the
# results are committed. After changing README.Rmd, or for new data, run from the
# package root (it takes a few minutes without a key):
#
#   Rscript data-raw/readme.R
#
# Then read the results: text about the numbers may need changing too.

pkgload::load_all(".", quiet = TRUE, helpers = FALSE)
options(httr2_progress = FALSE)
if (is.null(getOption("comtrade.cache_dir"))) options(comtrade.cache_dir = tempfile("ct_"))
knitr::knit("README.Rmd", "README.md", quiet = TRUE, envir = new.env(parent = globalenv()))

# Hidden chunks leave empty lines behind
x <- paste(readLines("README.md"), collapse = "\n")
x <- gsub("\n{3,}", "\n\n", gsub("``` r\n", "```r\n", x, fixed = TRUE))
writeLines(x, "README.md")
