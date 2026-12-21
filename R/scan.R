#' Find calls whose result depends on the locale
#'
#' Scans R source files for calls that change case by the session's locale
#' or order text by the session's collation, and reports each with the reason.
#' It reads the files with base R's parser (the parse data, not text
#' matching), so a call in a comment or a string is not reported, and a name
#' is found whether it is called, written in backticks, passed as a function
#' (`lapply(x, toupper)`), named in [do.call()], or, for the case functions,
#' named in a string (`match.fun("toupper")`).  Member access such as
#' `x$sort` is not a call.  A call qualified with another package's namespace
#' (`mypkg::sort()`) is not reported.
#'
#' @section What is reported:
#' Reported always:
#'
#' * [toupper()], [tolower()] and [casefold()]: case follows the session's
#'   locale (`LC_CTYPE`).
#' * [rank()] and [xtfrm()]: text is ranked by the session's collation, and
#'   neither has a byte-order option.
#' * [as.factor()] and [as.ordered()]: the levels of text are sorted by the
#'   session's collation.
#' * `vctrs::vec_sort()` and `vctrs::vec_order()`: vctrs orders text with base
#'   R's `order()`, by the session's collation.
#'
#' Reported unless an argument makes the call locale-free:
#'
#' * [sort()], [order()], [sort.int()] and [sort.list()], unless
#'   `method = "radix"` is written in the call (the radix method sorts text by
#'   its bytes).
#' * [factor()] and [ordered()], unless `levels` is given (by name, or as the
#'   second argument).
#' * stringi's case mappers (`stri_trans_toupper()`, `stri_trans_tolower()`,
#'   `stri_trans_totitle()`) and collators (`stri_sort()`, `stri_order()`,
#'   `stri_rank()`, `stri_cmp()`, `stri_compare()`, `stri_cmp_lt()`,
#'   `stri_cmp_le()`, `stri_cmp_gt()`, `stri_cmp_ge()`), unless `locale =` is
#'   a string that names a locale: stringi reads a missing locale, `""`,
#'   `"root"` and `"und"` as its default locale, which is set from the
#'   session's.  A named locale makes the result the same on every machine
#'   with the same ICU version.
#'
#' A name passed as a function, named in [do.call()] or named in a string is
#' reported in every case, since its arguments cannot be read.
#'
#' @section What cannot be judged from the source:
#' Whether a value is text is not known before the code runs, so a call is
#' reported whatever it orders: `sort()` of numbers is reported too, and is
#' excused with its reason.  For the same reason these are not reported,
#' although they follow the session's collation when given text: `<`, `<=`,
#' `>`, `>=`, [min()], [max()], [range()], [pmin()], [pmax()], [median()],
#' [quantile()], [is.unsorted()], [table()], [split()], [tapply()],
#' [merge()] (which sorts its rows by the keys) and [interaction()].  Nor is
#' a function named in a string built at run time, case-insensitive matching
#' in [grepl()], [sub()] and [gsub()], a locale set with [Sys.setlocale()],
#' `dplyr::arrange()` (which uses the C locale unless the option
#' `dplyr.legacy_locale` is set) or stringr's functions (which name the
#' locale `"en"` by default).
#'
#' @section Excuses:
#' A call that is reported but does not depend on the locale (`sort()` of
#' numbers, or a call in the definition of a locale-free helper) is excused by
#' a row of `excuses`: the `file` as it is reported, the function `fn` that
#' holds the call (the target of the top-level assignment that holds it, as
#' `f` in `f <- function(x) ...`; `""` for a call in no assignment), the
#' `call` (the function's name) and the `reason`.  A row excuses
#' every reported call of that name in that function.  A row that excuses
#' nothing is reported as a stale excuse, so the list cannot outlive the code.
#'
#' @param path The files to scan: the root of a package (a directory with a
#'   `DESCRIPTION` file and an `R` directory), whose `R/*.R` files are scanned
#'   and reported as `"R/<file>"`; another directory, whose `*.R` files are
#'   scanned and reported by their names; or the paths of files, reported as
#'   given.
#' @param excuses `NULL`, or a data frame with the character columns `file`,
#'   `fn`, `call` and `reason` (see the section Excuses), as
#'   [locale_excuse()] makes one.
#' @returns `find_locale_calls()`: a data frame with one row for each reported
#'   call and each stale excuse, in the order of the files and lines: `file`,
#'   `line`, `fn`, `call`, `code` (the line of the source) and `why`.  A stale
#'   excuse has `line` and `code` `NA`.  No rows means nothing was found.
#'   `expect_locale_free()`: a testthat expectation that passes when
#'   `find_locale_calls()` finds nothing, and fails listing what it found;
#'   it returns the data frame invisibly.
#'
#'   A `path` that does not exist is an error of class
#'   `localefree_error_path`, a directory without R files one of class
#'   `localefree_error_no_files`, a file R cannot parse one of class
#'   `localefree_error_parse`, and a malformed `excuses` one of class
#'   `localefree_error_excuses`.
#' @family source scanner
#' @export
#' @examples
#' file <- tempfile(fileext = ".R")
#' writeLines(c(
#'   "label <- function(x) toupper(x)",
#'   "ranks <- function(x) sort(x)",
#'   "bytes <- function(x) sort(x, method = 'radix')"
#' ), file)
#' find_locale_calls(file)
#'
#' # Excuse a call that orders numbers.
#' find_locale_calls(file, excuses = locale_excuse(file, "ranks", "sort", "x is numeric"))
#'
#' # In a package's tests:
#' # expect_locale_free(testthat::test_path("..", ".."))
find_locale_calls <- function(path = ".", excuses = NULL) {
  excuses <- check_excuses(excuses)
  files <- scan_targets(path)
  found <- do.call(rbind, c(
    list(empty_flags()),
    lapply(seq_len(nrow(files)), scan_one_file, files = files)
  ))
  excused <- flags_excused(found, excuses)
  stale <- stale_excuses(found, excuses)
  out <- rbind(found[!excused, , drop = FALSE], stale)
  out <- out[text_order(out$file, out$line, out$call), , drop = FALSE]
  row.names(out) <- NULL
  out
}

#' @rdname find_locale_calls
#' @export
expect_locale_free <- function(path = ".", excuses = NULL) {
  rlang::check_installed("testthat", reason = "to use `expect_locale_free()`.")
  found <- find_locale_calls(path, excuses)
  lines <- ifelse(
    is.na(found$line),
    sprintf("%s: %s", found$file, found$why),
    sprintf("%s:%d: %s(): %s\n    %s", found$file, found$line, found$fn, found$code, found$why)
  )
  testthat::expect(
    nrow(found) == 0L,
    paste(c(sprintf("%d locale-dependent calls or stale excuses found:", nrow(found)), lines), collapse = "\n")
  )
  invisible(found)
}

#' Excuse a call that find_locale_calls() reports
#'
#' Makes the rows of the `excuses` argument of [find_locale_calls()] and
#' [expect_locale_free()]: each excuses every reported call of `call` in the
#' function `fn` of `file`.  The arguments are recycled to a common length.
#'
#' @param file The file, as [find_locale_calls()] reports it.
#' @param fn The target of the top-level assignment that holds the call (`""` for
#'   a call in no assignment), as `find_locale_calls()` reports it.
#' @param call The name of the function called (`"sort"`, `"toupper"`).
#' @param reason Why the call does not depend on the locale.
#' @returns A data frame with the columns `file`, `fn`, `call` and `reason`.
#'   Missing or empty values (but an empty `fn`) are an error of class
#'   `localefree_error_excuses`.
#' @family source scanner
#' @export
#' @examples
#' rbind(
#'   locale_excuse("R/a.R", "positions", "order", "integers"),
#'   locale_excuse("R/b.R", "codes", c("sort", "rank"), "numbers")
#' )
locale_excuse <- function(file, fn, call, reason) {
  args <- list(file = file, fn = fn, call = call, reason = reason)
  for (name in names(args)) {
    if (!is.character(args[[name]]) || length(args[[name]]) == 0L) {
      lf_abort(sprintf("`%s` must be a character vector.", name), class = "excuses", argument = name)
    }
  }
  check_excuses(as.data.frame(vctrs::vec_recycle_common(!!!args)))
}

# The rules: the function, its package, when it is reported, and why.
scan_rules <- function() {
  case <- "changes case by the session's locale (LC_CTYPE)"
  collate <- "orders text by the session's collation"
  stringi_case <- "changes case by stringi's default locale, which follows the session's, unless `locale` names one"
  stringi_collate <- "collates by stringi's default locale, which follows the session's, unless `locale` names one"
  rbind(
    scan_rule("toupper", "base", "always", case),
    scan_rule("tolower", "base", "always", case),
    scan_rule("casefold", "base", "always", case),
    scan_rule("sort", "base", "radix", paste(collate, 'unless `method = "radix"`')),
    scan_rule("order", "base", "radix", paste(collate, 'unless `method = "radix"`')),
    scan_rule("sort.int", "base", "radix", paste(collate, 'unless `method = "radix"`')),
    scan_rule("sort.list", "base", "radix", paste(collate, 'unless `method = "radix"`')),
    scan_rule("rank", "base", "always", paste(collate, "(it has no byte-order method)")),
    scan_rule("xtfrm", "base", "always", paste(collate, "(it has no byte-order method)")),
    scan_rule("factor", "base", "levels", "sorts the levels of text by the session's collation unless `levels` is given"),
    scan_rule("ordered", "base", "levels", "sorts the levels of text by the session's collation unless `levels` is given"),
    scan_rule("as.factor", "base", "always", "sorts the levels of text by the session's collation"),
    scan_rule("as.ordered", "base", "always", "sorts the levels of text by the session's collation"),
    scan_rule("stri_trans_toupper", "stringi", "locale", stringi_case),
    scan_rule("stri_trans_tolower", "stringi", "locale", stringi_case),
    scan_rule("stri_trans_totitle", "stringi", "locale", stringi_case),
    scan_rule("stri_sort", "stringi", "locale", stringi_collate),
    scan_rule("stri_order", "stringi", "locale", stringi_collate),
    scan_rule("stri_rank", "stringi", "locale", stringi_collate),
    scan_rule("stri_cmp", "stringi", "locale", stringi_collate),
    scan_rule("stri_compare", "stringi", "locale", stringi_collate),
    scan_rule("stri_cmp_lt", "stringi", "locale", stringi_collate),
    scan_rule("stri_cmp_le", "stringi", "locale", stringi_collate),
    scan_rule("stri_cmp_gt", "stringi", "locale", stringi_collate),
    scan_rule("stri_cmp_ge", "stringi", "locale", stringi_collate),
    scan_rule("vec_sort", "vctrs", "always", "orders text with base R's order(), by the session's collation"),
    scan_rule("vec_order", "vctrs", "always", "orders text with base R's order(), by the session's collation")
  )
}

scan_rule <- function(name, package, unless, why) {
  data.frame(name = name, package = package, unless = unless, why = why)
}

# Names common as variables, which are reported only when called: passed as a
# value, `order` or `factor` is far more often a variable than the function.
scan_not_passed <- c("order", "rank", "factor", "ordered")

# The files to scan, as `path` (read) and `file` (reported).
scan_targets <- function(path) {
  if (!is.character(path) || length(path) == 0L || anyNA(path)) {
    lf_abort("`path` must be a character vector of paths, without missing values.", class = "path")
  }
  if (length(path) == 1L && dir.exists(path)) {
    package <- file.exists(file.path(path, "DESCRIPTION")) && dir.exists(file.path(path, "R"))
    dir <- if (package) file.path(path, "R") else path
    names <- text_sort(list.files(dir, pattern = "[.][Rr]$"))
    if (length(names) == 0L) {
      lf_abort(sprintf("There are no R files in `%s`.", dir), class = "no_files", path = dir)
    }
    return(data.frame(path = file.path(dir, names), file = if (package) paste0("R/", names) else names))
  }
  missing <- path[!file.exists(path) | dir.exists(path)]
  if (length(missing) > 0L) {
    lf_abort(
      c(
        "Every `path` must be a file, or one directory.",
        x = sprintf("Not a file: %s.", paste0("`", missing, "`", collapse = ", "))
      ),
      class = "path",
      path = missing
    )
  }
  data.frame(path = path, file = path)
}

empty_flags <- function() {
  data.frame(
    file = character(), line = integer(), fn = character(), call = character(),
    code = character(), why = character()
  )
}

# The reported calls of file `i` of `files`.
scan_one_file <- function(i, files) {
  lines <- readLines(files$path[i], encoding = "UTF-8", warn = FALSE)
  pd <- parse_data(lines, files$file[i])
  if (is.null(pd)) {
    return(empty_flags())
  }
  rules <- scan_rules()
  sites <- rbind(called_sites(pd, rules), passed_sites(pd, rules), do_call_sites(pd, rules), string_sites(pd, rules))
  if (nrow(sites) == 0L) {
    return(empty_flags())
  }
  data.frame(
    file = files$file[i],
    line = sites$line,
    fn = vapply(sites$id, enclosing_function, character(1L), pd = pd),
    call = sites$call,
    code = trimws(lines[sites$line]),
    why = sites$why
  )
}

parse_data <- function(lines, file) {
  exprs <- tryCatch(
    parse(text = lines, keep.source = TRUE, encoding = "UTF-8"),
    error = function(e) {
      lf_abort(
        c(sprintf("`%s` cannot be parsed as R code.", file), x = conditionMessage(e)),
        class = "parse",
        path = file,
        call = NULL
      )
    }
  )
  pd <- utils::getParseData(exprs, includeText = TRUE)
  if (is.null(pd) || nrow(pd) == 0L) NULL else pd
}

site_rows <- function(id, line, call, why) {
  data.frame(id = id, line = line, call = call, why = why)
}

# Calls of a rule's function, by name or in backticks, not qualified with
# another package and not a member access, whose arguments do not make them
# locale-free.
called_sites <- function(pd, rules) {
  calls <- pd[pd$token == "SYMBOL_FUNCTION_CALL", , drop = FALSE]
  calls$name <- bare_name(calls$text)
  calls <- calls[calls$name %in% rules$name, , drop = FALSE]
  keep <- vapply(seq_len(nrow(calls)), called_site_reported, logical(1L), calls = calls, pd = pd, rules = rules)
  calls <- calls[keep, , drop = FALSE]
  rule <- rules[match(calls$name, rules$name), , drop = FALSE]
  site_rows(calls$id, calls$line1, calls$name, rule$why)
}

called_site_reported <- function(i, calls, pd, rules) {
  id <- calls$id[i]
  rule <- rules[rules$name == calls$name[i], , drop = FALSE]
  if (is_member(pd, id)) {
    return(FALSE)
  }
  package <- namespace_of(pd, id)
  if (!is.na(package) && package != rule$package) {
    return(FALSE)
  }
  call_id <- pd$parent[pd$id == pd$parent[pd$id == id]]
  args <- call_arguments(pd, call_id)
  switch(rule$unless,
    always = TRUE,
    radix = !identical(string_value(args$value[args$name == "method"]), "radix"),
    levels = !("levels" %in% args$name || sum(args$name == "") >= 2L),
    locale = !named_locale(string_value(args$value[args$name == "locale"]))
  )
}

# Whether `locale` (a string from the source, or NA) names a locale that
# stringi does not read as its default.
named_locale <- function(locale) {
  !is.na(locale) && !(text_lower(locale) %in% c("", "root", "und"))
}

# A rule's function passed as a value (`lapply(x, toupper)`), not a member, not
# the target of an assignment, and not one of the names common as variables.
passed_sites <- function(pd, rules) {
  symbols <- pd[pd$token == "SYMBOL", , drop = FALSE]
  symbols$name <- bare_name(symbols$text)
  symbols <- symbols[symbols$name %in% setdiff(rules$name, scan_not_passed), , drop = FALSE]
  keep <- vapply(symbols$id, passed_site_reported, logical(1L), pd = pd, rules = rules)
  symbols <- symbols[keep, , drop = FALSE]
  rule <- rules[match(symbols$name, rules$name), , drop = FALSE]
  why <- paste0(rule$why, "; passed as a function, its arguments cannot be read", recycle0 = TRUE)
  site_rows(symbols$id, symbols$line1, symbols$name, why)
}

passed_site_reported <- function(id, pd, rules) {
  if (is_member(pd, id) || is_assigned(pd, id)) {
    return(FALSE)
  }
  package <- namespace_of(pd, id)
  is.na(package) || package == rules$package[rules$name == bare_name(pd$text[pd$id == id])]
}

# do.call() of a rule's function, by name or as a string.
do_call_sites <- function(pd, rules) {
  calls <- pd[pd$token == "SYMBOL_FUNCTION_CALL" & pd$text == "do.call", , drop = FALSE]
  targets <- vapply(calls$id, do_call_target, character(1L), pd = pd)
  # A target written as a symbol that may be passed is already reported as passed.
  keep <- targets %in% rules$name & !(targets %in% setdiff(rules$name, scan_not_passed) & !do_call_is_string(calls$id, pd))
  calls <- calls[keep, , drop = FALSE]
  targets <- targets[keep]
  rule <- rules[match(targets, rules$name), , drop = FALSE]
  why <- paste0(rule$why, "; called by do.call(), its arguments cannot be read", recycle0 = TRUE)
  site_rows(calls$id, calls$line1, targets, why)
}

# The name do.call() is given as its first argument, a symbol or a string; NA
# for anything else.
do_call_target <- function(id, pd) {
  first <- do_call_first(id, pd)
  if (is.null(first)) NA_character_ else bare_name(first$text)
}

do_call_is_string <- function(ids, pd) {
  vapply(ids, do_call_first_is_string, logical(1L), pd = pd)
}

do_call_first_is_string <- function(id, pd) {
  first <- do_call_first(id, pd)
  !is.null(first) && first$token == "STR_CONST"
}

do_call_first <- function(id, pd) {
  call_id <- pd$parent[pd$id == pd$parent[pd$id == id]]
  exprs <- children(pd, call_id)
  exprs <- exprs$id[exprs$token == "expr"]
  if (length(exprs) < 2L) {
    return(NULL)
  }
  inner <- children(pd, exprs[2L])
  inner <- inner[inner$token %in% c("SYMBOL", "STR_CONST"), , drop = FALSE]
  if (nrow(inner) != 1L) NULL else inner
}

# A string that is exactly the name of a case function (`match.fun("toupper")`,
# `sapply(x, "tolower")`); the ordering names are common string values.
string_sites <- function(pd, rules) {
  case <- rules$name[grepl("upper|lower|casefold|totitle", rules$name)]
  strings <- pd[pd$token == "STR_CONST", , drop = FALSE]
  strings$name <- bare_name(strings$text)
  strings <- strings[strings$name %in% case & !in_do_call_first(strings$id, pd), , drop = FALSE]
  rule <- rules[match(strings$name, rules$name), , drop = FALSE]
  why <- paste0(rule$why, "; named in a string, its arguments cannot be read", recycle0 = TRUE)
  site_rows(strings$id, strings$line1, strings$name, why)
}

# Whether each string is the first argument of a do.call(), which do_call_sites() reports.
in_do_call_first <- function(ids, pd) {
  vapply(ids, string_is_do_call_first, logical(1L), pd = pd)
}

string_is_do_call_first <- function(id, pd) {
  arg_expr <- pd$parent[pd$id == id]
  call_id <- pd$parent[pd$id == arg_expr]
  if (length(call_id) == 0L || call_id == 0L) {
    return(FALSE)
  }
  kids <- children(pd, call_id)
  exprs <- kids$id[kids$token == "expr"]
  if (length(exprs) < 2L || exprs[2L] != arg_expr) {
    return(FALSE)
  }
  head <- children(pd, exprs[1L])
  any(head$token == "SYMBOL_FUNCTION_CALL" & head$text == "do.call")
}

# The arguments of the call expression `call_id`: `name` ("" when positional)
# and `value`, the token of a constant value (its text) or NA.
call_arguments <- function(pd, call_id) {
  kids <- children(pd, call_id)
  # The first expr is the function; the arguments follow the opening bracket.
  open <- which(kids$token == "'('")[1L]
  kids <- kids[seq_len(nrow(kids)) > open & !(kids$token %in% c("')'", "','")), , drop = FALSE]
  names <- character()
  values <- character()
  pending <- ""
  for (k in seq_len(nrow(kids))) {
    token <- kids$token[k]
    if (token == "SYMBOL_SUB" || token == "STR_CONST" && k < nrow(kids) && kids$token[k + 1L] == "EQ_SUB") {
      pending <- bare_name(kids$text[k])
    } else if (token == "expr" || token == "expr_or_assign_or_help") {
      names <- c(names, pending)
      values <- c(values, constant_text(pd, kids$id[k]))
      pending <- ""
    }
  }
  data.frame(name = names, value = values)
}

# The text of a string constant that is the whole of expression `id`, NA otherwise.
constant_text <- function(pd, id) {
  inner <- children(pd, id)
  if (nrow(inner) == 1L && inner$token == "STR_CONST") inner$text else NA_character_
}

# The value of the source text of one string constant, NA for none.
string_value <- function(text) {
  if (length(text) != 1L || is.na(text)) {
    return(NA_character_)
  }
  bare_name(text)
}

children <- function(pd, id) {
  kids <- pd[pd$parent == id, , drop = FALSE]
  kids[order(kids$line1, kids$col1, method = "radix"), , drop = FALSE]
}

# A name without the backticks or quotes around it.
bare_name <- function(text) {
  sub("^([`\"'])(.*)\\1$", "\\2", text)
}

# Whether the symbol `id` follows `$` or `@`.
is_member <- function(pd, id) {
  kids <- children(pd, pd$parent[pd$id == id])
  at <- which(kids$id == id)
  at > 1L && kids$token[at - 1L] %in% c("'$'", "'@'")
}

# The package the symbol `id` is qualified with (`pkg::name`), NA for none.
namespace_of <- function(pd, id) {
  kids <- children(pd, pd$parent[pd$id == id])
  at <- which(kids$id == id)
  if (at > 2L && kids$token[at - 1L] %in% c("NS_GET", "NS_GET_INT")) kids$text[at - 2L] else NA_character_
}

# Whether the symbol `id` is the target of an assignment (`sort <- TRUE`).
is_assigned <- function(pd, id) {
  expr <- pd$parent[pd$id == id]
  assignment <- pd$parent[pd$id == expr]
  if (length(assignment) == 0L || assignment == 0L) {
    return(FALSE)
  }
  kids <- children(pd, assignment)
  exprs <- kids$id[kids$token == "expr"]
  (any(kids$token %in% c("LEFT_ASSIGN", "EQ_ASSIGN")) && identical(exprs[1L], expr)) ||
    (any(kids$token == "RIGHT_ASSIGN") && identical(exprs[length(exprs)], expr))
}

# The name of the top-level function that holds token `id`: the target of the
# top-level assignment it is in (`f` in `f <- function(x) ...`, `lst$f` in
# `lst$f <- ...`), "" for code that is in no assignment.
enclosing_function <- function(id, pd) {
  current <- id
  top <- id
  while (current != 0L) {
    top <- current
    current <- pd$parent[pd$id == current]
  }
  kids <- children(pd, top)
  if (!any(kids$token %in% c("LEFT_ASSIGN", "EQ_ASSIGN"))) {
    return("")
  }
  bare_name(pd$text[pd$id == kids$id[kids$token == "expr"][1L]])
}

check_excuses <- function(excuses) {
  if (is.null(excuses)) {
    return(data.frame(file = character(), fn = character(), call = character(), reason = character()))
  }
  columns <- c("file", "fn", "call", "reason")
  if (!is.data.frame(excuses) || !all(columns %in% names(excuses))) {
    lf_abort(
      "`excuses` must be a data frame with the columns `file`, `fn`, `call` and `reason`.",
      class = "excuses"
    )
  }
  for (column in columns) {
    value <- excuses[[column]]
    blank <- if (column == "fn") is.na(value) else is.na(value) | !nzchar(trimws(value))
    if (!is.character(value) || any(blank)) {
      lf_abort(
        sprintf("`excuses$%s` must be text without missing%s values.", column, if (column == "fn") "" else " or empty"),
        class = "excuses",
        argument = column
      )
    }
  }
  excuses[columns]
}

flags_excused <- function(found, excuses) {
  paste(found$file, found$fn, found$call, sep = "\r") %in% paste(excuses$file, excuses$fn, excuses$call, sep = "\r")
}

stale_excuses <- function(found, excuses) {
  used <- paste(excuses$file, excuses$fn, excuses$call, sep = "\r") %in% paste(found$file, found$fn, found$call, sep = "\r")
  stale <- excuses[!used, , drop = FALSE]
  data.frame(
    file = stale$file,
    line = rep(NA_integer_, nrow(stale)),
    fn = stale$fn,
    call = stale$call,
    code = rep(NA_character_, nrow(stale)),
    why = sprintf(
      "stale excuse: %s holds no reported call of %s() (the excuse says: %s)",
      ifelse(nzchar(stale$fn), paste0(stale$fn, "()"), "the top level"), stale$call, stale$reason
    )
  )
}
