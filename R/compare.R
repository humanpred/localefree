#' Compare text by its bytes
#'
#' `<`, `<=`, `>` and `>=` for text, by the order of its UTF-8 bytes, which is
#' the same on every machine: `text_lt("B", "a")` is `TRUE` everywhere, where
#' `"B" < "a"` follows the session's collation.  Both arguments must be text;
#' they are recycled as base R recycles them (with its warning when the longer
#' length is not a multiple of the shorter), and the result has the names,
#' dimensions and dimension names base R gives it.  A missing value compares as
#' `NA`.
#'
#' @param x,y Character vectors (or [localefree()] vectors).
#' @returns A logical vector.  Anything that is not text is an error of class
#'   `localefree_error_type`; text that is not valid UTF-8, or is marked as
#'   bytes, an error of class `localefree_error_invalid_text`.
#' @family explicit functions
#' @export
#' @examples
#' text_lt("B", "a")
#' text_gt(c(a = "\u00e9", b = "e"), "z")
#' text_le(c("a", "b", NA), "b")
text_lt <- function(x, y) {
  text_relop(`<`, x, y)
}

#' @rdname text_lt
#' @export
text_le <- function(x, y) {
  text_relop(`<=`, x, y)
}

#' @rdname text_lt
#' @export
text_gt <- function(x, y) {
  text_relop(`>`, x, y)
}

#' @rdname text_lt
#' @export
text_ge <- function(x, y) {
  text_relop(`>=`, x, y)
}

text_relop <- function(op, x, y, call = rlang::caller_env()) {
  if (!is_text(x)) {
    abort_not_text(x, "x", call = call)
  }
  if (!is_text(y)) {
    abort_not_text(y, "y", call = call)
  }
  ranked <- joint_ranks(list(x, y), c("x", "y"), call = call)
  op(ranked$ranks[[1L]], ranked$ranks[[2L]])
}

# The values of the vectors in `values` (text, or anything as.vector() turns
# into text) as their ranks in the byte order of all of them together, each an
# integer vector with the attributes of the vector it replaces (but its class,
# unless `keep_class` is TRUE): comparing the ranks is comparing the text.
# `levels` maps a rank back to its text.
joint_ranks <- function(values, args, keep_class = FALSE, call = rlang::caller_env()) {
  text <- lapply(seq_along(values), joint_text, values = values, args = args, call = call)
  levels <- byte_levels(unlist(text, use.names = FALSE))
  ranks <- lapply(
    seq_along(values), joint_rank_one,
    values = values, text = text, levels = levels, keep_class = keep_class
  )
  list(ranks = ranks, levels = levels)
}

joint_text <- function(i, values, args, call) {
  utf8_text(values[[i]], arg = args[[i]], call = call)
}

joint_rank_one <- function(i, values, text, levels, keep_class) {
  if (is.null(values[[i]])) {
    return(NULL)
  }
  rank <- byte_rank(text[[i]], levels)
  if (keep_class) {
    attributes(rank) <- attributes(values[[i]])
    return(rank)
  }
  carry_attributes(rank, values[[i]])
}

# `value` with the attributes of `from`, but its class.
carry_attributes <- function(value, from) {
  kept <- attributes(from)
  kept$class <- NULL
  attributes(value) <- kept
  value
}

#' The smallest, largest, middle and range of text by its bytes
#'
#' [min()], [max()], [range()], [pmin()], [pmax()] and [median()] for text,
#' by the order of its UTF-8 bytes, which is the same on every machine.
#'
#' * `text_min()`, `text_max()` and `text_range()` take one or more character
#'   vectors and return the smallest, the largest, or both, without names.
#'   A missing value gives `NA` unless `na.rm` is `TRUE`.
#' * `text_pmin()` and `text_pmax()` work element by element, recycling as
#'   [pmin()] does, and keep the attributes (names, dimensions) of the first
#'   argument.  With `na.rm = TRUE` a missing value is ignored where the other
#'   arguments have a value.
#' * `text_median()` returns the middle value of the sorted text.  When the
#'   number of values is even there are two middle values and no single text
#'   between them, so `even` says which to return; by default it is an error
#'   (base R's [median()] returns `NA` with a warning).
#'
#' There is no value of nothing: `text_min()`, `text_max()`, `text_range()` and
#' `text_median()` with no value left (after `na.rm`) are an error of class
#' `localefree_error_empty`, where base R warns and returns `NA`.
#'
#' @param ... Character vectors (or [localefree()] vectors).
#' @param x A character vector.
#' @param na.rm Whether to drop missing values: `TRUE` or `FALSE`.
#' @param even For an even number of values, `"error"`, the `"lower"` middle
#'   value or the `"upper"` one.
#' @returns Text: one value for `text_min()`, `text_max()` and `text_median()`,
#'   two for `text_range()`, and the recycled length for `text_pmin()` and
#'   `text_pmax()`.  The result is a [localefree()] vector when an argument is
#'   one (for `text_pmin()` and `text_pmax()`, the first).  Anything that is not text is an error of class
#'   `localefree_error_type`.
#' @family explicit functions
#' @export
#' @examples
#' text_min(c("b", "B", "a"))
#' text_max(c("b", "B", "a"), "\u00e9")
#' text_range(c("b", NA, "a"), na.rm = TRUE)
#' text_pmax(c(x = "a", y = "z"), c("b", "B"))
#' text_median(c("c", "a", "b"))
#' text_median(c("d", "c", "a", "b"), even = "lower")
text_min <- function(..., na.rm = FALSE) {
  text_extreme(list(...), na.rm, last = FALSE, fn = "text_min")
}

#' @rdname text_min
#' @export
text_max <- function(..., na.rm = FALSE) {
  text_extreme(list(...), na.rm, last = TRUE, fn = "text_max")
}

#' @rdname text_min
#' @export
text_range <- function(..., na.rm = FALSE) {
  args <- list(...)
  c(
    text_extreme(args, na.rm, last = FALSE, fn = "text_range"),
    text_extreme(args, na.rm, last = TRUE, fn = "text_range")
  )
}

#' @rdname text_min
#' @export
text_pmin <- function(..., na.rm = FALSE) {
  text_parallel(pmin, list(...), na.rm)
}

#' @rdname text_min
#' @export
text_pmax <- function(..., na.rm = FALSE) {
  text_parallel(pmax, list(...), na.rm)
}

#' @rdname text_min
#' @export
text_median <- function(x, na.rm = FALSE, even = c("error", "lower", "upper")) {
  if (!is_text(x)) {
    abort_not_text(x, "x")
  }
  check_flag(na.rm, "na.rm")
  even <- rlang::arg_match(even)
  text <- utf8_text(x)
  if (!na.rm && anyNA(text)) {
    return(like_inputs(NA_character_, list(x)))
  }
  text <- text[!is.na(text)]
  n <- length(text)
  if (n == 0L) {
    abort_empty("text_median")
  }
  sorted <- text[order(text, method = "radix")]
  if (n %% 2L == 1L) {
    return(like_inputs(sorted[(n + 1L) %/% 2L], list(x)))
  }
  if (even == "error") {
    lf_abort(
      c(
        "An even number of values has two middle values and no text between them.",
        i = 'Choose one with `even = "lower"` or `even = "upper"`.'
      ),
      class = "even"
    )
  }
  like_inputs(sorted[n %/% 2L + (even == "upper")], list(x))
}

# The arguments of text_min() and its siblings, each checked to be text.
text_args <- function(args, call) {
  names <- paste0("..", seq_along(args))
  for (i in seq_along(args)) {
    if (!is_text(args[[i]])) {
      abort_not_text(args[[i]], names[i], call = call)
    }
  }
  names
}

text_extreme <- function(args, na.rm, last, fn, call = rlang::caller_env()) {
  check_flag(na.rm, "na.rm", call = call)
  names <- text_args(args, call)
  text <- as.character(unlist(lapply(seq_along(args), utf8_arg, args = args, names = names, call = call)))
  if (!na.rm && anyNA(text)) {
    return(like_inputs(NA_character_, args))
  }
  levels <- byte_levels(text)
  if (length(levels) == 0L) {
    abort_empty(fn, call = call)
  }
  like_inputs(levels[if (last) length(levels) else 1L], args)
}

utf8_arg <- function(i, args, names, call) {
  utf8_text(args[[i]], arg = names[i], call = call)
}

text_parallel <- function(fun, args, na.rm, call = rlang::caller_env()) {
  check_flag(na.rm, "na.rm", call = call)
  if (length(args) == 0L) {
    lf_abort("At least one argument is needed.", class = "argument", argument = "...", call = call)
  }
  names <- text_args(args, call)
  ranked <- joint_ranks(args, names, call = call)
  ranks <- do.call(fun, c(ranked$ranks, list(na.rm = na.rm)))
  like_inputs(text_from_ranks(ranks, ranked$levels), args[1L])
}

# The text of the ranks `ranks` (from joint_ranks()), with their attributes.
text_from_ranks <- function(ranks, levels) {
  text <- levels[as.vector(ranks)]
  attributes(text) <- attributes(ranks)
  text
}

abort_empty <- function(fn, call = rlang::caller_env()) {
  lf_abort(
    sprintf("`%s()` has no value to return: there is no text that is not missing.", fn),
    class = "empty",
    call = call
  )
}
