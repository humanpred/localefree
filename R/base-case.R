#' Base R's case functions without the locale
#'
#' `lf_toupper()`, `lf_tolower()` and `lf_casefold()` return what base R's
#' [toupper()], [tolower()] and [casefold()] return, for every input, with
#' the case changed by the mapping of [text_upper()] and [text_lower()]
#' instead of the session's locale.  Like base R, they turn anything that is
#' not character into text with [as.character()] first (a factor gives its
#' labels, a number its digits, `NULL` an empty character vector), and keep
#' the attributes of character input (names, dimensions, a class).
#'
#' The result is base R's for ASCII text in every locale.  Beyond ASCII the
#' mapping is Unicode's full one, the same on every machine, where base R uses
#' the C library's or its own one-character tables: `lf_toupper("\u00df")` is
#' `"SS"` (base R leaves the sharp s), `lf_tolower("\u0130")` is `"i"` with a
#' combining dot above, and a capital sigma at the end of a word lower-cases
#' to the final sigma.  Text that is not valid UTF-8, or is marked as bytes,
#' is an error of class `localefree_error_invalid_text`, where base R also
#' gives an error.
#'
#' @param x As for [toupper()].
#' @param upper As for [casefold()].
#' @returns A character vector, as base R returns it.
#' @family base replacements
#' @export
#' @examples
#' lf_toupper(c(a = "i", b = "stra\u00dfe"))
#' lf_tolower(factor("ABC"))
#' lf_casefold(1:3, upper = TRUE)
lf_toupper <- function(x) {
  if (!is.character(x)) {
    x <- as.character(x)
  }
  base_case_map(x, case_upper)
}

#' @rdname lf_toupper
#' @export
lf_tolower <- function(x) {
  if (!is.character(x)) {
    x <- as.character(x)
  }
  base_case_map(x, case_lower)
}

#' @rdname lf_toupper
#' @export
lf_casefold <- function(x, upper = FALSE) {
  if (upper) lf_toupper(x) else lf_tolower(x)
}

# The character vector `x` with `f()` applied to its text and its attributes
# kept, as base R's toupper() keeps them.
base_case_map <- function(x, f, call = rlang::caller_env()) {
  out <- case_map_text(x, f, call)
  attributes(out) <- attributes(x)
  out
}
