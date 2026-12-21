#' localefree: text ordering and case mapping that do not depend on the locale
#'
#' Base R's [toupper()] and [tolower()] follow the session's locale (in a
#' Turkish locale `toupper("i")` is the dotted capital I, U+0130), and
#' [sort()], [order()], [rank()], `<`, [min()], [max()], [pmin()], [pmax()] and
#' [median()] put text in the order of the session's collation, so the same
#' code gives different results on different machines.  This package gives
#' the same result everywhere, in four layers:
#'
#' 1. Explicit functions on character vectors: [text_sort()], [text_order()],
#'    [text_rank()], [text_key()], [text_lt()] and its siblings, [text_min()]
#'    and its siblings, and the case functions [text_upper()], [text_lower()]
#'    and [text_fold()].
#' 2. Replacements for base R's functions that return what base R returns for
#'    every input type, with only the dependence on the locale removed:
#'    [lf_toupper()], [lf_sort()], [lf_lt()], [lf_max()], [lf_median()] and
#'    the rest, collected by [lf_replacements()] for binding into an
#'    evaluation environment.
#' 3. A character vector class, [localefree()], whose sorting and comparison
#'    follow the bytes wherever R dispatches on class, with the places it
#'    cannot reach listed in [localefree_limits()].
#' 4. A scanner, [find_locale_calls()] and [expect_locale_free()], that finds
#'    calls in R source files whose result depends on the locale.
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
