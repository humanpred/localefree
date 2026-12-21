#' The base R replacements as a named list
#'
#' Returns the locale-free replacements for base R's functions, named by the
#' base R function each replaces, so that code evaluated in an environment or
#' a data mask built from the list calls them in place of base R's: `sort` is
#' [lf_sort()], `<` is [lf_lt()], `toupper` is [lf_toupper()], and so on.
#' Code that names a function by its namespace (`base::sort()`) still reaches
#' base R's.
#'
#' The replacements are [lf_toupper()], [lf_tolower()], [lf_casefold()],
#' [lf_sort()], [lf_order()], [lf_rank()], [lf_xtfrm()], [lf_lt()],
#' [lf_le()], [lf_gt()], [lf_ge()], [lf_min()], [lf_max()], [lf_range()],
#' [lf_pmin()], [lf_pmax()] and [lf_median()].  Equality (`==`, `!=`),
#' [match()], `%in%`, [unique()] and [duplicated()] do not depend on the
#' locale, and are not replaced.
#'
#' @param names `NULL` for all the replacements, or the names of base R
#'   functions to return the replacements of, without repeats.
#' @returns A named list of functions.  A name that is not one of the
#'   replaced functions is an error of class `localefree_error_argument`.
#' @family base replacements
#' @export
#' @examples
#' env <- list2env(lf_replacements(), parent = baseenv())
#' eval(quote(sort(c("b", "B", "a"))), env)
#' eval(quote(toupper("i")), env)
#'
#' names(lf_replacements())
#' lf_replacements(c("<", "max"))
lf_replacements <- function(names = NULL) {
  all <- list(
    toupper = lf_toupper,
    tolower = lf_tolower,
    casefold = lf_casefold,
    sort = lf_sort,
    order = lf_order,
    rank = lf_rank,
    xtfrm = lf_xtfrm,
    `<` = lf_lt,
    `<=` = lf_le,
    `>` = lf_gt,
    `>=` = lf_ge,
    min = lf_min,
    max = lf_max,
    range = lf_range,
    pmin = lf_pmin,
    pmax = lf_pmax,
    median = lf_median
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
