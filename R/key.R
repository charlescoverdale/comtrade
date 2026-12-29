ct_get_key <- function() {
  key <- getOption("comtrade.key", default = Sys.getenv("COMTRADE_API_KEY"))
  if (!is.character(key) || length(key) != 1L || is.na(key) || !nzchar(trimws(key))) NULL else trimws(key)
}

#' Set your UN Comtrade key
#'
#' A key is optional. Without one the UN sends at most 500 rows for one year at a time,
#' and this package splits larger requests. With a free key from
#' \url{https://comtradedeveloper.un.org} the limits are 100,000 rows and 12 years, and
#' the UN allows 500 requests a day.
#'
#' The key lasts until you close R. To keep it, add the line `COMTRADE_API_KEY=your-key`
#' to your `.Renviron` file (`file.edit("~/.Renviron")` opens it) and restart R.
#'
#' @param key Your key, as text.
#' @param install If `TRUE`, also set the environment variable `COMTRADE_API_KEY`, for
#'   programs that you start from this session. It is not saved.
#' @return The key, invisibly.
#' @export
#' @examples
#' op <- options(comtrade.key = NULL)
#' ct_set_key("your-key")
#' options(op)
ct_set_key <- function(key, install = FALSE) {
  if (missing(key) || !is.character(key) || length(key) != 1L || is.na(key) || !nzchar(trimws(key))) {
    cli::cli_abort("{.arg key} must be your key, as text.")
  }
  ct_flag(install, "install")
  key <- trimws(key)
  options(comtrade.key = key)
  if (install) Sys.setenv(COMTRADE_API_KEY = key)
  cli::cli_inform(c(
    "Comtrade key set for this session.",
    i = "To keep it, add the line {.code COMTRADE_API_KEY=your-key} to {.file ~/.Renviron}."
  ))
  invisible(key)
}
