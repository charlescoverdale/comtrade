#' Convert between product classifications
#'
#' Finds the codes in one classification that match those in another: the
#' Harmonised System (HS), the Standard International Trade Classification (SITC,
#' Revision 4) and Broad Economic Categories (BEC, Revision 4).
#'
#' The links are the UN's own, between six-digit HS products, SITC and BEC. A
#' chapter often spans several groups, so there is a row for each, with the
#' number of six-digit products in it. That is a count of products and not of
#' trade, so use it to see how clean a match is and not to share out values.
#'
#' HS codes are from the 2022 edition. A six-digit code that only an earlier
#' edition had is found there.
#'
#' @param code Codes to convert, as text, at any level: `"27"`, `"2709"` or
#'   `"270900"`.
#' @param from,to `"HS"`, `"SITC"` or `"BEC"`.
#' @param digits Digits of the codes to return. By default 2 for HS, and 1 for
#'   SITC and BEC.
#' @return A data frame with columns `from_code`, `from_desc`, `to_code`,
#'   `to_desc` and `products`, the closest match first for each code.
#' @source United Nations Statistics Division, HS-SITC-BEC correlation table 2022,
#'   \url{https://unstats.un.org/unsd/econstats/classifications/econ}
#' @export
#' @examples
#' # Most of chapter 27, mineral fuels, is SITC section 3
#' ct_concordance("27", from = "HS", to = "SITC")
#'
#' # Crude oil, in full
#' ct_concordance("270900", from = "HS", to = "SITC", digits = 4)
#'
#' # The chapters in SITC section 7, machinery and transport
#' ct_concordance("7", from = "SITC", to = "HS")
ct_concordance <- function(code, from = "HS", to = "SITC", digits = NULL) {
  from <- ct_scheme(from, "from")
  to <- ct_scheme(to, "to")
  if (from == to) cli::cli_abort("{.arg from} and {.arg to} must be different.")
  if (!is.character(code) || length(code) == 0L || anyNA(code)) {
    cli::cli_abort(c("{.arg code} must be text, such as {.val 27} in quotes.",
                     i = "As a number, a code such as 01 loses its first zero."))
  }
  allowed <- switch(to, HS = c(2, 4, 6), SITC = 1:5, BEC = 1:3)
  if (is.null(digits)) digits <- allowed[1L]
  if (length(digits) != 1L || !digits %in% allowed) {
    cli::cli_abort("{.arg digits} must be one of {.val {allowed}} for {to}.")
  }

  names_from <- ct_scheme_names(from)
  names_to <- ct_scheme_names(to)
  out <- lapply(unique(trimws(code)), function(one) {
    hit <- links[startsWith(links[[tolower(from)]], one), ]
    if (from != "HS" || nchar(one) < 6L) {
      new <- hit$edition == "22"
      if (any(new)) hit <- hit[new, ]
    }
    if (nrow(hit) == 0L || !nzchar(one)) return(NULL)
    target <- substr(hit[[tolower(to)]], 1L, digits)
    n <- tapply(hit$hs, target, function(h) length(unique(h)))
    n <- c(n)[order(-n, names(n))]
    data.frame(from_code = one, from_desc = unname(names_from[one]),
               to_code = names(n), to_desc = unname(names_to[names(n)]),
               products = as.integer(n))
  })
  gone <- unique(trimws(code))[vapply(out, is.null, logical(1))]
  if (length(gone)) cli::cli_warn("There is no match for {.val {gone}} in {from}.")
  out <- do.call(rbind, out)
  if (is.null(out)) {
    out <- data.frame(from_code = character(), from_desc = character(), to_code = character(),
                      to_desc = character(), products = integer())
  }
  rownames(out) <- NULL
  out
}

ct_scheme <- function(x, arg) {
  x <- if (is.character(x) && length(x) == 1L) toupper(x) else NA
  if (!x %in% c("HS", "SITC", "BEC")) {
    cli::cli_abort("{.arg {arg}} must be {.val HS}, {.val SITC} or {.val BEC}.", call = NULL)
  }
  x
}

ct_scheme_names <- function(x) {
  tbl <- switch(x, HS = hs, SITC = sitc, BEC = bec)
  stats::setNames(tbl$description, tbl$code)
}
