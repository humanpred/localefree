#' Compare text by its bytes
#'
#' `<`, `<=`, `>` and `>=` for text, by the order of its UTF-8 bytes, which is
#' the same on every machine: `lf_lt("B", "a")` is `TRUE` everywhere, where
#' `"B" < "a"` follows the session's collation.  Both modes replace each side
#' by the rank of its text in the byte order of both sides together, keeping
#' its attributes, and call base R's own operator on the ranks, so recycling
#' (with its warning when the longer length is not a multiple of the shorter),
#' names, dimensions and dimension names are base R's.  A missing value
#' compares as `NA`.
#'
#' @section Strict mode (`strict = TRUE`, the default):
#' Both arguments must be text (character vectors or [localefree()] vectors);
#' a logical vector of nothing but `NA` (such as a bare `NA`) is read as
#' missing text, as `==` reads it.  Anything else is an error of class
#' `localefree_error_type`, and a missing second argument one of class
#' `localefree_error_argument`.
#'
#' @section Base mode (`strict = FALSE`):
#' What base R's operator returns, for every input, except that text is
#' compared by its bytes, as base R compares it with the collation `"C"`.  As
#' in base R, a number, a logical, complex or raw value on the other side of
#' text is turned into text first (`lf_lt(10, "9", strict = FALSE)` is `TRUE`,
#' as `10 < "9"` is), and so is a list, element by element as
#' [as.character()] turns it.  Numbers, factors, dates and every object with
#' its own `Ops` or operator method take base R's own path at once; a
#' character vector with a class that has no such method is compared as text.
#' A data frame's own `Ops` method compares each column with base R's
#' operator, so a data frame compared with text still follows the collation.
#'
#' In both modes text is read as the section "What text is" of [lf_sort()]
#' describes; text that fails is an error of class
#' `localefree_error_invalid_text`.
#'
#' @param e1,e2 Character vectors (any vectors with `strict = FALSE`).
#' @param ... Nothing: an argument here is an error, so that `strict` is given
#'   only by its full name.
#' @inheritParams lf_sort
#' @returns A logical vector, with the attributes base R gives it.
#' @family locale-free functions
#' @export
#' @examples
#' lf_lt("B", "a")
#' lf_gt(c(a = "\u00e9", b = "e"), "z")
#' lf_le(c("a", "b", NA), "b")
#' lf_lt(10, "9", strict = FALSE)
lf_lt <- function(e1, e2, ..., strict = TRUE) {
  check_no_dots(list(...), "lf_lt")
  relop(`<`, "<", e1, e2, strict)
}

#' @rdname lf_lt
#' @export
lf_le <- function(e1, e2, ..., strict = TRUE) {
  check_no_dots(list(...), "lf_le")
  relop(`<=`, "<=", e1, e2, strict)
}

#' @rdname lf_lt
#' @export
lf_gt <- function(e1, e2, ..., strict = TRUE) {
  check_no_dots(list(...), "lf_gt")
  relop(`>`, ">", e1, e2, strict)
}

#' @rdname lf_lt
#' @export
lf_ge <- function(e1, e2, ..., strict = TRUE) {
  check_no_dots(list(...), "lf_ge")
  relop(`>=`, ">=", e1, e2, strict)
}

# The atomic types base R turns into text to compare them with text.
relop_types <- c("logical", "integer", "double", "complex", "character", "raw")

relop <- function(op, name, e1, e2, strict, call = rlang::caller_env()) {
  check_flag(strict, "strict", call = call)
  if (missing(e2)) {
    if (strict) {
      lf_abort("A comparison needs two arguments, `e1` and `e2`.", class = "argument", argument = "e2", call = call)
    }
    return(op(e1))
  }
  if (strict) {
    e1 <- missing_as_text(e1)
    e2 <- missing_as_text(e2)
    if (!is_text(e1)) {
      abort_not_text(e1, "e1", call = call)
    }
    if (!is_text(e2)) {
      abort_not_text(e2, "e2", call = call)
    }
  } else if (!(is.character(e1) || is.character(e2)) || !relop_operand(e1, name) || !relop_operand(e2, name)) {
    return(op(e1, e2))
  }
  # A strict call compares the text of a localefree vector without its class,
  # whose `<` method would call back here; a base call keeps the class of an
  # object without methods, so base R gives the result its attributes.
  ranked <- joint_ranks(list(e1, e2), c("e1", "e2"), keep_class = !strict, call = call)
  op(ranked$ranks[[1L]], ranked$ranks[[2L]])
}

# A logical vector of nothing but NA (a bare `NA` most often) as missing text
# with the same attributes, as `==` on text already reads it; anything else as
# it is.
missing_as_text <- function(x) {
  if (!is.logical(x) || is.object(x) || !all(is.na(x))) {
    return(x)
  }
  out <- rep(NA_character_, length(x))
  attributes(out) <- attributes(x)
  out
}

# Whether `x` is a plain operand of a comparison with text: an atomic vector
# or a list (whose elements base R turns into text as as.character() does),
# with no method of its own for it.
relop_operand <- function(x, name) {
  !is.null(x) && (typeof(x) %in% relop_types || is.list(x)) && !has_method(x, c("Ops", name))
}

#' The smallest, largest, middle and range of text by its bytes
#'
#' [min()], [max()], [range()], [pmin()], [pmax()] and [median()] for text,
#' by the order of its UTF-8 bytes, which is the same on every machine.
#'
#' @section Strict mode (`strict = TRUE`, the default):
#' Every argument must be text (character vectors or [localefree()] vectors);
#' anything else is an error of class `localefree_error_type`.
#'
#' * `lf_min()`, `lf_max()` and `lf_range()` return the smallest, the largest,
#'   or both, without names.  A missing value gives `NA` unless `na.rm` is
#'   `TRUE`.  There is no value of nothing: no value left is an error of class
#'   `localefree_error_empty`, where base R warns and returns `NA`.
#'   `lf_range()` refuses `finite`.
#' * `lf_pmin()` and `lf_pmax()` work element by element, recycling as
#'   [pmin()] does, and keep the attributes of the first argument.
#' * `lf_median()` returns the middle value of the sorted text.  When the
#'   number of values is even there are two middle values and no text between
#'   them, so `even` says which to return; by default it is an error of class
#'   `localefree_error_even` (base R returns `NA` with a warning).  No value
#'   left is an error of class `localefree_error_empty`.  It takes no other
#'   argument.
#'
#' The result is a [localefree()] vector when an argument is one (for
#' `lf_pmin()` and `lf_pmax()`, the first).
#'
#' @section Base mode (`strict = FALSE`):
#' What base R's function returns, for every input, with the same recycling,
#' names, dimensions, warnings and errors, except that text is ordered by its
#' bytes, as base R orders it with the collation `"C"`.  When an argument is
#' text, base R turns the others into text: `lf_min()` and `lf_max()` reduce
#' each argument that is not text to its own extreme first and turn that into
#' text (a logical value through its integer, so `TRUE` is `"1"`), and
#' `lf_pmin()` and `lf_pmax()` turn every element into text.  As in base R,
#' `min()`, `max()` and `range()` dispatch on their first argument only and
#' read the others by their type (a factor as its codes, a date as its
#' number).  Everything else takes base R's own path at once: numbers, logical
#' values, dates, factors, and every object with its own methods for the
#' function (`Summary` or the function; `median()` for `lf_median()`); the
#' `Summary` method of a date or a date-time hands text on to base R's internal
#' function, so `max()` of a date and text still follows the collation.  For
#' objects, `lf_pmin()` and `lf_pmax()` run base R's own loop with the
#' comparison made locale-free.  `even` is refused.
#'
#' In both modes text is read as the section "What text is" of [lf_sort()]
#' describes; text that fails is an error of class
#' `localefree_error_invalid_text`.
#'
#' @param ... Character vectors (any vectors with `strict = FALSE`).  For
#'   `lf_median()` with `strict = FALSE`, the further arguments of [median()].
#' @param x A character vector (any vector with `strict = FALSE`).
#' @param na.rm Whether to drop missing values.
#' @param finite For `lf_range()` with `strict = FALSE` only, as for [range()].
#' @param even For `lf_median()` with `strict = TRUE` only: for an even number
#'   of values, `"error"`, the `"lower"` middle value or the `"upper"` one.
#' @inheritParams lf_sort
#' @returns Text, or with `strict = FALSE` what base R returns.
#' @family locale-free functions
#' @export
#' @examples
#' lf_min(c("b", "B", "a"))
#' lf_max(c("b", "B", "a"), "\u00e9")
#' lf_range(c("b", NA, "a"), na.rm = TRUE)
#' lf_pmax(c(x = "a", y = "z"), c("b", "B"))
#' lf_median(c("c", "a", "b"))
#' lf_median(c("d", "c", "a", "b"), even = "lower")
#'
#' # Base R's behavior, for any input.
#' lf_max(character(), strict = FALSE)
#' lf_max("5", c(10, 9), strict = FALSE)
lf_min <- function(..., na.rm = FALSE, strict = TRUE) {
  check_flag(strict, "strict")
  args <- list(...)
  if (strict) {
    return(text_extreme(args, na.rm, last = FALSE, fn = "lf_min"))
  }
  flag <- summary_na_rm(na.rm)
  if (is.null(flag) || !summary_on_text(args, "min")) {
    return(min(..., na.rm = na.rm))
  }
  base_extreme(args, flag, last = FALSE)
}

#' @rdname lf_min
#' @export
lf_max <- function(..., na.rm = FALSE, strict = TRUE) {
  check_flag(strict, "strict")
  args <- list(...)
  if (strict) {
    return(text_extreme(args, na.rm, last = TRUE, fn = "lf_max"))
  }
  flag <- summary_na_rm(na.rm)
  if (is.null(flag) || !summary_on_text(args, "max")) {
    return(max(..., na.rm = na.rm))
  }
  base_extreme(args, flag, last = TRUE)
}

#' @rdname lf_min
#' @export
lf_range <- function(..., na.rm = FALSE, finite = FALSE, strict = TRUE) {
  check_flag(strict, "strict")
  args <- list(...)
  if (strict) {
    if (!missing(finite)) {
      abort_mode_arguments("`finite`", strict = TRUE)
    }
    return(c(
      text_extreme(args, na.rm, last = FALSE, fn = "lf_range"),
      text_extreme(args, na.rm, last = TRUE, fn = "lf_range")
    ))
  }
  # `finite` reaches base R only when it was given: the range() methods of
  # objects that are not numbers take it for data.
  given <- if (missing(finite)) list() else list(finite = finite)
  if (length(args) > 0L && has_method(args[[1L]], c("Summary", "range"))) {
    return(do.call(range, c(args, list(na.rm = na.rm), given)))
  }
  # base R's range.default(), with min() and max() made locale-free.
  x <- c(..., recursive = TRUE)
  if (!is.character(x)) {
    return(do.call(range, c(args, list(na.rm = na.rm), given)))
  }
  if (finite) {
    na.rm <- TRUE
  }
  c(lf_min(x, na.rm = na.rm, strict = FALSE), lf_max(x, na.rm = na.rm, strict = FALSE))
}

#' @rdname lf_min
#' @export
lf_pmin <- function(..., na.rm = FALSE, strict = TRUE) {
  check_flag(strict, "strict")
  if (strict) {
    return(text_parallel(pmin, list(...), na.rm))
  }
  base_parallel(pmin, base_gt, list(...), na.rm)
}

#' @rdname lf_min
#' @export
lf_pmax <- function(..., na.rm = FALSE, strict = TRUE) {
  check_flag(strict, "strict")
  if (strict) {
    return(text_parallel(pmax, list(...), na.rm))
  }
  base_parallel(pmax, base_lt, list(...), na.rm)
}

#' @rdname lf_min
#' @export
lf_median <- function(x, na.rm = FALSE, ..., even = c("error", "lower", "upper"), strict = TRUE) {
  check_flag(strict, "strict")
  if (strict) {
    if (...length() > 0L) {
      abort_mode_arguments(unexpected_dots(list(...), character()), strict = TRUE)
    }
    even <- check_choice(even, c("error", "lower", "upper"), "even")
    return(text_median(x, na.rm, even))
  }
  if (!missing(even)) {
    abort_mode_arguments("`even`", strict = FALSE)
  }
  if (has_method(x, "median") || !is.character(x)) {
    return(stats::median(x, na.rm = na.rm, ...))
  }
  # stats' median.default(), with sort() made locale-free.
  if (length(names(x))) {
    names(x) <- NULL
  }
  if (na.rm) {
    x <- x[!is.na(x)]
  } else if (any(is.na(x))) {
    return(x[NA_integer_])
  }
  n <- length(x)
  if (n == 0L) {
    return(x[NA_integer_])
  }
  half <- (n + 1L) %/% 2L
  if (n %% 2L == 1L) {
    lf_sort(x, partial = half, strict = FALSE)[half]
  } else {
    mean(lf_sort(x, partial = half + 0L:1L, strict = FALSE)[half + 0L:1L])
  }
}

# Strict ------------------------------------------------------------------

# The arguments of the strict extremes, each checked to be text; their names
# for messages.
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
  ranked <- joint_ranks(args, names, levels = TRUE, call = call)
  ranks <- do.call(fun, c(ranked$ranks, list(na.rm = na.rm)))
  like_inputs(text_from_ranks(ranks, ranked$levels), args[1L])
}

text_median <- function(x, na.rm, even, call = rlang::caller_env()) {
  if (!is_text(x)) {
    abort_not_text(x, "x", call = call)
  }
  check_flag(na.rm, "na.rm", call = call)
  text <- utf8_text(x, call = call)
  if (!na.rm && anyNA(text)) {
    return(like_inputs(NA_character_, list(x)))
  }
  text <- text[!is.na(text)]
  n <- length(text)
  if (n == 0L) {
    abort_empty("lf_median", call = call)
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
      class = "even",
      call = call
    )
  }
  like_inputs(sorted[n %/% 2L + (even == "upper")], list(x))
}

abort_empty <- function(fn, call = rlang::caller_env()) {
  lf_abort(
    sprintf("`%s()` has no value to return: there is no text that is not missing.", fn),
    class = "empty",
    call = call
  )
}

# Base --------------------------------------------------------------------

# The atomic types base R's min(), max(), pmin() and pmax() take with text.
summary_types <- c("logical", "integer", "double", "character")

# Whether `x` is a plain argument of pmin() or pmax().
summary_operand <- function(x, name) {
  is.null(x) || (is.atomic(x) && typeof(x) %in% summary_types && !has_method(x, c("Summary", name)))
}

# Whether min() or max() of `args` is base R's internal one with text among
# the arguments.  base R dispatches these on the first argument only, and its
# internal function reads every other argument by its type, its class aside (a
# factor as its codes, a date as its number).
summary_on_text <- function(args, name) {
  if (length(args) == 0L || has_method(args[[1L]], c("Summary", name))) {
    return(FALSE)
  }
  types <- vapply(args, typeof, character(1L))
  all(types %in% c(summary_types, "NULL")) && any(types == "character")
}

# `na.rm` as one TRUE or FALSE, or NULL when base R should judge it.
summary_na_rm <- function(na.rm) {
  value <- if (is.logical(na.rm)) na.rm else suppressWarnings(as.logical(na.rm))
  if (length(value) != 1L || is.na(value)) NULL else value
}

# min() or max() of plain vectors of which one is text, as base R computes it:
# each argument that is not text is reduced to its own extreme and turned into
# text, a missing value gives NA unless na.rm is TRUE, and no value at all warns
# and gives NA.
base_extreme <- function(args, na.rm, last) {
  text <- unlist(lapply(seq_along(args), base_extreme_text, args = args, na.rm = na.rm, last = last))
  if (!na.rm && anyNA(text)) {
    return(NA_character_)
  }
  levels <- byte_levels(as.character(text))
  if (length(levels) == 0L) {
    lf_warn("no non-missing arguments, returning NA", class = "empty")
    return(NA_character_)
  }
  levels[if (last) length(levels) else 1L]
}

# Argument `i` as base R's min() or max() sees it among text: text as it is,
# anything else as the text of its own extreme (none when it has no value).  A
# logical value counts as its integer, so TRUE is "1"; NaN is the text "NaN",
# and only NA is missing.
base_extreme_text <- function(i, args, na.rm, last) {
  value <- args[[i]]
  if (!is.character(value)) {
    value <- unclass(value)
    if (is.logical(value)) {
      value <- as.integer(value)
    }
    if (na.rm) {
      value <- value[!is.na(value)]
    }
    if (length(value) == 0L) {
      return(character())
    }
    value <- if (last) max(value) else min(value)
    if (is.na(value) && !is.nan(value)) {
      return(NA_character_)
    }
  }
  utf8_text(value, arg = paste0("..", i))
}

# base R's pmin() or pmax() (`fun`), whose loop for objects replaces the
# element when `replace(current, candidate)` is TRUE: `>` for pmin(), `<` for
# pmax().
base_parallel <- function(fun, replace, elts, na.rm) {
  if (length(elts) == 0L) {
    return(fun(na.rm = na.rm))
  }
  plain <- vapply(elts, plain_parallel_operand, logical(1L))
  if (all(plain)) {
    text <- vapply(elts, is.character, logical(1L))
    if (!any(text) || !all(vapply(elts, summary_operand, logical(1L), name = "pmax"))) {
      return(do.call(fun, c(elts, list(na.rm = na.rm))))
    }
    ranked <- joint_ranks(elts, paste0("..", seq_along(elts)), levels = TRUE)
    ranks <- do.call(fun, c(ranked$ranks, list(na.rm = na.rm)))
    return(text_from_ranks(ranks, ranked$levels))
  }
  if (any(vapply(elts, isS4, logical(1L)))) {
    return(do.call(fun, c(elts, list(na.rm = na.rm))))
  }
  parallel_objects(elts, replace, na.rm)
}

# base R's own test for the fast branch of pmin() and pmax().
plain_parallel_operand <- function(x) {
  is.null(x) || (is.atomic(x) && !is.object(x))
}

# The loop of base R's pmin() and pmax() for objects, without its S4 branches
# (S4 objects are left to base R), comparing with `replace`.
parallel_objects <- function(elts, replace, na.rm) {
  mmm <- elts[[1L]]
  has.na <- FALSE
  for (each in elts[-1L]) {
    l1 <- length(each)
    l2 <- length(mmm)
    if (l2 && (l2 < l1 || !l1)) {
      if (l1 %% l2) {
        lf_warn("an argument will be fractionally recycled", class = "recycled")
      }
      mmm <- rep(mmm, length.out = l1)
    } else if (l1 && (l1 < l2 || !l2)) {
      if (l2 %% l1) {
        lf_warn("an argument will be fractionally recycled", class = "recycled")
      }
      each <- rep(each, length.out = l2)
    }
    na.m <- is.na(mmm)
    na.e <- is.na(each)
    if (has.na || (has.na <- any(na.m) || any(na.e))) {
      if (any(na.m)) {
        mmm[na.m] <- each[na.m]
      }
      if (any(na.e)) {
        each[na.e] <- mmm[na.e]
      }
    }
    change <- replace(mmm, each)
    change <- change & !is.na(change)
    mmm[change] <- each[change]
    if (has.na && !na.rm) {
      mmm[na.m | na.e] <- NA
    }
    mostattributes(mmm) <- attributes(elts[[1L]])
  }
  mmm
}
