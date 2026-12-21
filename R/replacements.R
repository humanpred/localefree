#' The base R replacements as a named list
#'
#' Returns the base-mode (`strict = FALSE`) forms of the package's functions,
#' named by the base R function each replaces, so that code evaluated in an
#' environment or a data mask built from the list calls them in place of base
#' R's and gets what base R returns, with only the dependence on the locale
#' removed: `sort` is `lf_sort(strict = FALSE)`, `<` is
#' `lf_lt(strict = FALSE)`, `toupper` is `lf_toupper(strict = FALSE)`, and so
#' on.  Each takes exactly the arguments of the base R function it replaces.
#' Code that names a function by its namespace (`base::sort()`) still reaches
#' base R's.
#'
#' The replaced functions are `toupper`, `tolower`, `casefold`, `sort`,
#' `order`, `rank`, `xtfrm`, `<`, `<=`, `>`, `>=`, `min`, `max`, `range`,
#' `pmin`, `pmax` and `median`.  Equality (`==`, `!=`), [match()], `%in%`,
#' [unique()] and [duplicated()] do not depend on the locale, and are not
#' replaced.
#'
#' @param names `NULL` for all the replacements, or the names of base R
#'   functions to return the replacements of, without repeats.
#' @returns A named list of functions.  A name that is not one of the
#'   replaced functions is an error of class `localefree_error_argument`.
#' @family locale-free functions
#' @export
#' @examples
#' env <- list2env(lf_replacements(), parent = baseenv())
#' eval(quote(sort(c("b", "B", "a"))), env)
#' eval(quote(toupper("i")), env)
#' eval(quote(max("5", c(10, 9))), env)
#'
#' names(lf_replacements())
#' lf_replacements(c("<", "max"))
lf_replacements <- function(names = NULL) {
  all <- list(
    toupper = base_toupper,
    tolower = base_tolower,
    casefold = base_casefold,
    sort = base_sort,
    order = base_order,
    rank = base_rank,
    xtfrm = base_xtfrm,
    `<` = base_lt,
    `<=` = base_le,
    `>` = base_gt,
    `>=` = base_ge,
    min = base_min,
    max = base_max,
    range = base_range,
    pmin = base_pmin,
    pmax = base_pmax,
    median = base_median
  )
  if (is.null(names)) {
    return(all)
  }
  if (!is.character(names) || anyNA(names) || anyDuplicated(names) > 0L) {
    lf_abort(
      "`names` must be NULL or names of base R functions, without repeats or missing values.",
      class = "argument"
    )
  }
  unknown <- setdiff(names, names(all))
  if (length(unknown) > 0L) {
    lf_abort(
      c(
        sprintf("No replacement for %s.", paste0("`", unknown, "`", collapse = ", ")),
        i = sprintf("The replaced functions are %s.", paste0("`", names(all), "`", collapse = ", "))
      ),
      class = "argument",
      unknown = unknown
    )
  }
  all[names]
}

# The base-mode forms, with the arguments of the base R functions they replace.

base_toupper <- function(x) {
  lf_toupper(x, strict = FALSE)
}

base_tolower <- function(x) {
  lf_tolower(x, strict = FALSE)
}

base_casefold <- function(x, upper = FALSE) {
  lf_casefold(x, upper = upper, strict = FALSE)
}

base_sort <- function(x, decreasing = FALSE, ...) {
  lf_sort(x, decreasing = decreasing, ..., strict = FALSE)
}

base_order <- function(..., na.last = TRUE, decreasing = FALSE, method = c("auto", "shell", "radix")) {
  lf_order(..., na.last = na.last, decreasing = decreasing, method = method, strict = FALSE)
}

base_rank <- function(x, na.last = TRUE, ties.method = c("average", "first", "last", "random", "max", "min")) {
  lf_rank(x, na.last = na.last, ties.method = ties.method, strict = FALSE)
}

base_xtfrm <- function(x) {
  lf_xtfrm(x, strict = FALSE)
}

base_lt <- function(e1, e2) {
  lf_lt(e1, e2, strict = FALSE)
}

base_le <- function(e1, e2) {
  lf_le(e1, e2, strict = FALSE)
}

base_gt <- function(e1, e2) {
  lf_gt(e1, e2, strict = FALSE)
}

base_ge <- function(e1, e2) {
  lf_ge(e1, e2, strict = FALSE)
}

base_min <- function(..., na.rm = FALSE) {
  lf_min(..., na.rm = na.rm, strict = FALSE)
}

base_max <- function(..., na.rm = FALSE) {
  lf_max(..., na.rm = na.rm, strict = FALSE)
}

# `finite` is passed on only when it was given, as lf_range() needs to know.
base_range <- function(..., na.rm = FALSE, finite = FALSE) {
  if (missing(finite)) {
    return(lf_range(..., na.rm = na.rm, strict = FALSE))
  }
  lf_range(..., na.rm = na.rm, finite = finite, strict = FALSE)
}

base_pmin <- function(..., na.rm = FALSE) {
  lf_pmin(..., na.rm = na.rm, strict = FALSE)
}

base_pmax <- function(..., na.rm = FALSE) {
  lf_pmax(..., na.rm = na.rm, strict = FALSE)
}

base_median <- function(x, na.rm = FALSE, ...) {
  lf_median(x, na.rm = na.rm, ..., strict = FALSE)
}
