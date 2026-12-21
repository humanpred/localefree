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
#' * `"ignores the class"`: the function does not dispatch on class, and its
#'   result follows the session's locale or collation as it does for plain
#'   text.  Use the explicit functions or the replacements instead.
#'
#' @returns A data frame with one row per call: `call` (the code, with `x` a
#'   `localefree` vector), `result` (one of the four above), `class_kept`
#'   (whether a text result is still a `localefree` vector; `NA` when the
#'   result is not text), `needs` (a package the call needs, `NA` for none)
#'   and `note`.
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
      "median(x)", "keeps the byte order", TRUE,
      note = "an even number of values is an error, see `text_median()`"
    ),
    limit_row('pmin(x, "a")', "keeps the byte order", TRUE, note = "base R's loop for objects compares with `<`"),
    limit_row(
      'pmax("a", x)', "keeps the byte order", FALSE,
      note = "the result has the attributes of the first argument"
    ),
    limit_row("factor(x)", "keeps the byte order", NA, note = "a factor whose levels are in byte order"),
    limit_row("names(table(x))", "keeps the byte order", FALSE, note = "the levels of the factor `table()` makes"),
    limit_row("names(split(seq_along(x), x))", "keeps the byte order", FALSE),
    limit_row('data.frame(k = x)[order(data.frame(k = x)$k), "k"]', "keeps the byte order", TRUE),
    limit_row("vctrs::vec_sort(x)", "keeps the byte order", TRUE),
    limit_row("dplyr::arrange(data.frame(k = x), k)$k", "keeps the byte order", TRUE, needs = "dplyr"),
    limit_row("dplyr::arrange(data.frame(k = x), dplyr::desc(k))$k", "keeps the byte order", TRUE, needs = "dplyr"),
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
    limit_row('chartr("a", "A", x)', "no locale involved", TRUE),
    limit_row(
      'c("z", x)', "drops the class", FALSE,
      note = "`c()` dispatches on its first argument; write `c(x, \"z\")`"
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
      note = "also `tolower()` and `casefold()`: case follows the session's locale; use `text_upper()`"
    ),
    limit_row("sort.int(x)", "ignores the class", FALSE, note = "use `sort()` or `text_sort()`"),
    limit_row("sort.list(x)", "ignores the class", NA, note = "use `order()` or `text_order()`"),
    limit_row("is.unsorted(x)", "ignores the class", NA, note = "use `is.unsorted(text_key(x))`"),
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

limit_row <- function(call, result, class_kept, needs = NA_character_, note = "") {
  data.frame(call = call, result = result, class_kept = class_kept, needs = needs, note = note)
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
