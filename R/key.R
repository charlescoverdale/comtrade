#' Set your UN Comtrade key
#'
#' A key is optional. Without one the UN sends at most 500 rows for one year at a
#' time, and the package splits larger requests. With a free key from
#' \url{https://comtradedeveloper.un.org/} the limits are 100,000 rows and 12
#' years.
#'
#' The key lasts for the session. To keep it, add the line
#' `COMTRADE_API_KEY=your-key` to your `.Renviron` file (`file.edit("~/.Renviron")`
#' opens it) and restart R.
#'
#' @param key Your key, as text.
#' @param install If `TRUE`, also set the environment variable `COMTRADE_API_KEY`,
#'   for programs that you start from this session. It is not saved.
#' @return The key, invisibly.
#' @export
#' @examples
#' op <- options(comtrade.key = NULL)
#' ct_set_key("your-key")
#' options(op)
ct_set_key <- function(key, install = FALSE) {
  if (!is.character(key) || length(key) != 1L || is.na(key) || !nzchar(trimws(key))) {
    cli::cli_abort("{.arg key} must be a non-empty string.")
  }
  key <- trimws(key)
  options(comtrade.key = key)
  if (isTRUE(install)) Sys.setenv(COMTRADE_API_KEY = key)
  cli::cli_inform(c(
    "Comtrade key set for this session.",
    i = "To keep it, add the line {.code COMTRADE_API_KEY=your-key} to {.file ~/.Renviron}."
  ))
  invisible(key)
}

# The files in the cache folder that this package wrote. The default folder
# is the package's own. A folder set with options(comtrade.cache_dir = ) may
# also hold the user's work, so there only files with the names this package
# gives them count.
.ct_cache_files <- function(dir) {
  files <- list.files(dir, full.names = TRUE)
  own <- tools::R_user_dir("comtrade", "cache")
  if (normalizePath(dir, mustWork = FALSE) == normalizePath(own, mustWork = FALSE)) {
    return(files)
  }
  pattern <- "^(endpoint=.+|comtrade-(data|available)-[0-9a-f]{32})\\.rds$"  # the first is from versions to 0.1.2
  files[grepl(pattern, basename(files)) & !dir.exists(files)]
}

# How many other files and folders are in the cache folder.
.ct_cache_others <- function(dir) {
  length(setdiff(list.files(dir), basename(.ct_cache_files(dir))))
}

#' Clear the Comtrade Cache
#'
#' Remove all cached Comtrade API responses from the local cache directory.
#'
#' In a folder set with `options(comtrade.cache_dir = )`, only files that
#' comtrade downloaded are deleted. Anything else there is left alone.
#'
#' @return Invisibly returns `TRUE` if the cache was cleared, `FALSE` if
#'   no cache directory existed.
#'
#' @export
#'
#' @examples
#' \donttest{
#' op <- options(comtrade.cache_dir = file.path(tempdir(), "comtrade"))
#' ct_cache_clear()
#' options(op)
#' }
ct_cache_clear <- function() {
  dir <- ct_cache_dir()
  if (!dir.exists(dir)) {
    cli::cli_inform("No cache directory found.")
    return(invisible(FALSE))
  }
  files <- .ct_cache_files(dir)
  others <- .ct_cache_others(dir)
  if (length(files) == 0L) {
    cli::cli_inform("Cache directory is already empty.")
    return(invisible(FALSE))
  }
  file.remove(files)
  cli::cli_inform("Cleared {length(files)} cached file{?s}.")
  if (others > 0L) {
    cli::cli_inform("Left {others} other file{?s} or folder{?s} there alone.")
  }
  invisible(TRUE)
}
