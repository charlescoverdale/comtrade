#' Set the Comtrade API Key
#'
#' Store your UN Comtrade API key for the current session. The key is saved
#' as an R option and optionally as an environment variable for persistence.
#'
#' Get a free API key at \url{https://comtradedeveloper.un.org/}. The free
#' tier allows 500 calls per day and up to 100,000 records per call.
#'
#' @param key Character. Your Comtrade API subscription key.
#' @param install Logical. If `TRUE`, also sets the `COMTRADE_API_KEY`
#'   environment variable via [Sys.setenv()], which persists for the
#'   current R session. For permanent storage, add
#'   `COMTRADE_API_KEY=your-key` to your `.Renviron` file. Default `FALSE`.
#'
#' @return Invisibly returns the key.
#'
#' @export
#'
#' @examples
#' \donttest{
#' ct_set_key("your-subscription-key-here")
#' }
ct_set_key <- function(key, install = FALSE) {
  if (!is.character(key) || nchar(key) == 0L) {
    cli::cli_abort("{.arg key} must be a non-empty string.")
  }
  options(comtrade.key = key)
  if (install) {
    Sys.setenv(COMTRADE_API_KEY = key)
    cli::cli_inform(c(
      "Comtrade API key set for this session.",
      "i" = "To make permanent, add {.code COMTRADE_API_KEY={key}} to {.file ~/.Renviron}."
    ))
  } else {
    cli::cli_inform("Comtrade API key set for this session.")
  }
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
  pattern <- "^endpoint=.+\\.rds$"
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
