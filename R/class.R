#' Text whose order does not depend on the locale
#'
#' A `localefree` vector is a character vector that sorts, orders, ranks and
#' compares by its UTF-8 bytes wherever R dispatches on its class: [sort()],
#' [order()], [rank()], [xtfrm()], `<`, `<=`, `>`, `>=`, [min()], [max()],
#' [range()], [median()], [pmin()] and [pmax()] (through `<`), and
#' `dplyr::arrange()` and the other vctrs-based orderings.  The methods call
#' the package's functions in their strict mode ([lf_sort()], [lf_lt()],
#' [lf_max()], [lf_median()] and so on), so the class and the functions cannot
#' disagree, and they are strict as those are: `max()` of nothing and
#' `median()` of an even number of values are errors.  For base R's behavior
#' on a `localefree` vector, call the function with `strict = FALSE`, as in
#' `lf_max(x, strict = FALSE)`.
#' Its text is stored as UTF-8, checked when the vector is made.
#'
#' Comparison is by bytes, with no Unicode normalization: `"e\u0301"` (an e
#' and a combining acute accent) and `"\u00e9"` (the precomposed letter) look
#' alike but are different text, and `localefree("e\u0301") < "\u00e9"` is
#' `TRUE`.  Normalize first with [stringi::stri_trans_nfc()] where that matters.
#' A logical `NA` compared with a `localefree` vector is missing text, as `==`
#' already treats it: `x < NA` is `NA` element by element.
#'
#' Two places where the class has no say:
#'
#' * [min()], [max()] and [range()] dispatch on their first argument only, so
#'   `max("a", x)`, with plain text first, follows the session's collation
#'   and returns plain text; put the `localefree` vector first, or use
#'   [lf_max()].  [pmin()], [pmax()] and the comparisons work with plain text
#'   on either side.
#' * A function that sorts with its own named locale gives that locale's order
#'   whatever the class: `stringr::str_sort(x)` returns a `localefree` vector
#'   in the order of ICU's "en" locale, not in byte order.
#'
#' `dplyr::arrange()` already orders plain text in the C locale (unless the
#' option `dplyr.legacy_locale` is set), so for it the class changes nothing;
#' `vctrs::vec_sort()` on plain text follows the session's collation, and on a
#' `localefree` vector the byte order.
#'
#' The class is built with vctrs on a character vector, so `is.character()` is
#' `TRUE` for it and most functions for text accept it.  It combines with plain
#' character vectors in either order into a `localefree` vector under vctrs'
#' rules (`vctrs::vec_c()`, `dplyr::if_else()`, `dplyr::bind_rows()`, and `c()`
#' when the `localefree` vector comes first).  Base R's `c()` dispatches on its
#' first argument only, so `c("z", x)` is a plain character vector; write
#' `c(x, "z")` or `vctrs::vec_c("z", x)`.  It does not combine with numbers,
#' logical values or factors (an error, as vctrs gives for incompatible
#' types); convert them to text first.  Arithmetic is an error.
#'
#' @section Where the class cannot help:
#' A class changes only what dispatches on it.  The table below is measured by
#' the package's tests on the class itself, so it cannot drift from what the
#' class does.  "keeps the byte order" means the result follows the byte order
#' (and is still a `localefree` vector where it is text); "drops the class"
#' means the result is a plain character vector (or a factor) whose later
#' sorting follows the session's collation again; "ignores the class" means
#' the function does not dispatch on class and gives what it gives for plain
#' text, which follows the session's locale or collation, or the function's
#' own locale.
#' For these, use the package's functions ([lf_toupper()], [lf_sort()] and the
#' rest).
#'
#' `r limits_markdown()`
#'
#' @param x For `localefree()`, a character vector.  For `as_localefree()`, a
#'   character vector, a factor (its labels) or a `localefree` vector.  For
#'   `is_localefree()`, anything.
#' @returns `localefree()` and `as_localefree()`: a `localefree` vector, with
#'   the names of `x`.  A logical vector holding nothing but `NA`, or empty, is
#'   missing or empty text (see the section "What text is" of [lf_sort()]).
#'   Anything else that is not text is an error of class
#'   `localefree_error_type`, and text that is not valid UTF-8, or is marked as
#'   bytes, an error of class `localefree_error_invalid_text`.
#'   `is_localefree()`: `TRUE` or `FALSE`.
#' @seealso [localefree_limits()] for the table above as a data frame.
#' @family localefree class
#' @export
#' @examples
#' x <- localefree(c("b", "B", "a", "\u00e9", "z"))
#' x
#' sort(x)
#' x < "a"
#' max(x)
#' order(x)
#'
#' # Combining with plain text.
#' c(x, "Z")
#' vctrs::vec_c("Z", x)
#'
#' # In a data frame.
#' d <- data.frame(id = 1:3, name = localefree(c("b", "B", "a")))
#' d[order(d$name), ]
localefree <- function(x = character()) {
  x <- missing_as_text(x)
  if (!is.character(x)) {
    abort_not_text(x, "x")
  }
  new_localefree(x)
}

#' @rdname localefree
#' @export
as_localefree <- function(x) {
  if (is_localefree(x)) {
    return(x)
  }
  if (is.factor(x)) {
    text <- as.character(x)
    names(text) <- names(x)
    return(new_localefree(text))
  }
  x <- missing_as_text(x)
  if (!is.character(x)) {
    abort_not_text(x, "x", extra = c(i = "Convert numbers and logical values to text first, with `as.character()`."))
  }
  new_localefree(x)
}

#' @rdname localefree
#' @export
is_localefree <- function(x) {
  inherits(x, "localefree")
}

# A localefree vector of the text `x` (a character vector), its names kept.
new_localefree <- function(x, call = rlang::caller_env()) {
  text <- utf8_text(x, call = call)
  names(text) <- names(x)
  vctrs::new_vctr(text, class = "localefree", inherit_base_type = TRUE)
}

# The text of a localefree vector as a plain character vector, names kept.
localefree_data <- function(x) {
  vctrs::vec_data(x)
}

#' @exportS3Method vctrs::vec_ptype_abbr
vec_ptype_abbr.localefree <- function(x, ...) {
  "lfree"
}

#' @exportS3Method vctrs::vec_ptype2 localefree.localefree
vec_ptype2.localefree.localefree <- function(x, y, ...) {
  new_localefree(character())
}

#' @exportS3Method vctrs::vec_ptype2 localefree.character
vec_ptype2.localefree.character <- function(x, y, ...) {
  new_localefree(character())
}

#' @exportS3Method vctrs::vec_ptype2 character.localefree
vec_ptype2.character.localefree <- function(x, y, ...) {
  new_localefree(character())
}

#' @exportS3Method vctrs::vec_cast localefree.localefree
vec_cast.localefree.localefree <- function(x, to, ...) {
  x
}

#' @exportS3Method vctrs::vec_cast localefree.character
vec_cast.localefree.character <- function(x, to, ...) {
  new_localefree(x)
}

#' @exportS3Method vctrs::vec_cast character.localefree
vec_cast.character.localefree <- function(x, to, ...) {
  localefree_data(x)
}

# vctrs compares character proxies by their bytes (vec_compare("B", "a") is
# -1 in every locale), so the text itself is the comparison proxy; its order
# proxy is the integer key, since vctrs orders a character proxy with base R's
# order(), which follows the collation.
#' @exportS3Method vctrs::vec_proxy_compare
vec_proxy_compare.localefree <- function(x, ...) {
  unname(localefree_data(x))
}

#' @exportS3Method vctrs::vec_proxy_order
vec_proxy_order.localefree <- function(x, ...) {
  byte_key(localefree_data(x))
}

# As base R's as.character() drops every attribute, names included.
#' @export
as.character.localefree <- function(x, ...) {
  unname(localefree_data(x))
}

#' @export
xtfrm.localefree <- function(x) {
  byte_key(localefree_data(x))
}

#' @export
Ops.localefree <- function(e1, e2) {
  op <- switch(.Generic, `<` = lf_lt, `<=` = lf_le, `>` = lf_gt, `>=` = lf_ge, NULL)
  if (is.null(op) || missing(e2)) {
    return(NextMethod())
  }
  op(e1, e2)
}

#' @export
Summary.localefree <- function(..., na.rm = FALSE) {
  fun <- switch(.Generic, min = lf_min, max = lf_max, range = lf_range, NULL)
  if (is.null(fun)) {
    return(NextMethod())
  }
  args <- list(...)
  # range() passes its `finite` here; for text, as in range.default(), it
  # means dropping missing values.
  if (.Generic == "range" && "finite" %in% names(args)) {
    na.rm <- na.rm || isTRUE(args$finite)
    args$finite <- NULL
  }
  do.call(fun, c(args, list(na.rm = na.rm)))
}

#' @export
summary.localefree <- function(object, ...) {
  summary(localefree_data(object), ...)
}

#' @exportS3Method stats::median
median.localefree <- function(x, na.rm = FALSE, ...) {
  lf_median(x, na.rm = na.rm, ...)
}

# `value` as a localefree vector when any of `inputs` is one.
like_inputs <- function(value, inputs) {
  if (any(vapply(inputs, is_localefree, logical(1L)))) new_localefree(value) else value
}
