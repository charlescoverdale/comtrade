# Saved replies. The file name is a hash of what was asked for.

ct_cache_dir <- function() {
  dir <- getOption("comtrade.cache_dir", default = tools::R_user_dir("comtrade", "cache"))
  if (!is.character(dir) || length(dir) != 1L || is.na(dir) || !nzchar(dir)) {
    cli::cli_abort("The option {.code comtrade.cache_dir} must be the path of one folder.", call = NULL)
  }
  dir
}

# The copy saved less than a day ago or, failing that, a new one from `get()`. If the
# UN cannot be reached, an older copy will do, with a warning that gives its date.
ct_cached <- function(kind, about, cache, what, get) {
  if (!cache) return(get())
  about <- paste(vapply(about, function(x) paste(x, collapse = ","), ""), collapse = "|")
  path <- file.path(ct_cache_dir(), paste0("comtrade-", kind, "-", cli::hash_md5(enc2utf8(about)), ".rds"))
  saved <- tryCatch(suppressWarnings(readRDS(path)), error = function(e) NULL)
  when <- file.mtime(path)
  if (!is.null(saved) && difftime(Sys.time(), when, units = "hours") < 24) return(saved)

  new <- tryCatch(get(), comtrade_unavailable = function(e) e)
  if (inherits(new, "error")) {
    if (is.null(saved)) rlang::cnd_signal(new)
    cli::cli_warn(c(
      "Could not get {what} from the UN. Using the copy saved on {format(when, '%Y-%m-%d')}, which may be out of date.",
      x = "{conditionMessage(new)}"
    ), call = NULL)
    return(saved)
  }
  # An empty reply is not saved, since it may be filled tomorrow
  if (nrow(new)) ct_cache_write(path, new)
  new
}

# Saved under another name and then moved into place, so that a stop part way leaves
# no broken file behind. If the folder cannot be written to, nothing is saved.
ct_cache_write <- function(path, data) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  part <- tempfile("comtrade-part-", dirname(path), ".rds")
  tryCatch({
    saveRDS(data, part)
    file.rename(part, path)
  }, error = function(e) NULL, warning = function(w) NULL)
  unlink(part)
}

#' Delete saved replies
#'
#' Deletes the replies from UN Comtrade that this package has saved.
#'
#' They are in `tools::R_user_dir("comtrade", "cache")`, or in the folder set with
#' `options(comtrade.cache_dir = "path")`. Only files that this package saved are
#' deleted. Anything else in the folder is left alone.
#'
#' @return `TRUE` if there was something to delete and `FALSE` if not, invisibly.
#' @export
#' @examples
#' op <- options(comtrade.cache_dir = file.path(tempdir(), "comtrade"))
#' ct_cache_clear()
#' options(op)
ct_cache_clear <- function() {
  # Files of versions up to 0.1.2 start with "endpoint="
  files <- list.files(ct_cache_dir(), "^(endpoint=.+|comtrade-(data|available|years|part)-[0-9a-f]+)\\.rds$", full.names = TRUE)
  files <- files[!dir.exists(files)]
  gone <- file.remove(files)
  if (!all(gone)) cli::cli_warn("Could not delete {sum(!gone)} file{?s} in {.path {ct_cache_dir()}}.")
  cli::cli_inform(if (any(gone)) "Deleted {sum(gone)} saved repl{?y/ies}." else "There are no saved replies.")
  invisible(any(gone))
}
