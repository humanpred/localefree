#' Where the localefree class helps, and where it cannot
#'
#' The measured behavior of a [localefree()] vector `x` in common calls, as a
#' data frame.  The help page of [localefree()] shows the same table, and the
#' package's tests evaluate every row against the class, so the table and the
#' class cannot disagree.
#'
#' The `result` of a row is one of:
#'
#' * `"keeps the byte order"`: the result is what the same call gives on plain
#'   text with the collation `"C"`, whatever the session's collation.
#' * `"no locale involved"`: the call does not order or case text, so no
#'   locale changes it.
#' * `"drops the class"`: the result is plain text; it holds the same text,
#'   but sorting it later follows the session's collation.
#' * `"ignores the class"`: the function does not dispatch on class, and gives
#'   what it gives for plain text: an order or a case that follows the
#'   session's locale or collation, or the function's own named locale.  Use
#'   the package's functions instead.
#'
#' @returns A data frame with one row per call: `call` (the code, with `x` a
#'   `localefree` vector), `result` (one of the four above), `class_kept`
#'   (whether a text result is still a `localefree` vector; `NA` when the
#'   result is not text), `needs` (a package the call needs, `NA` for none),
#'   `note`, and two columns for the tests: `input`, the code of the
#'   `localefree` vector `x` the row is measured on where the usual one,
#'   `localefree(c("b", "B", "a"))`, cannot tell the byte order from the
#'   session's, and `bytes`, the code of what the byte order gives, which the
#'   result must equal ("keeps the byte order") or must not ("ignores the
#'   class"); `NA` where not needed.
#' @family localefree class
#' @export
#' @examples
#' limits <- localefree_limits()
#' limits[limits$result == "ignores the class", c("call", "note")]
localefree_limits <- function() {
  rbind(
    limit_row("sort(x)", "keeps the byte order", TRUE),
    limit_row("order(x)", "keeps the byte order", NA),
    limit_row("rank(x)", "keeps the byte order", NA, note = "base R's `rank()` compares an object with its `>` method"),
    limit_row("xtfrm(x)", "keeps the byte order", NA),
    limit_row('x < "a"', "keeps the byte order", NA, note = "also `<=`, `>`, `>=`; the other side must be text"),
    limit_row('"a" > x', "keeps the byte order", NA),
    limit_row("min(x)", "keeps the byte order", TRUE, note = "also `max()`; no value at all is an error"),
    limit_row("range(x)", "keeps the byte order", TRUE),
    limit_row(
      'max("a", x)', "ignores the class", FALSE,
      note = "`min()`, `max()` and `range()` dispatch on their first argument; put `x` first, or use `lf_max()`"
    ),
    limit_row('min("a", x)', "ignores the class", FALSE),
    limit_row('range("a", x)', "ignores the class", FALSE),
    limit_row(
      "median(x)", "keeps the byte order", TRUE,
      note = "an even number of values is an error, see `lf_median()`"
    ),
    limit_row(
      'pmin(x, "a")', "keeps the byte order", TRUE,
      note = "base R's loop for objects compares with `<`, so plain text may come first or second"
    ),
    limit_row(
      'pmax("a", x)', "keeps the byte order", FALSE,
      note = "the result has the attributes of the first argument"
    ),
    limit_row("factor(x)", "keeps the byte order", NA, note = "a factor whose levels are in byte order"),
    limit_row("names(table(x))", "keeps the byte order", FALSE, note = "the levels of the factor `table()` makes"),
    limit_row("names(split(seq_along(x), x))", "keeps the byte order", FALSE),
    limit_row('data.frame(k = x)[order(data.frame(k = x)$k), "k"]', "keeps the byte order", TRUE),
    limit_row("vctrs::vec_sort(x)", "keeps the byte order", TRUE),
    limit_row(
      "dplyr::arrange(data.frame(k = x), k)$k", "keeps the byte order", TRUE,
      needs = "dplyr", bytes = "lf_sort(x)", note = "`dplyr::arrange()` orders plain text in the C locale too"
    ),
    limit_row(
      "dplyr::arrange(data.frame(k = x), dplyr::desc(k))$k", "keeps the byte order", TRUE,
      needs = "dplyr", bytes = "lf_sort(x, decreasing = TRUE)"
    ),
    limit_row("unique(x)", "no locale involved", TRUE),
    limit_row("x[2:3]", "no locale involved", TRUE, note = "also `rep()`, `rev()`, `head()`"),
    limit_row('c(x, "z")', "no locale involved", TRUE),
    limit_row('vctrs::vec_c("z", x)', "no locale involved", TRUE),
    limit_row('rbind(data.frame(k = x), data.frame(k = "z"))$k', "no locale involved", TRUE),
    limit_row('dplyr::if_else(c(TRUE, FALSE, TRUE), "z", x)', "no locale involved", TRUE, needs = "dplyr"),
    limit_row(
      'dplyr::bind_rows(data.frame(k = "z"), data.frame(k = x))$k', "no locale involved", TRUE,
      needs = "dplyr"
    ),
    limit_row('match("a", x)', "no locale involved", NA, note = "also `%in%`"),
    limit_row(
      'intersect(x, c("a", "B"))', "no locale involved", set_keeps_class(),
      note = "also `setdiff()`; R before 4.5.0 drops the class here, R 4.5.0 and later keep it"
    ),
    limit_row('setdiff(x, "a")', "no locale involved", set_keeps_class()),
    limit_row("local({ f <- tempfile(); saveRDS(x, f); readRDS(f) })", "no locale involved", TRUE),
    limit_row(
      'eval(str2lang(paste(deparse(x), collapse = "")))', "no locale involved", TRUE,
      note = "`dput()` and `dget()`"
    ),
    limit_row('chartr("a", "A", x)', "no locale involved", TRUE),
    limit_row(
      'c("z", x)', "drops the class", FALSE,
      note = "`c()` dispatches on its first argument; write `c(x, \"z\")`"
    ),
    limit_row("c(NA, x)", "drops the class", FALSE),
    limit_row("c(1, x)", "drops the class", FALSE),
    limit_row('c(factor("q"), x)', "drops the class", FALSE, note = "the factor becomes its code, `\"1\"`"),
    limit_row('union(x, "z")', "drops the class", FALSE),
    limit_row(
      "local({ f <- tempfile(); utils::write.csv(data.frame(k = x), f, row.names = FALSE); utils::read.csv(f)$k })",
      "drops the class", FALSE,
      note = "a file holds text, not the class"
    ),
    limit_row(
      "jsonlite::fromJSON(jsonlite::toJSON(x))", "drops the class", FALSE,
      needs = "jsonlite", note = "JSON holds text, not the class"
    ),
    limit_row('paste0(x, "!")', "drops the class", FALSE, note = "also `paste()`"),
    limit_row('sprintf("%s", x)', "drops the class", FALSE),
    limit_row("format(x)", "drops the class", FALSE),
    limit_row("as.character(x)", "drops the class", FALSE),
    limit_row('ifelse(c(TRUE, FALSE, TRUE), x, "z")', "drops the class", FALSE, note = "`dplyr::if_else()` keeps it"),
    limit_row("unlist(list(x))", "drops the class", FALSE),
    limit_row('strsplit(x, "")[[1L]]', "drops the class", FALSE),
    limit_row("sapply(x, identity)", "drops the class", FALSE, note = "also `vapply()` and `lapply()`"),
    limit_row("names(stats::setNames(seq_along(x), x))", "drops the class", FALSE),
    limit_row(
      'rbind(data.frame(k = "z"), data.frame(k = x))$k', "drops the class", FALSE,
      note = "the column takes the type of the first data frame"
    ),
    limit_row(
      "toupper(x)", "ignores the class", TRUE,
      note = "also `tolower()` and `casefold()`: case follows the session's locale; use `lf_toupper()`"
    ),
    limit_row(
      "stringr::str_sort(x)", "ignores the class", TRUE, bytes = "lf_sort(x)",
      needs = "stringr", note = "ICU's \"en\" order, the function's own locale; also `stringr::str_order()`"
    ),
    limit_row(
      'stringi::stri_sort(x, locale = "en")', "ignores the class", FALSE,
      bytes = "lf_sort(x)", note = "ICU's \"en\" order"
    ),
    limit_row("sort.int(x)", "ignores the class", FALSE, note = "use `sort()` or `lf_sort()`"),
    limit_row("sort.list(x)", "ignores the class", NA, note = "use `order()` or `lf_order()`"),
    limit_row(
      "is.unsorted(x)", "ignores the class", NA,
      input = 'localefree(c("a", "B"))', bytes = "TRUE", note = "use `is.unsorted(lf_xtfrm(x))`"
    ),
    limit_row(
      'merge(data.frame(k = x, v = seq_along(x)), data.frame(k = c("a", "B"), w = 1:2))$k',
      "ignores the class", TRUE,
      note = "`merge()` orders its rows with `sort.list()`; order them afterwards"
    ),
    limit_row(
      'grepl("A", x, ignore.case = TRUE)', "ignores the class", NA,
      note = "also `sub()` and `gsub()`: matching without case follows the session's locale"
    )
  )
}

# Whether base R's intersect() and setdiff() keep the class of their first
# argument: R 4.5.0's NEWS says the set operations stopped applying
# as.vector() to operands of the same kind; measured as dropped on R 4.1 and
# kept on R 4.5 and 4.6.
set_keeps_class <- function() {
  getRversion() >= "4.5.0"
}

limit_row <- function(call, result, class_kept, needs = NA_character_, note = "", input = NA_character_,
                      bytes = NA_character_) {
  data.frame(
    call = call, result = result, class_kept = class_kept, needs = needs, note = note, input = input, bytes = bytes
  )
}

# localefree_limits() as a markdown table, for the help page of localefree().
limits_markdown <- function() {
  limits <- localefree_limits()
  kept <- ifelse(is.na(limits$class_kept), "", ifelse(limits$class_kept, "yes", "no"))
  rows <- sprintf(
    "| `%s` | %s | %s | %s |",
    limits$call, limits$result, kept, gsub("|", "\\|", limits$note, fixed = TRUE)
  )
  paste(c("| Call | Result | Still `localefree` | Note |", "|---|---|---|---|", rows), collapse = "\n")
}
