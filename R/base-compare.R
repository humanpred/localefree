#' Base R's comparisons, extremes and median without the collation
#'
#' These return what base R's `<`, `<=`, `>`, `>=`, [min()], [max()],
#' [range()], [pmin()], [pmax()] and [median()] return, for every input, with
#' the same recycling, names, dimensions, warnings and errors, except that text
#' is compared by its UTF-8 bytes (as base R compares it with the collation
#' `"C"`) instead of by the session's collation.
#'
#' Text is involved when an argument is a character vector: then, as in base
#' R, a number, a logical value (or for the comparisons a complex or raw
#' value) on the other side is turned into text first (`lf_lt(10, "9")` is
#' `TRUE`, as `10 < "9"` is).  Everything else takes base R's own path at
#' once: numbers, logical values, dates, factors, and every object with its own
#' methods for the operation (for the comparisons, `Ops` or the operator; for
#' the extremes, `Summary` or the function; for `median()`, `median()`).  A
#' character vector with a class that has no such method is compared as text,
#' by its bytes.
#'
#' * The comparisons replace each side by the rank of its text in the byte
#'   order of both sides together, keeping its attributes, and call base R's
#'   operator on the ranks, so recycling, its warning, names and dimensions
#'   are base R's.
#' * `lf_min()`, `lf_max()` and `lf_range()` return text without names; a
#'   missing value gives `NA` unless `na.rm` is `TRUE`, and no value at all
#'   warns "no non-missing arguments, returning NA" (class
#'   `localefree_warning_empty`) and gives `NA`, as base R does.
#' * `lf_pmin()` and `lf_pmax()` call base R's own `pmin()` or `pmax()` on the
#'   ranks for plain vectors and map them back to text; for objects they run
#'   base R's own element-by-element loop with the comparison replaced.
#' * `lf_median()` of text drops names, gives `NA` for a missing value unless
#'   `na.rm` is `TRUE`, returns the middle value of an odd number of values
#'   and, as base R does, `NA_real_` with base R's warning for an even number.
#'
#' Text that is not valid UTF-8, or is marked as bytes, is an error of class
#' `localefree_error_invalid_text`.
#'
#' @param e1,e2 As for `<`.
#' @param ...,na.rm,finite As for the base R function.
#' @param x As for [median()].
#' @returns What the base R function returns.
#' @family base replacements
#' @export
#' @examples
#' lf_lt("B", "a")
#' lf_lt(10, "9")
#' lf_max(c("b", "B", "\u00e9"))
#' lf_pmin(c(a = "b", b = "Z"), "a")
#' lf_median(c("c", "a", "B"))
#' lf_lt(1:3, 2)
lf_lt <- function(e1, e2) {
  if (missing(e2)) {
    return(`<`(e1))
  }
  base_relop(`<`, "<", e1, e2)
}

#' @rdname lf_lt
#' @export
lf_le <- function(e1, e2) {
  if (missing(e2)) {
    return(`<=`(e1))
  }
  base_relop(`<=`, "<=", e1, e2)
}

#' @rdname lf_lt
#' @export
lf_gt <- function(e1, e2) {
  if (missing(e2)) {
    return(`>`(e1))
  }
  base_relop(`>`, ">", e1, e2)
}

#' @rdname lf_lt
#' @export
lf_ge <- function(e1, e2) {
  if (missing(e2)) {
    return(`>=`(e1))
  }
  base_relop(`>=`, ">=", e1, e2)
}

# The atomic types base R turns into text to compare them with text.
relop_types <- c("logical", "integer", "double", "complex", "character", "raw")

# The atomic types base R's min(), max(), pmin() and pmax() take with text.
summary_types <- c("logical", "integer", "double", "character")

base_relop <- function(op, name, e1, e2) {
  if (!(is.character(e1) || is.character(e2)) || !relop_operand(e1, name) || !relop_operand(e2, name)) {
    return(op(e1, e2))
  }
  ranked <- joint_ranks(list(e1, e2), c("e1", "e2"), keep_class = TRUE)
  op(ranked$ranks[[1L]], ranked$ranks[[2L]])
}

# Whether `x` is a plain atomic operand of a comparison: no method of its own
# for it.
relop_operand <- function(x, name) {
  !is.null(x) && is.atomic(x) && typeof(x) %in% relop_types && !has_method(x, c("Ops", name))
}

# Whether `x` is a plain argument of min(), max(), range(), pmin() or pmax().
summary_operand <- function(x, name) {
  is.null(x) || (is.atomic(x) && typeof(x) %in% summary_types && !has_method(x, c("Summary", name)))
}

# `na.rm` as one TRUE or FALSE, or NULL when base R should judge it.
summary_na_rm <- function(na.rm) {
  value <- if (is.logical(na.rm)) na.rm else suppressWarnings(as.logical(na.rm))
  if (length(value) != 1L || is.na(value)) NULL else value
}

#' @rdname lf_lt
#' @export
lf_min <- function(..., na.rm = FALSE) {
  args <- list(...)
  flag <- summary_na_rm(na.rm)
  if (is.null(flag) || !summary_on_text(args, "min")) {
    return(min(..., na.rm = na.rm))
  }
  base_extreme(args, flag, last = FALSE)
}

#' @rdname lf_lt
#' @export
lf_max <- function(..., na.rm = FALSE) {
  args <- list(...)
  flag <- summary_na_rm(na.rm)
  if (is.null(flag) || !summary_on_text(args, "max")) {
    return(max(..., na.rm = na.rm))
  }
  base_extreme(args, flag, last = TRUE)
}

#' @rdname lf_lt
#' @export
lf_range <- function(..., na.rm = FALSE, finite = FALSE) {
  args <- list(...)
  if (!all(vapply(args, summary_operand, logical(1L), name = "range"))) {
    return(range(..., na.rm = na.rm, finite = finite))
  }
  # base R's range.default(), with min() and max() made locale-free.
  x <- c(..., recursive = TRUE)
  if (!is.character(x)) {
    return(range(..., na.rm = na.rm, finite = finite))
  }
  if (finite) {
    na.rm <- TRUE
  }
  c(lf_min(x, na.rm = na.rm), lf_max(x, na.rm = na.rm))
}

summary_on_text <- function(args, name) {
  all(vapply(args, summary_operand, logical(1L), name = name)) && any(vapply(args, is.character, logical(1L)))
}

# min() or max() of plain vectors of which one is text: base R turns the
# others into text, a missing value gives NA unless na.rm is TRUE, and no value
# at all warns and gives NA.
base_extreme <- function(args, na.rm, last) {
  text <- unlist(lapply(seq_along(args), base_extreme_text, args = args), use.names = FALSE)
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

# base R's min() and max() turn a logical value into text through its integer,
# so TRUE is "1" and FALSE "0" (where a comparison makes them "TRUE" and
# "FALSE").
base_extreme_text <- function(i, args) {
  value <- args[[i]]
  if (is.logical(value)) {
    value <- as.integer(value)
  }
  utf8_text(value, arg = paste0("..", i))
}

#' @rdname lf_lt
#' @export
lf_pmin <- function(..., na.rm = FALSE) {
  base_parallel(pmin, lf_gt, list(...), na.rm)
}

#' @rdname lf_lt
#' @export
lf_pmax <- function(..., na.rm = FALSE) {
  base_parallel(pmax, lf_lt, list(...), na.rm)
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
    ranked <- joint_ranks(elts, paste0("..", seq_along(elts)))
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
        warning("an argument will be fractionally recycled", call. = FALSE)
      }
      mmm <- rep(mmm, length.out = l1)
    } else if (l1 && (l1 < l2 || !l2)) {
      if (l2 %% l1) {
        warning("an argument will be fractionally recycled", call. = FALSE)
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

#' @rdname lf_lt
#' @export
lf_median <- function(x, na.rm = FALSE, ...) {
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
    lf_sort(x, partial = half)[half]
  } else {
    mean(lf_sort(x, partial = half + 0L:1L)[half + 0L:1L])
  }
}
