#' localefree: text ordering and case mapping that do not depend on the locale
#'
#' Base R's [toupper()] and [tolower()] follow the session's locale (in a
#' Turkish locale `toupper("i")` is the dotted capital I, U+0130), and
#' [sort()], [order()], [rank()], `<`, [min()], [max()], [pmin()], [pmax()] and
#' [median()] put text in the order of the session's collation, so the same
#' code gives different results on different machines.  This package gives
#' the same result everywhere:
#'
#' * One family of functions named after base R's, [lf_sort()], [lf_order()],
#'   [lf_rank()], [lf_xtfrm()], [lf_lt()] and its siblings, [lf_min()] and its
#'   siblings ([lf_max()], [lf_range()], [lf_pmin()], [lf_pmax()],
#'   [lf_median()]), [lf_toupper()], [lf_tolower()], [lf_casefold()], and the
#'   case folding [lf_fold()].  Each is strict by default (text only, classed
#'   errors, no silent `NA`); with `strict = FALSE` it returns what base R's
#'   function returns for every input, with only the dependence on the locale
#'   removed.  [lf_replacements()] collects those forms under base R's names,
#'   for binding into an evaluation environment.
#' * A character vector class, [localefree()], whose sorting and comparison
#'   follow the bytes wherever R dispatches on class, with the places it
#'   cannot reach listed in [localefree_limits()].
#' * A scanner, [find_locale_calls()] and [expect_locale_free()], that finds
#'   calls in R source files whose result depends on the locale.
#'
#' Text is ordered by its UTF-8 bytes, which is the order of its Unicode code
#' points: upper case before lower case (`"B"` before `"a"`), digits before
#' letters, and every character outside ASCII after `"z"`.  This is the order
#' base R gives with the collation set to `"C"`, and the order of
#' `order(method = "radix")`.  Case is changed by Unicode's default full case
#' mapping, the mapping of no particular language.
#'
#' @keywords internal
"_PACKAGE"
