#' Sort, order and rank text by its bytes
#'
#' The order of text by its UTF-8 bytes, which is the order of its Unicode
#' code points and is the same on every machine and in every locale: `"B"`
#' before `"a"`, `"10"` before `"9"`, and a letter with an accent after `"z"`.
#' Base R's [sort()], [order()] and [rank()] put text in the order of the
#' session's collation instead, which differs between Windows, Linux, macOS
#' and a C locale.
#'
#' * `text_sort()` returns `x` sorted, with its names and its class.
#' * `text_order()` returns the positions of the elements in order, as
#'   [order()] does, for one or more keys: text by its bytes, and a number, a
#'   logical value, a date or a factor's codes as base R orders them (none of
#'   which depends on the locale).
#' * `text_rank()` returns the ranks, as [rank()] does.
#' * `text_key()` returns an integer key with the order of `x`: equal strings
#'   have equal keys, and the keys compare as the strings do by their bytes.
#'   It is what [xtfrm()] returns for a sort key, so it can be handed to any
#'   function that orders numbers.  The keys of two calls are not comparable
#'   with each other.
#'
#' Ties keep their original order (the sort is stable), also when
#' `decreasing` is `TRUE`.  Text marked Latin-1, or in the session's native
#' encoding, is read as the characters it holds; text that is not valid UTF-8,
#' or is marked as bytes, is refused with an error of class
#' `localefree_error_invalid_text`, since it has no characters to order.
#'
#' @param x A character vector (or a [localefree()] vector).
#' @param ... For `text_order()`, one or more keys of the same length, the
#'   first ordering first: character vectors, or numeric, logical, date or
#'   factor vectors.
#' @param decreasing Whether to put the largest first: `TRUE` or `FALSE`, or for
#'   `text_order()` one value for each key.
#' @param na.last Where missing values go: `TRUE` last, `FALSE` first, `NA`
#'   removed.  `text_rank()` also takes `"keep"`, which gives a missing value
#'   the rank `NA`.
#' @param ties.method How tied strings are ranked, as for [rank()].
#' @returns `text_sort()`: `x` sorted.  `text_order()`: an integer vector of
#'   positions.  `text_rank()`: a numeric vector of ranks (integer for the
#'   methods that give whole ranks), with the names of `x`.  `text_key()`: an
#'   integer vector the length of `x`, `NA` where `x` is.  Anything that is not
#'   text where text is required is an error of class `localefree_error_type`,
#'   and a bad `decreasing` or `na.last` an error of class
#'   `localefree_error_argument`.
#' @family explicit functions
#' @export
#' @examples
#' x <- c("b", "B", "a", "10", "9", "\u00e9", "z", NA)
#' text_sort(x)
#' text_sort(x, decreasing = TRUE, na.last = TRUE)
#' text_order(c("b", "a", "b"), c(2, 1, 1))
#' text_rank(c("b", "a", "b"))
#' text_key(c("b", "a", "b", NA))
text_sort <- function(x, decreasing = FALSE, na.last = NA) {
  if (!is_text(x)) {
    abort_not_text(x, "x")
  }
  check_flag(decreasing, "decreasing")
  check_na_last(na.last)
  key <- text_key(x)
  if (length(key) == 0L) {
    return(x[0L])
  }
  x[order(key, decreasing = decreasing, na.last = na.last, method = "radix")]
}

#' @rdname text_sort
#' @export
text_order <- function(..., decreasing = FALSE, na.last = TRUE) {
  keys <- list(...)
  if (length(keys) == 0L) {
    lf_abort("`text_order()` needs at least one key.", class = "argument", argument = "...")
  }
  if (!is.logical(decreasing) || anyNA(decreasing) || !(length(decreasing) %in% c(1L, length(keys)))) {
    lf_abort(
      "`decreasing` must be TRUE or FALSE, or one of them for each key.",
      class = "argument",
      argument = "decreasing"
    )
  }
  check_na_last(na.last)
  keys <- lapply(seq_along(keys), order_key, keys = keys, call = rlang::current_env())
  lengths <- lengths(keys)
  if (any(lengths != lengths[1L])) {
    lf_abort(
      sprintf("The keys must have the same length, not %s.", paste(lengths, collapse = ", ")),
      class = "length",
      argument = "..."
    )
  }
  if (lengths[1L] == 0L) {
    return(integer())
  }
  do.call(order, c(keys, list(decreasing = decreasing, na.last = na.last, method = "radix")))
}

#' @rdname text_sort
#' @export
text_rank <- function(x, na.last = TRUE, ties.method = c("average", "first", "last", "random", "max", "min")) {
  if (!is_text(x)) {
    abort_not_text(x, "x")
  }
  check_na_last(na.last, keep = TRUE)
  ties.method <- rlang::arg_match(ties.method)
  key <- text_key(x)
  names(key) <- names(x)
  rank(key, na.last = na.last, ties.method = ties.method)
}

#' @rdname text_sort
#' @export
text_key <- function(x) {
  if (!is_text(x)) {
    abort_not_text(x, "x")
  }
  text <- utf8_text(x)
  byte_rank(text, byte_levels(text))
}

# Key `i` of `keys` as text_order() orders it: text as its byte rank, a factor
# as its codes, a number, a logical value or a date as its value.
order_key <- function(i, keys, call) {
  key <- keys[[i]]
  if (is_text(key)) {
    return(text_key(key))
  }
  if (is.factor(key)) {
    return(as.integer(key))
  }
  value <- unclass(key)
  if (is.atomic(value) && (is.numeric(value) || is.logical(value))) {
    return(as.vector(value))
  }
  lf_abort(
    sprintf(
      "Key %d must be a character, numeric, logical, date or factor vector, not %s.",
      i, describe_type(key)
    ),
    class = "type",
    argument = "...",
    call = call
  )
}
