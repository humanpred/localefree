#' Sort, order and rank text by its bytes
#'
#' Sort, order and rank text by its UTF-8 bytes, which is the order of its
#' Unicode code points and the same on every machine and in every locale:
#' `"B"` before `"a"`, `"10"` before `"9"`, and a letter with an accent after
#' `"z"`.  Base R's [sort()], [order()], [rank()] and [xtfrm()] put text in the
#' order of the session's collation instead, which differs between Windows,
#' Linux, macOS and a C locale.  Ties keep their original order (the sort is
#' stable), also when `decreasing` is `TRUE`.
#'
#' @section Strict mode (`strict = TRUE`, the default):
#' The functions take text (a character vector or a [localefree()] vector) and
#' refuse anything else with an error of class `localefree_error_type`; a bad
#' argument is an error of class `localefree_error_argument`.
#'
#' * `lf_sort()` returns `x` sorted, with its names and its class; it takes
#'   `na.last` (by name, default `NA`: missing values removed).  `partial`,
#'   `method` and `index.return` are refused.
#' * `lf_order()` takes one or more keys: text by its bytes, and a number, a
#'   logical value, a date or a factor's codes as base R orders them (none of
#'   which depends on the locale).  `decreasing` may give one value for each
#'   key.  `method` is refused.  As in [order()], every argument before
#'   `na.last` is a key: a logical vector is a key, and so is an argument with
#'   any other name, `stri = FALSE` included; `strict` is matched only by its
#'   full name.
#' * `lf_rank()` returns the ranks, as [rank()] does; `na.last` also takes
#'   `"keep"`.
#' * `lf_xtfrm()` returns the integer key [xtfrm()] returns for text: the
#'   minimum rank of each string, `NA` for `NA`.
#'
#' @section Base mode (`strict = FALSE`):
#' The functions return what base R's function returns, for every input and
#' with every argument of base R's function (`partial`, `method`,
#' `index.return` and the rest), except that text is put in the order of its
#' bytes, as base R does with the collation `"C"`.  Numbers, logical values,
#' dates, factors and every object with its own `sort()`, `xtfrm()` or
#' comparison methods take base R's own path at once; a character vector with
#' a class that has none of these methods is ordered as text.  `partial`
#' sorting of text is base R's own partial sort, run on an integer key of the
#' text, so its result, its errors and its handling of missing values are those
#' of the running version of R; making the key ranks all of the text, so it
#' costs about what a full sort costs, more than base R's partial sort (and
#' base-mode [lf_median()], which sorts partially as `median()` does, with
#' it).  The differences from base R that remain:
#' `method` does not change the order of text, and text that is not valid
#' UTF-8, or is marked as bytes, is an error of class
#' `localefree_error_invalid_text`.
#' [lf_replacements()] returns these forms under base R's names.
#'
#' @section What text is:
#' Every function of the package reads text the same way, in both modes.  Text
#' marked UTF-8 must be valid UTF-8.  Text marked Latin-1 is read as the
#' characters it holds.  Unmarked text is in the session's native encoding: in
#' a UTF-8 session it must be valid UTF-8; in a C or POSIX session, whose
#' native encoding is ASCII, it must be ASCII (a byte above 0x7F has no
#' meaning there, so it is refused rather than guessed at); in any other
#' session it must be valid in that encoding, and is translated to UTF-8.
#' Text marked as bytes is refused whatever it holds.  Each check is made on
#' the text's own bytes before it is translated.  Text that fails is an error
#' of class `localefree_error_invalid_text`, whose message lists the first five
#' positions that fail and whose `positions` field holds all of them.
#'
#' Under a native encoding other than UTF-8, what is valid is what the
#' platform's converter accepts: under Windows code page 1252 the byte 0x81
#' becomes U+0081 and is accepted, as `iconv()` translates it.  Names are not
#' text here: they are carried as they are and not checked.
#'
#' In strict mode a logical vector holding nothing but `NA` (R's untyped
#' missing value, as a bare `NA` is) is missing text wherever text is taken, so
#' `lf_min("a", NA)` is `NA`, and an empty logical vector (`logical()`) is
#' empty text; `NA_integer_`, `NA_real_` and a logical vector with a `TRUE` or
#' `FALSE` in it are still not text.
#'
#' @param x A character vector (any vector with `strict = FALSE`).
#' @param ... For `lf_sort()`, `na.last` (both modes) and, with
#'   `strict = FALSE`, the other arguments of [sort()].  For `lf_order()`, the
#'   keys, of one length, the first ordering first.  For `lf_rank()` and
#'   `lf_xtfrm()`, nothing: an argument here is an error, so that `strict` is
#'   given only by its full name.
#' @param decreasing Whether to put the largest first.
#' @param na.last Where missing values go: `TRUE` last, `FALSE` first, `NA`
#'   removed; for `lf_rank()` also `"keep"`.
#' @param method For `lf_order()` with `strict = FALSE` only, as for [order()].
#' @param ties.method How tied strings are ranked, as for [rank()].
#' @param strict `TRUE` (the default) for the strict mode, `FALSE` for base R's
#'   behavior.  It comes after `...` in every function, so it is given only by
#'   its full name.  A stray positional argument is never a change of mode: it
#'   is an error, but in `lf_order()`, where it is one more key, and in
#'   `lf_sort()`, where it is `na.last` as in base R.  With `strict = FALSE`
#'   the result is identical to base R's for every call base R accepts; a call
#'   base R rejects (an argument it does not take, for one) is rejected too,
#'   sometimes with the package's classed error in place of base R's own.
#' @returns As described for each mode.  `strict` that is not `TRUE` or `FALSE`
#'   is an error of class `localefree_error_argument`, as is an argument that
#'   only the other mode takes.
#' @family locale-free functions
#' @export
#' @examples
#' x <- c("b", "B", "a", "10", "9", "\u00e9", "z", NA)
#' lf_sort(x)
#' lf_sort(x, decreasing = TRUE, na.last = TRUE)
#' lf_order(c("b", "a", "b"), c(2, 1, 1))
#' lf_rank(c("b", "a", "b"))
#' lf_xtfrm(c("b", "a", "b", NA))
#'
#' # Base R's behavior, for any input.
#' lf_sort(c(10, 9, 100), strict = FALSE)
#' lf_sort(c(b = "b", a = "a"), index.return = TRUE, strict = FALSE)
lf_sort <- function(x, decreasing = FALSE, ..., strict = TRUE) {
  check_flag(strict, "strict")
  if (strict) {
    dots <- list(...)
    # A name sort() itself does not take (`str` for `strict`, a misspelling) is
    # refused in either mode; the arguments of base R's sort() are taken only
    # in base mode, an unnamed one as its `na.last`.
    unknown <- unexpected_dots(dots[nzchar(names2(dots))], c("na.last", sort_base_arguments))
    if (length(unknown) > 0L) {
      lf_abort(
        c(
          sprintf(
            "%s %s of `lf_sort()`.", paste(unknown, collapse = ", "),
            if (length(unknown) == 1L) "is not an argument" else "are not arguments"
          ),
          i = "Write `strict` in full: it is matched only by its whole name."
        ),
        class = "argument",
        argument = unknown
      )
    }
    other <- unexpected_dots(dots, "na.last")
    if (length(other) > 0L) {
      abort_mode_arguments(other, strict = TRUE)
    }
    na.last <- if ("na.last" %in% names(dots)) dots$na.last else NA
    x <- missing_as_text(x)
    if (!is_text(x)) {
      abort_not_text(x, "x")
    }
    check_flag(decreasing, "decreasing")
    check_na_last(na.last)
    key <- byte_key(x)
    if (length(key) == 0L) {
      return(x[0L])
    }
    return(x[order(key, decreasing = decreasing, na.last = na.last, method = "radix")])
  }
  if (!is.logical(decreasing) || length(decreasing) != 1L) {
    return(sort(x, decreasing = decreasing, ...))
  }
  if (is.object(x)) {
    if (has_method(x, "sort")) {
      return(sort(x, decreasing = decreasing, ...))
    }
    return(sort_object(x, decreasing = decreasing, ...))
  }
  if (!is.character(x)) {
    return(sort(x, decreasing = decreasing, ...))
  }
  sort_text(x, decreasing = decreasing, ...)
}

# The arguments base R's sort() takes for text besides `na.last`.
sort_base_arguments <- c("partial", "method", "index.return")

# The names of the elements of `x`, "" for each where it has none.
names2 <- function(x) {
  names <- names(x)
  if (is.null(names)) rep("", length(x)) else names
}

# base R's sort.default() for an object, with order() made locale-free.
sort_object <- function(x, decreasing = FALSE, na.last = NA, ...) {
  x[lf_order(x, na.last = na.last, decreasing = decreasing, strict = FALSE)]
}

# base R's sort.default() for a character vector: its arguments bind as
# sort(x, decreasing, na.last, ...) binds them, and the rest go on to
# sort.int(), whose first free argument is `partial`.
sort_text <- function(x, decreasing = FALSE, na.last = NA, ...) {
  sort_text_int(x, na.last = na.last, decreasing = decreasing, ...)
}

# base R's sort.int() for a character vector, with the comparison of strings
# replaced by their integer key in byte order.  Base R sorts text by "shell"
# unless asked for "radix" ("auto" and "quick" become "shell" for text); both
# give the byte order of the key.
#
# Without `partial`, the steps are written out here, because sort.int() treats
# a number otherwise than text there (a fast path that returns before
# `na.last` is read).  With `partial`, the key itself goes to base R's
# sort.int(), whose partial-sorting path is the same for numbers and text once
# the method is "shell": the bounds of `partial`, its errors, the placing of
# missing values and the order it leaves are then the running version of R's
# own (they differ between R 4.1 and later versions).
sort_text_int <- function(x, partial = NULL, na.last = NA, decreasing = FALSE,
                          method = c("auto", "shell", "quick", "radix"), index.return = FALSE) {
  if (!is.null(partial)) {
    return(partial_sort_text(x, partial, na.last, decreasing, method, index.return))
  }
  decreasing <- as.logical(decreasing)
  method <- match.arg(method)
  key <- byte_key(x)
  if (method == "radix") {
    if (index.return && is.na(na.last)) {
      present <- !is.na(key)
      x <- x[present]
      key <- key[present]
      na.last <- TRUE
    }
    o <- order(key, na.last = na.last, decreasing = decreasing, method = "radix")
    y <- x[o]
    return(if (index.return) list(x = y, ix = o) else y)
  }
  ina <- is.na(key)
  has.na <- any(ina)
  if (has.na) {
    nas <- x[ina]
    x <- x[!ina]
    key <- key[!ina]
  }
  if (index.return && !is.na(na.last)) {
    lf_abort("'index.return' only for 'na.last = NA'", class = "base_argument")
  }
  if (index.return || !is.null(names(x))) {
    o <- sort.list(key, decreasing = decreasing, method = "shell")
    y <- if (index.return) list(x = x[o], ix = o) else x[o]
  } else {
    y <- x[order(key, decreasing = decreasing, method = "shell")]
  }
  if (!is.na(na.last) && has.na) {
    y <- if (!na.last) c(nas, y) else c(y, nas)
  }
  y
}

# Partial sorting of text by base R's own sort.int() on the integer key of the
# text, the key mapped back to the strings of `x`.  "auto" and "quick" are
# given as "shell", as base R makes them for text; anything else (a bad
# method, "radix") goes as given, for base R's own error.
partial_sort_text <- function(x, partial, na.last, decreasing, method, index.return) {
  choices <- c("auto", "shell", "quick", "radix")
  chosen <- if (is.character(method) && length(method) == 1L) choices[pmatch(method, choices)] else NA
  if (!is.na(chosen) && chosen %in% c("auto", "quick")) {
    method <- "shell"
  }
  key <- byte_key(x)
  names(key) <- names(x)
  sorted <- sort.int(
    key,
    partial = partial, na.last = na.last, decreasing = decreasing, method = method, index.return = index.return
  )
  # The first string of `x` with each key, so that the result holds the
  # strings of `x` and not their translations.
  originals <- as.vector(x)[match(seq_len(max(c(0L, key), na.rm = TRUE)), key)]
  out <- originals[as.vector(sorted)]
  names(out) <- names(sorted)
  out
}

#' @rdname lf_sort
#' @export
lf_order <- function(..., na.last = TRUE, decreasing = FALSE, method = c("auto", "shell", "radix"), strict = TRUE) {
  check_flag(strict, "strict")
  if (strict) {
    if (!missing(method)) {
      abort_mode_arguments("`method`", strict = TRUE)
    }
    return(order_strict(list(...), na.last, decreasing))
  }
  order_base(list(...), na.last, decreasing, method)
}

order_strict <- function(keys, na.last, decreasing, call = rlang::caller_env()) {
  if (length(keys) == 0L) {
    lf_abort("`lf_order()` needs at least one key.", class = "argument", argument = "...", call = call)
  }
  if (!is.logical(decreasing) || anyNA(decreasing) || !(length(decreasing) %in% c(1L, length(keys)))) {
    lf_abort(
      "`decreasing` must be TRUE or FALSE, or one of them for each key.",
      class = "argument",
      argument = "decreasing",
      call = call
    )
  }
  check_na_last(na.last, call = call)
  keys <- lapply(seq_along(keys), order_key, keys = keys, call = call)
  lengths <- lengths(keys)
  if (any(lengths != lengths[1L])) {
    lf_abort(
      sprintf("The keys must have the same length, not %s.", paste(lengths, collapse = ", ")),
      class = "length",
      argument = "...",
      call = call
    )
  }
  if (lengths[1L] == 0L) {
    return(integer())
  }
  do.call(order, c(keys, list(decreasing = decreasing, na.last = na.last, method = "radix")))
}

# Key `i` of `keys` as the strict lf_order() orders it: text as its byte key, a
# factor as its codes, a number, a logical value or a date as its value.
order_key <- function(i, keys, call) {
  key <- keys[[i]]
  if (is_text(key)) {
    return(byte_key(key, arg = "...", call = call))
  }
  if (is.factor(key)) {
    return(as.integer(key))
  }
  value <- unclass(key)
  if (is.atomic(value) && (is.numeric(value) || is.logical(value))) {
    return(as.vector(value))
  }
  lf_abort(
    sprintf("Key %d must be a character, numeric, logical, date or factor vector, not %s.", i, describe_type(key)),
    class = "type",
    argument = "...",
    call = call
  )
}

# base R's order(), with every text key replaced by its integer key in byte
# order and objects by their lf_xtfrm() key, as base R replaces them by xtfrm().
order_base <- function(z, na.last, decreasing, method) {
  method <- match.arg(method, c("auto", "shell", "radix"))
  if (any(vapply(z, is.object, logical(1L)))) {
    z <- lapply(z, object_order_key)
    return(order_base(z, na.last, decreasing, method))
  }
  text <- vapply(z, is.character, logical(1L))
  if (any(text)) {
    z[text] <- lapply(z[text], byte_key)
    # base R's choice for a set of keys that holds text.
    if (method == "auto") {
      method <- "shell"
    }
    if (length(z) == 1L) {
      # base R's order() returns at once for one numeric key that is already
      # sorted, before it reads `na.last`; it never does for text.  A constant
      # second key keeps the integer key off that path without changing the
      # order.
      z <- c(z, list(integer(length(z[[1L]]))))
      if (method == "radix") {
        decreasing <- c(rep_len(as.logical(decreasing), 1L), FALSE)
      }
    }
  }
  do.call(order, c(z, list(na.last = na.last, decreasing = decreasing, method = method)))
}

# A key of order() as base R's order() makes one of an object.
object_order_key <- function(x) {
  if (is.object(x)) as.vector(lf_xtfrm(x, strict = FALSE)) else x
}

#' @rdname lf_sort
#' @export
lf_rank <- function(x, na.last = TRUE, ties.method = c("average", "first", "last", "random", "max", "min"),
                    ..., strict = TRUE) {
  check_no_dots(list(...), "lf_rank")
  check_flag(strict, "strict")
  if (strict) {
    x <- missing_as_text(x)
    if (!is_text(x)) {
      abort_not_text(x, "x")
    }
    check_na_last(na.last, keep = TRUE)
    ties.method <- check_choice(ties.method, ties_methods, "ties.method")
    return(rank(named_key(x), na.last = na.last, ties.method = ties.method))
  }
  if (is.character(x) && !has_method(x, comparison_generics)) {
    x <- named_key(x)
  }
  rank(x, na.last = na.last, ties.method = ties.method)
}

ties_methods <- c("average", "first", "last", "random", "max", "min")

# The byte key of the text `x`, with the names of `x`.
named_key <- function(x, call = rlang::caller_env()) {
  key <- byte_key(x, call = call)
  names(key) <- names(x)
  key
}

#' @rdname lf_sort
#' @export
lf_xtfrm <- function(x, ..., strict = TRUE) {
  check_no_dots(list(...), "lf_xtfrm")
  check_flag(strict, "strict")
  if (strict) {
    x <- missing_as_text(x)
    if (!is_text(x)) {
      abort_not_text(x, "x")
    }
  }
  if (strict || (is.character(x) && !has_method(x, c("xtfrm", comparison_generics)))) {
    return(as.vector(rank(byte_key(x), ties.method = "min", na.last = "keep")))
  }
  xtfrm(x)
}

# The generics whose methods decide how base R compares the elements of an
# object: rank() and xtfrm() compare them with `>` and `==`.
comparison_generics <- c("Ops", ">", "==")
