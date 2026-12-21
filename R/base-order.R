#' Base R's sort, order, rank and xtfrm without the collation
#'
#' `lf_sort()`, `lf_order()`, `lf_rank()` and `lf_xtfrm()` return what base
#' R's [sort()], [order()], [rank()] and [xtfrm()] return, for every input
#' and with the same arguments, except that text is put in the order of its
#' UTF-8 bytes (as base R does with the collation `"C"`) instead of the
#' session's collation.
#'
#' Anything that is not text takes base R's own path at once: numbers, logical
#' values, dates, factors (ordered by their levels) and every object with its
#' own `sort()`, `xtfrm()` or comparison methods.  A character vector with a
#' class that has none of these methods is ordered as text, by its bytes.  An
#' object's own methods decide its order; a [localefree()] vector's methods use
#' the byte order.
#'
#' The differences from base R that remain:
#'
#' * `method` does not change the order of text: `"shell"`, `"quick"` and
#'   `"auto"` give the byte order, as `"radix"` does.
#' * `partial` sorting of text sorts it fully, which satisfies the contract of
#'   `partial` (the elements at those positions are in their final place).
#' * Text that is not valid UTF-8, or is marked as bytes, is an error of class
#'   `localefree_error_invalid_text`.
#'
#' @param x,... As for the base R function.
#' @param decreasing,na.last,method,ties.method As for the base R function.
#' @returns What the base R function returns.
#' @family base replacements
#' @export
#' @examples
#' x <- c(b = "b", B = "B", a = "a", e = "\u00e9", z = "z")
#' lf_sort(x)
#' lf_order(c("b", "a", "b"), c(2, 2, 1))
#' lf_rank(x)
#' lf_xtfrm(c("b", "a", "b"))
#' lf_sort(c(10, 9, 100))
lf_sort <- function(x, decreasing = FALSE, ...) {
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

# base R's sort.default() for an object, with order() made locale-free.
sort_object <- function(x, decreasing = FALSE, na.last = NA, ...) {
  x[lf_order(x, na.last = na.last, decreasing = decreasing)]
}

# base R's sort.int() for a character vector: its integer key in byte order is
# sorted by base R's own sort.int(), so that `partial`, `na.last`,
# `index.return`, names and every error are base R's, and mapped back to the
# text.  A text vector is sorted by "shell" unless the caller asks for "radix",
# as base R chooses, and both give the byte order of the key.
sort_text <- function(x, partial = NULL, na.last = NA, decreasing = FALSE,
                      method = c("auto", "shell", "quick", "radix"), index.return = FALSE) {
  method <- match.arg(method)
  text <- utf8_text(x)
  levels <- byte_levels(text)
  key <- byte_rank(text, levels)
  names(key) <- names(x)
  sorted <- sort.int(
    key,
    partial = partial, na.last = na.last, decreasing = decreasing,
    method = if (method == "radix") "radix" else "shell", index.return = index.return
  )
  # The original strings, one for each level, so that the result holds the
  # strings of `x` and not their translations.
  originals <- as.vector(x)[match(levels, text)]
  if (index.return) {
    return(list(x = key_to_text(sorted$x, originals), ix = sorted$ix))
  }
  key_to_text(sorted, originals)
}

key_to_text <- function(key, originals) {
  text <- originals[as.vector(key)]
  names(text) <- names(key)
  text
}

#' @rdname lf_sort
#' @export
lf_order <- function(..., na.last = TRUE, decreasing = FALSE, method = c("auto", "shell", "radix")) {
  z <- list(...)
  method <- match.arg(method)
  if (any(vapply(z, is.object, logical(1L)))) {
    z <- lapply(z, object_order_key)
    return(do.call(lf_order, c(z, list(na.last = na.last, decreasing = decreasing, method = method))))
  }
  text <- vapply(z, is.character, logical(1L))
  if (any(text)) {
    z[text] <- lapply(z[text], text_key)
    # base R's choice for a set of keys that holds text.
    if (method == "auto") {
      method <- "shell"
    }
  }
  do.call(order, c(z, list(na.last = na.last, decreasing = decreasing, method = method)))
}

# A key of order() as base R's order() makes one of an object.
object_order_key <- function(x) {
  if (is.object(x)) as.vector(lf_xtfrm(x)) else x
}

#' @rdname lf_sort
#' @export
lf_rank <- function(x, na.last = TRUE, ties.method = c("average", "first", "last", "random", "max", "min")) {
  if (is.character(x) && !has_method(x, comparison_generics)) {
    key <- text_key(x)
    names(key) <- names(x)
    x <- key
  }
  rank(x, na.last = na.last, ties.method = ties.method)
}

#' @rdname lf_sort
#' @export
lf_xtfrm <- function(x) {
  if (is.character(x) && !has_method(x, c("xtfrm", comparison_generics))) {
    return(as.vector(rank(text_key(x), ties.method = "min", na.last = "keep")))
  }
  xtfrm(x)
}

# The generics whose methods decide how base R compares the elements of an
# object: rank() and xtfrm() compare them with `>` and `==`.
comparison_generics <- c("Ops", ">", "==")

# Whether `x` is an object with an S3 method for any of `generics`, or an S4
# object, whose own methods base R would call.
has_method <- function(x, generics) {
  if (!is.object(x)) {
    return(FALSE)
  }
  if (isS4(x)) {
    return(TRUE)
  }
  for (generic in generics) {
    for (cls in class(x)) {
      if (!is.null(utils::getS3method(generic, cls, optional = TRUE, envir = globalenv()))) {
        return(TRUE)
      }
    }
  }
  FALSE
}
