#' Find calls whose result depends on the locale
#'
#' Scans R source files for calls that change case by the session's locale
#' or order text by the session's collation, and reports each with the reason.
#' It reads the files with base R's parser (the parse data, not text
#' matching), so a call in a comment, a roxygen `@examples` block or a string
#' is not reported, and a name is found whether it is called, written in
#' backticks or as a string (`"sort"(x)`), passed as a function
#' (`lapply(x, toupper)`), named in [do.call()], or named in a string (see
#' below).  Member access such as
#' `x$sort` is not a call.  A call qualified with another package's namespace
#' (`mypkg::sort()`) is not reported.
#'
#' @section Rule groups:
#' `rules` selects the groups to look for.  By default only `"case"` is looked
#' for: calls that order text, make factors of it or collate it are **not**
#' reported unless their groups are named.  `rules = "all"` looks for every
#' group, including any group a later version adds; a package can also adopt
#' the groups one at a time by naming them.
#'
#' * `"case"` (the default): [toupper()], [tolower()] and [casefold()], whose
#'   case follows the session's locale (`LC_CTYPE`), and stringi's case
#'   mappers (`stri_trans_toupper()`, `stri_trans_tolower()`,
#'   `stri_trans_totitle()`) unless the locale is a string that names one
#'   (`locale =`, or the second argument of `stri_trans_toupper()` and
#'   `stri_trans_tolower()`): stringi reads a missing locale, `""`, `"root"`
#'   and `"und"` as its default locale, which is set from the session's.  A
#'   call of base R's case functions whose text is a literal of ASCII letters
#'   other than `i` and `I` (`toupper("abc")`) is not reported: those are the
#'   only ASCII letters a locale maps otherwise (Turkish and Azeri map `i` to
#'   the dotted capital I and `I` to the dotless i).
#' * `"sort"`: [sort()], [order()], [sort.int()], [sort.list()] and
#'   `sort_by()` (R 4.4 and later), unless the radix method is written in the
#'   call (`method = "radix"`, a prefix of it as `match.arg()` reads it, or
#'   `c("radix")`): the radix method sorts text by its bytes.  [rank()] and
#'   [xtfrm()] always: neither has a byte-order method.
#' * `"factor"`: [factor()] and [ordered()] unless `levels` is given (by name,
#'   or as the second argument), and [as.factor()] and [as.ordered()] always:
#'   the levels of text are sorted by the session's collation.
#' * `"stringi"`: stringi's collators (`stri_sort()`, `stri_order()`,
#'   `stri_rank()`, `stri_cmp()`, `stri_compare()`, `stri_cmp_lt()`,
#'   `stri_cmp_le()`, `stri_cmp_gt()`, `stri_cmp_ge()`) unless `locale =` is a
#'   string that names a locale, for the same reason.  A named locale makes
#'   the result the same on every machine with the same ICU version.
#' * `"vctrs"`: `vctrs::vec_sort()` and `vctrs::vec_order()`, which order text
#'   with base R's `order()`, by the session's collation.
#'
#' A name passed as a function, or named in [do.call()], is reported whatever
#' its arguments, since they cannot be read.  A string that is exactly one of
#' the names is reported anywhere for the case functions (`match.fun("toupper")`)
#' and, for the others, whose names are common string values (`"sort"`,
#' `"order"`), where it is an argument of a function that takes a function
#' (`lapply(x, "sort")`, `match.fun("order")`, `get("rank")`).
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
#' a row of `excuses`, made with [locale_excuse()]: the `file` as it is
#' reported, the function `fn` that holds the call, the `call` (the function's
#' name), the `reason`, and `n`, how many calls of that name the function
#' holds.  While the function holds exactly `n` of them they are excused; when
#' it holds more or fewer, every one is reported again, so a call added to an
#' excused function is seen.  A row that excuses nothing is reported as a
#' stale excuse, so the list cannot outlive the code; a row for a function
#' that no selected group looks for is ignored, and a row whose `call` is not
#' a function the scanner looks for in any group (a misspelling) is an
#' error.
#'
#' @section Files:
#' Files are read as UTF-8; a file that is not is an error.  A directory is not
#' scanned recursively.  Only `.R` and `.r` files are scanned; an R Markdown or
#' Quarto document given by name is an error, as is a file holding a NUL
#' byte.  A file given more than once, under any spelling of its path (`a.R`,
#' `./a.R`, `sub/../a.R`, an absolute path), is scanned once and reported
#' under the spelling that comes first in the order given: two paths are one
#' file when [normalizePath()] returns the same path for both.  Letter case is
#' not folded: where a platform's `normalizePath()` does not return the case
#' the file has on disk, two case spellings of one file count as two files and
#' its calls are reported twice, which is safer than taking two files for one.
#' A file is reported by its path as given, with forward slashes and without
#' `./` steps; `dir/../` is kept, since `dir` may be a link.
#'
#' An excuse names a file as the scan reports it, so it follows the spelling:
#' an excuse for `a.R` does not match the file given as `sub/../a.R`, or given
#' first by its absolute path.  Scan a package the same way each time (its
#' root, or its `R` directory).  The result is in
#' the byte order of the file names and then by line, whatever order the files
#' were given in.
#'
#' @param path The files to scan: the root of a package (a directory with a
#'   `DESCRIPTION` file and an `R` directory), whose `R/*.R` files are scanned
#'   and reported as `"R/<file>"`; another directory, whose `*.R` files are
#'   scanned and reported by their names; or the paths of `.R` files, reported
#'   as given, with forward slashes and without `./` steps.
#' @param excuses `NULL`, or a data frame as [locale_excuse()] makes one (the
#'   columns `file`, `fn`, `call` and `reason`, and `n`, 1 where it is
#'   missing).
#' @param rules The rule groups to look for: `"case"` (the default), any of
#'   `"case"`, `"sort"`, `"factor"`, `"stringi"` and `"vctrs"`, or `"all"`
#'   (see the section Rule groups).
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
#'   `localefree_error_no_files`, a file that is not an R file one of class
#'   `localefree_error_file_type`, a file that is not UTF-8 one of class
#'   `localefree_error_encoding`, a file R cannot parse one of class
#'   `localefree_error_parse`, a malformed `excuses` one of class
#'   `localefree_error_excuses`, and a bad `rules` one of class
#'   `localefree_error_rules`.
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
#' numeric <- locale_excuse(file, "ranks", "sort", "x is numeric")
#' find_locale_calls(file, excuses = numeric, rules = "all")
#'
#' # Every group, so the sort() calls too.
#' find_locale_calls(file, rules = "all")
#'
#' # In a package's tests:
#' # expect_locale_free(testthat::test_path("..", ".."))
#' # expect_locale_free(testthat::test_path("..", ".."), excuses, rules = "all")
find_locale_calls <- function(path = ".", excuses = NULL, rules = "case") {
  rules <- check_rules(rules)
  excuses <- check_excuses(excuses)
  unknown <- setdiff(excuses$call, scan_rules()$name)
  if (length(unknown) > 0L) {
    lf_abort(
      c(
        sprintf(
          "An excuse names a function the scanner never reports: %s.",
          paste0("`", unknown, "`", collapse = ", ")
        ),
        i = "`call` is the name of a function the scanner looks for, such as \"sort\" or \"toupper\"."
      ),
      class = "excuses",
      unknown = unknown
    )
  }
  files <- scan_targets(path)
  selected <- scan_rules()
  selected <- selected[selected$group %in% rules, , drop = FALSE]
  found <- do.call(rbind, c(
    list(empty_flags()),
    lapply(seq_len(nrow(files)), scan_one_file, files = files, rules = selected)
  ))
  # An excuse for a function no selected group looks for has nothing to excuse.
  excuses <- excuses[excuses$call %in% selected$name, , drop = FALSE]
  out <- rbind(apply_excuses(found, excuses), stale_excuses(found, excuses))
  out <- out[lf_order(out$file, out$line, out$call), , drop = FALSE]
  row.names(out) <- NULL
  out
}

#' @rdname find_locale_calls
#' @export
expect_locale_free <- function(path = ".", excuses = NULL, rules = "case") {
  rlang::check_installed("testthat", reason = "to use `expect_locale_free()`.")
  found <- find_locale_calls(path, excuses, rules)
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

#' Excuse calls that find_locale_calls() reports
#'
#' Makes the rows of the `excuses` argument of [find_locale_calls()] and
#' [expect_locale_free()].  A row excuses the calls of `call` in the function
#' `fn` of `file` while that function holds exactly `n` of them; when it holds
#' more or fewer, every one of them is reported again, so that a new call added
#' to an excused function is looked at.  The arguments are recycled to a
#' common length; a length of zero gives no excuses.
#'
#' @section Which function holds a call:
#' `fn` is the target of the top-level assignment that holds the call: `f` in
#' `f <- function(x) ...`, and `lst$f` in `lst$f <- function(x) ...`.  A
#' function defined as a named argument inside that assignment is added after
#' a `$`: the method `f` of `X <- R6::R6Class("X", public = list(f = function()
#' ...))` is `X$f`, and so is `f` in `X <- list(f = function() ...)`.  A call in
#' `setMethod()`, `setGeneric()`, `setReplaceMethod()` or `setValidity()` at
#' the top level is held by that call with its first two arguments as written,
#' such as `setMethod("show", "myclass")`.  Anything else at the top level, in
#' `local()` among them, is `""`; give such code a function of its own to
#' excuse it precisely.
#'
#' @param file The file, as [find_locale_calls()] reports it (`./a.R` and
#'   `a.R` are the same file).  The report follows the spelling of the path
#'   the scan was given, so an excuse matches only a scan given the file the
#'   same way (see the section Files of [find_locale_calls()]).
#' @param fn The function that holds the call, as [find_locale_calls()]
#'   reports it (see the section below).
#' @param call The name of the function called (`"sort"`, `"toupper"`).
#' @param reason Why the calls do not depend on the locale.
#' @param n How many calls of `call` the function holds, a whole number from
#'   1 to the largest integer.
#' @returns A data frame with the columns `file`, `fn`, `call`, `reason` and
#'   `n`.  A value that is not text (or for `n` a count), a missing or empty
#'   value (but an empty `fn`), or lengths that do not recycle, are an error of
#'   class `localefree_error_excuses`.
#' @family source scanner
#' @export
#' @examples
#' rbind(
#'   locale_excuse("R/a.R", "positions", "order", "integers"),
#'   locale_excuse("R/b.R", "codes", c("sort", "rank"), "numbers", n = c(2, 1))
#' )
locale_excuse <- function(file, fn, call, reason, n = 1L) {
  args <- list(file = file, fn = fn, call = call, reason = reason, n = n)
  for (name in names(args)) {
    ok <- if (name == "n") is.numeric(args[[name]]) else is.character(args[[name]])
    if (!ok) {
      lf_abort(
        sprintf("`%s` must be %s.", name, if (name == "n") "a count" else "a character vector"),
        class = "excuses",
        argument = name
      )
    }
  }
  sizes <- lengths(args)
  size <- if (any(sizes == 0L)) 0L else max(sizes)
  if (!all(sizes %in% c(1L, size))) {
    lf_abort(
      sprintf("The arguments must have length 1 or one common length, not %s.", paste(sizes, collapse = ", ")),
      class = "excuses"
    )
  }
  check_excuses(as.data.frame(lapply(args, rep_len, length.out = size)))
}

# The rule groups, in the order they are documented.
scan_groups <- c("case", "sort", "factor", "stringi", "vctrs")

# The rules: the function, its package, its group, when it is reported, and
# why.  `locale_at` is the position of a stringi mapper's `locale` argument.
scan_rules <- function() {
  case <- "changes case by the session's locale (LC_CTYPE)"
  collate <- "orders text by the session's collation"
  radix <- paste(collate, 'unless `method = "radix"`')
  stringi_case <- "changes case by stringi's default locale, which follows the session's, unless `locale` names one"
  stringi_collate <- "collates by stringi's default locale, which follows the session's, unless `locale` names one"
  levels <- "sorts the levels of text by the session's collation unless `levels` is given"
  vctrs <- "orders text with base R's order(), by the session's collation"
  rbind(
    scan_rule("toupper", "base", "case", "literal", case),
    scan_rule("tolower", "base", "case", "literal", case),
    scan_rule("casefold", "base", "case", "literal", case),
    scan_rule("sort", "base", "sort", "radix", radix),
    scan_rule("order", "base", "sort", "radix", radix),
    scan_rule("sort.int", "base", "sort", "radix", radix),
    scan_rule("sort.list", "base", "sort", "radix", radix),
    scan_rule("sort_by", "base", "sort", "radix", radix),
    scan_rule("rank", "base", "sort", "always", paste(collate, "(it has no byte-order method)")),
    scan_rule("xtfrm", "base", "sort", "always", paste(collate, "(it has no byte-order method)")),
    scan_rule("factor", "base", "factor", "levels", levels),
    scan_rule("ordered", "base", "factor", "levels", levels),
    scan_rule("as.factor", "base", "factor", "always", "sorts the levels of text by the session's collation"),
    scan_rule("as.ordered", "base", "factor", "always", "sorts the levels of text by the session's collation"),
    scan_rule("stri_trans_toupper", "stringi", "case", "locale", stringi_case, locale_at = 2L),
    scan_rule("stri_trans_tolower", "stringi", "case", "locale", stringi_case, locale_at = 2L),
    scan_rule("stri_trans_totitle", "stringi", "case", "locale", stringi_case),
    scan_rule("stri_sort", "stringi", "stringi", "locale", stringi_collate),
    scan_rule("stri_order", "stringi", "stringi", "locale", stringi_collate),
    scan_rule("stri_rank", "stringi", "stringi", "locale", stringi_collate),
    scan_rule("stri_cmp", "stringi", "stringi", "locale", stringi_collate),
    scan_rule("stri_compare", "stringi", "stringi", "locale", stringi_collate),
    scan_rule("stri_cmp_lt", "stringi", "stringi", "locale", stringi_collate),
    scan_rule("stri_cmp_le", "stringi", "stringi", "locale", stringi_collate),
    scan_rule("stri_cmp_gt", "stringi", "stringi", "locale", stringi_collate),
    scan_rule("stri_cmp_ge", "stringi", "stringi", "locale", stringi_collate),
    scan_rule("vec_sort", "vctrs", "vctrs", "always", vctrs),
    scan_rule("vec_order", "vctrs", "vctrs", "always", vctrs)
  )
}

scan_rule <- function(name, package, group, unless, why, locale_at = NA_integer_) {
  data.frame(name = name, package = package, group = group, unless = unless, why = why, locale_at = locale_at)
}

# The groups `rules` names: "all" is every group in scan_groups.
check_rules <- function(rules, call = rlang::caller_env()) {
  if (identical(rules, "all")) {
    return(scan_groups)
  }
  valid <- is.character(rules) && length(rules) > 0L && !anyNA(rules) && anyDuplicated(rules) == 0L &&
    all(rules %in% scan_groups)
  if (!valid) {
    lf_abort(
      sprintf(
        "`rules` must be \"all\", or name one or more of the groups %s, without repeats.",
        paste0('"', scan_groups, '"', collapse = ", ")
      ),
      class = "rules",
      call = call
    )
  }
  rules
}

# Names common as variables, which are reported only when called: passed as a
# value, `order` or `factor` is far more often a variable than the function.
scan_not_passed <- c("order", "rank", "factor", "ordered")

# Functions that take a function, so that a string naming one of the rules'
# functions among their arguments is that function: `lapply(x, "sort")`.
scan_takes_function <- c(
  "match.fun", "get", "get0", "lapply", "sapply", "vapply", "mapply", "Map", "Reduce", "Filter", "Find",
  "Position", "apply", "tapply", "outer", "Vectorize", "aggregate", "ave", "by", "rapply", "eapply"
)

# The files to scan, as `path` (read) and `file` (reported).
scan_targets <- function(path, call = rlang::caller_env()) {
  if (!is.character(path) || length(path) == 0L || anyNA(path)) {
    lf_abort("`path` must be a character vector of paths, without missing values.", class = "path", call = call)
  }
  if (length(path) == 1L && dir.exists(path)) {
    package <- file.exists(file.path(path, "DESCRIPTION")) && dir.exists(file.path(path, "R"))
    dir <- if (package) file.path(path, "R") else path
    names <- list.files(dir, pattern = "[.][Rr]$")
    # A subdirectory whose name ends in .R is not a file.
    names <- lf_sort(names[!dir.exists(file.path(dir, names))])
    if (length(names) == 0L) {
      lf_abort(sprintf("There are no R files in `%s`.", dir), class = "no_files", path = dir, call = call)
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
      path = missing,
      call = call
    )
  }
  other <- path[!grepl("[.][Rr]$", path)]
  if (length(other) > 0L) {
    lf_abort(
      c(
        "Only R source files (`.R` or `.r`) can be scanned.",
        x = sprintf("Not an R file: %s.", paste0("`", other, "`", collapse = ", ")),
        i = "An R Markdown or Quarto document holds R code in chunks; scan the R files it sources."
      ),
      class = "file_type",
      path = other,
      call = call
    )
  }
  # One file under two spellings is scanned once, under the first given:
  # files are the same when normalizePath() resolves them to one path.
  keep <- !duplicated(file_identity(path))
  data.frame(path = path[keep], file = file_label(path[keep]))
}

# A path as it is reported and matched: forward slashes and without "./"
# steps, so that "./a.R" and "a.R" are labelled alike.  Only the text is
# changed, and "dir/../" is kept, since "dir" may be a link: the label is the
# path as given, the same on every machine.
file_label <- function(path) {
  label <- gsub("\\\\", "/", path)
  label <- gsub("/+", "/", label)
  repeat {
    shorter <- sub("(^|/)\\./", "\\1", label)
    if (identical(shorter, label)) {
      return(label)
    }
    label <- shorter
  }
}

# What makes two paths one file: the same path from normalizePath(), compared
# as it is.  No case is folded: a file system may hold two names that a fold
# makes equal ("ss.R" and the sharp s), and missing one of two files is worse
# than reporting one file's calls twice.
file_identity <- function(path) {
  normalizePath(path, winslash = "/", mustWork = TRUE)
}

empty_flags <- function() {
  data.frame(
    file = character(), line = integer(), fn = character(), call = character(),
    code = character(), why = character()
  )
}

# The reported calls of file `i` of `files`.
scan_one_file <- function(i, files, rules) {
  bytes <- readBin(files$path[i], "raw", n = file.size(files$path[i]))
  if (any(bytes == as.raw(0L))) {
    lf_abort(
      c(
        sprintf("`%s` is not text: it holds a NUL byte.", files$file[i]),
        i = "Sources are read as UTF-8 text."
      ),
      class = "encoding",
      path = files$file[i],
      call = NULL
    )
  }
  lines <- readLines(files$path[i], encoding = "UTF-8", warn = FALSE)
  pd <- parse_data(lines, files$file[i])
  if (is.null(pd) || nrow(rules) == 0L) {
    return(empty_flags())
  }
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
  bad <- which(!validUTF8(lines))
  if (length(bad) > 0L) {
    lf_abort(
      c(
        sprintf("`%s` is not UTF-8 text.", file),
        x = sprintf("Line %d is not valid UTF-8.", bad[1L]),
        i = "Sources are read as UTF-8; convert the file, for example with `iconv()`."
      ),
      class = "encoding",
      path = file,
      call = NULL
    )
  }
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
  # includeText = NA keeps terminal token text without building text for every
  # non-terminal node; non-terminal text is read on demand with getParseText().
  pd <- utils::getParseData(exprs, includeText = NA)
  if (is.null(pd) || nrow(pd) == 0L) NULL else index_parse_data(pd)
}

# Precompute constant-time lookups on a non-empty parse data frame: row index
# by token id, and child row indices in source order by parent id.
index_parse_data <- function(pd) {
  max_id <- max(pd$id, pd$parent)
  row_by_id <- integer(max_id)
  row_by_id[pd$id] <- seq_len(nrow(pd))
  ord <- order(pd$line1, pd$col1, method = "radix")
  parents <- pd$parent[ord]
  pos <- parents > 0L
  by_parent <- vector("list", max_id)
  if (any(pos)) {
    grouped <- split(ord[pos], parents[pos])
    by_parent[as.integer(names(grouped))] <- grouped
  }
  attr(pd, "lf_index") <- list(
    row = row_by_id,
    children = by_parent,
    roots = ord[parents == 0L]
  )
  pd
}

# Row index of token `id` in `pd`, or NA_integer_ when `id` is not present.
row_of <- function(pd, id) {
  if (length(id) != 1L || is.na(id) || id < 1L) {
    return(NA_integer_)
  }
  idx <- attr(pd, "lf_index", exact = TRUE)
  if (id > length(idx$row)) {
    return(NA_integer_)
  }
  row <- idx$row[id]
  if (row == 0L) NA_integer_ else row
}

# Parent id of token `id` (0L for a top-level expression).
parent_of <- function(pd, id) {
  pd$parent[row_of(pd, id)]
}

# Row indices of the children of `id` in `pd`, ordered by source position.
child_rows <- function(pd, id) {
  if (length(id) != 1L || is.na(id)) {
    return(integer())
  }
  idx <- attr(pd, "lf_index", exact = TRUE)
  if (id > 0L && id <= length(idx$children)) {
    rows <- idx$children[[id]]
    if (is.null(rows)) integer() else rows
  } else if (id == 0L) {
    idx$roots
  } else {
    integer()
  }
}

# Source text of tokens `ids`, fetched from the srcfile when `pd$text` leaves
# non-terminal nodes empty.
parse_text <- function(pd, ids) {
  rows <- vapply(ids, row_of, integer(1L), pd = pd)
  text <- pd$text[rows]
  missing <- !is.na(rows) & !nzchar(text)
  if (any(missing)) {
    text[missing] <- utils::getParseText(pd, ids[missing])
  }
  text
}

# Source text of a STR_CONST token at `row`.  With includeText = NA the parser
# abbreviates a long string literal to a placeholder that starts with "[",
# which getParseText() replaces with the literal read from the source.
string_token_text <- function(pd, row) {
  text <- pd$text[row]
  if (startsWith(text, "[")) utils::getParseText(pd, pd$id[row]) else text
}

site_rows <- function(id, line, call, why) {
  data.frame(id = id, line = line, call = call, why = why)
}

# Calls of a rule's function, by name or in backticks, not qualified with
# another package and not a member access, whose arguments do not make them
# locale-free.
called_sites <- function(pd, rules) {
  rows <- which(pd$token == "SYMBOL_FUNCTION_CALL" | pd$token == "STR_CONST")
  names <- bare_name(pd$text[rows])
  matched <- names %in% rules$name
  rows <- rows[matched]
  names <- names[matched]
  if (length(rows) > 0L) {
    is_str <- pd$token[rows] == "STR_CONST"
    if (any(is_str)) {
      str_head <- vapply(pd$id[rows[is_str]], is_token_call_head, logical(1L), pd = pd)
      keep_cand <- !is_str
      keep_cand[is_str] <- str_head
      rows <- rows[keep_cand]
      names <- names[keep_cand]
    }
  }
  calls <- pd[rows, , drop = FALSE]
  calls$name <- names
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
  if (rule$unless == "always") {
    return(TRUE)
  }
  call_id <- parent_of(pd, parent_of(pd, id))
  args <- call_arguments(pd, call_id)
  switch(rule$unless,
    literal = !safe_case_literal(argument_value(args, "x", 1L)),
    radix = !is_radix(argument_value(args, "method", NA_integer_)),
    levels = !("levels" %in% args$name || sum(args$name == "") >= 2L),
    locale = !named_locale(argument_value(args, "locale", rule$locale_at))
  )
}

# The value of the string constant given for argument `name`, by name or (when
# `position` is not NA) as the `position`-th argument without a name; NA when
# it is not a string constant.
argument_value <- function(args, name, position) {
  value <- args$value[args$name == name]
  if (length(value) == 0L && !is.na(position)) {
    value <- args$value[args$name == ""][position]
  }
  if (length(value) != 1L || is.na(value)) NA_character_ else value
}

# Whether `method` names the radix method, as match.arg() reads it: "radix"
# or a prefix of it ("r", "ra"), no other method beginning with "r".
is_radix <- function(method) {
  !is.na(method) && nzchar(method) && startsWith("radix", method)
}

# Whether the text a case function is given is a literal whose case is the
# same in every locale: ASCII without the letters i and I, the only ASCII
# letters a locale maps otherwise (Turkish and Azeri map i to the dotted
# capital I, U+0130, and I to the dotless i, U+0131).
safe_case_literal <- function(text) {
  !is.na(text) && all(utf8ToInt(text) < 128L) && !grepl("[iI]", text)
}

# Whether `locale` (a string from the source, or NA) names a locale that
# stringi does not read as its default.
named_locale <- function(locale) {
  !is.na(locale) && !(lf_tolower(locale) %in% c("", "root", "und"))
}

# A rule's function passed as a value (`lapply(x, toupper)`), not a member, not
# the target of an assignment, and not one of the names common as variables.
passed_sites <- function(pd, rules) {
  rows <- which(pd$token == "SYMBOL")
  names <- bare_name(pd$text[rows])
  matched <- names %in% setdiff(rules$name, scan_not_passed)
  rows <- rows[matched]
  names <- names[matched]
  keep <- vapply(pd$id[rows], passed_site_reported, logical(1L), pd = pd, rules = rules)
  rows <- rows[keep]
  names <- names[keep]
  rule <- rules[match(names, rules$name), , drop = FALSE]
  why <- paste0(rule$why, "; passed as a function, its arguments cannot be read", recycle0 = TRUE)
  site_rows(pd$id[rows], pd$line1[rows], names, why)
}

passed_site_reported <- function(id, pd, rules) {
  if (is_member(pd, id) || is_assigned(pd, id)) {
    return(FALSE)
  }
  package <- namespace_of(pd, id)
  is.na(package) || package == rules$package[rules$name == bare_name(pd$text[row_of(pd, id)])]
}

# do.call() of a rule's function, by name or as a string.
do_call_sites <- function(pd, rules) {
  rows <- which(pd$token == "SYMBOL_FUNCTION_CALL" & pd$text == "do.call")
  if (length(rows) == 0L) {
    return(site_rows(integer(), integer(), character(), character()))
  }
  ids <- pd$id[rows]
  targets <- vapply(ids, do_call_target, character(1L), pd = pd)
  # A target written as a symbol that may be passed is already reported as passed.
  passed <- targets %in% setdiff(rules$name, scan_not_passed) & !do_call_is_string(ids, pd)
  keep <- targets %in% rules$name & !passed
  rows <- rows[keep]
  targets <- targets[keep]
  rule <- rules[match(targets, rules$name), , drop = FALSE]
  why <- paste0(rule$why, "; called by do.call(), its arguments cannot be read", recycle0 = TRUE)
  site_rows(pd$id[rows], pd$line1[rows], targets, why)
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
  call_id <- parent_of(pd, parent_of(pd, id))
  rows <- child_rows(pd, call_id)
  exprs <- pd$id[rows[pd$token[rows] == "expr"]]
  if (length(exprs) < 2L) {
    return(NULL)
  }
  inner_rows <- child_rows(pd, exprs[2L])
  inner_rows <- inner_rows[pd$token[inner_rows] %in% c("SYMBOL", "STR_CONST")]
  if (length(inner_rows) != 1L) {
    return(NULL)
  }
  out <- pd[inner_rows, , drop = FALSE]
  attr(out, "lf_index") <- NULL
  out
}

# A string that is exactly the name of a rule's function: anywhere for the case
# functions (`match.fun("toupper")`, `sapply(x, "tolower")`), and for the
# others, whose names are common string values ("sort", "order"), where a
# function that takes a function is given it (`lapply(x, "sort")`).
string_sites <- function(pd, rules) {
  case <- rules$name[grepl("upper|lower|casefold|totitle", rules$name)]
  rows <- which(pd$token == "STR_CONST")
  names <- bare_name(pd$text[rows])
  in_rules <- names %in% rules$name
  rows <- rows[in_rules]
  names <- names[in_rules]
  if (length(rows) > 0L) {
    is_case <- names %in% case
    named <- is_case
    other <- !is_case
    if (any(other)) {
      named[other] <- vapply(pd$id[rows[other]], string_given_as_function, logical(1L), pd = pd)
    }
    rows <- rows[named]
    names <- names[named]
  }
  # A string that is the function of a call is reported as a call.
  if (length(rows) > 0L) {
    head <- vapply(pd$id[rows], is_token_call_head, logical(1L), pd = pd)
    rows <- rows[!head]
    names <- names[!head]
  }
  if (length(rows) > 0L) {
    keep <- !in_do_call_first(pd$id[rows], pd)
    rows <- rows[keep]
    names <- names[keep]
  }
  rule <- rules[match(names, rules$name), , drop = FALSE]
  why <- paste0(rule$why, "; named in a string, its arguments cannot be read", recycle0 = TRUE)
  site_rows(pd$id[rows], pd$line1[rows], names, why)
}

# Whether token `id` is inside the function expression of a call
# (`"sort"` in `"sort"(x)`).
is_token_call_head <- function(pd, id) {
  parent <- parent_of(pd, id)
  parent_row <- row_of(pd, parent)
  if (is.na(parent_row)) {
    return(FALSE)
  }
  grand <- pd$parent[parent_row]
  identical(call_head_id(grand, pd), parent)
}

call_head_id <- function(call_id, pd) {
  rows <- child_rows(pd, call_id)
  tokens <- pd$token[rows]
  at <- match("'('", tokens)
  if (is.na(at) || at < 2L || tokens[at - 1L] != "expr") NA_integer_ else pd$id[rows[at - 1L]]
}

# Whether the string `id` is an argument of a call of a function that takes a
# function.
string_given_as_function <- function(id, pd) {
  call_id <- parent_of(pd, parent_of(pd, id))
  if (call_id == 0L) {
    return(FALSE)
  }
  call_kids <- child_rows(pd, call_id)
  head_rows <- child_rows(pd, pd$id[call_kids[1L]])
  any(pd$token[head_rows] == "SYMBOL_FUNCTION_CALL" & pd$text[head_rows] %in% scan_takes_function)
}

# Whether each string is the first argument of a do.call(), which do_call_sites() reports.
in_do_call_first <- function(ids, pd) {
  vapply(ids, string_is_do_call_first, logical(1L), pd = pd)
}

string_is_do_call_first <- function(id, pd) {
  arg_expr <- parent_of(pd, id)
  call_id <- parent_of(pd, arg_expr)
  if (call_id == 0L) {
    return(FALSE)
  }
  kids <- child_rows(pd, call_id)
  exprs <- pd$id[kids[pd$token[kids] == "expr"]]
  if (length(exprs) < 2L || exprs[2L] != arg_expr) {
    return(FALSE)
  }
  head_rows <- child_rows(pd, exprs[1L])
  any(pd$token[head_rows] == "SYMBOL_FUNCTION_CALL" & pd$text[head_rows] == "do.call")
}

# The arguments of the call expression `call_id`: `name` ("" when positional)
# and `value`, the token of a constant value (its text) or NA.
call_arguments <- function(pd, call_id) {
  rows <- child_rows(pd, call_id)
  tokens <- pd$token[rows]
  # The first expr is the function; the arguments follow the opening bracket.
  open <- match("'('", tokens)
  rows <- rows[seq_along(rows) > open & !(tokens %in% c("')'", "','"))]
  tokens <- pd$token[rows]
  names <- character()
  values <- character()
  pending <- ""
  n <- length(rows)
  for (k in seq_len(n)) {
    token <- tokens[k]
    if (token == "SYMBOL_SUB" || token == "STR_CONST" && k < n && tokens[k + 1L] == "EQ_SUB") {
      pending <- bare_name(pd$text[rows[k]])
    } else if (token == "expr" || token == "expr_or_assign_or_help") {
      names <- c(names, pending)
      values <- c(values, constant_text(pd, pd$id[rows[k]]))
      pending <- ""
    }
  }
  data.frame(name = names, value = values)
}

# The value of a string constant that is the whole of expression `id`, or
# the one argument of c() there (`c("radix")`), NA otherwise.
constant_text <- function(pd, id) {
  rows <- child_rows(pd, id)
  if (length(rows) == 1L && pd$token[rows] == "STR_CONST") {
    return(string_constant(string_token_text(pd, rows)))
  }
  head_rows <- if (length(rows) == 4L && pd$token[rows[1L]] == "expr") child_rows(pd, pd$id[rows[1L]]) else integer()
  if (length(head_rows) == 1L && identical(pd$text[head_rows], "c") && pd$token[rows[3L]] == "expr") {
    return(constant_text(pd, pd$id[rows[3L]]))
  }
  NA_character_
}

# The value of the source text of one string constant, its escapes read, or NA
# where the value is not text whatever the locale: bytes beyond ASCII written
# as `\x` or octal escapes, whose meaning depends on the session's encoding.
# Parsing a single string token runs no code.  The token is UTF-8, as the
# source is; without `encoding`, a parse in a session whose locale is not UTF-8
# turns each character beyond ASCII into an ASCII escape such as "<U+00E9>",
# and with it R still does so where a byte escape follows such a character.
string_constant <- function(token) {
  if (any(utf8ToInt(token) >= 128L) && grepl("\\\\(x|[0-7])", token, useBytes = TRUE)) {
    return(NA_character_)
  }
  value <- parse(text = token, keep.source = FALSE, encoding = "UTF-8")[[1L]]
  if (Encoding(value) == "unknown" && any(charToRaw(value) >= as.raw(0x80))) {
    return(NA_character_)
  }
  enc2utf8(value)
}

children <- function(pd, id) {
  out <- pd[child_rows(pd, id), , drop = FALSE]
  # Drop the full-table index: its row numbers do not refer to the subset.
  attr(out, "lf_index") <- NULL
  out
}

# A name without the backticks or quotes around it.
bare_name <- function(text) {
  if (length(text) == 0L) {
    return(text)
  }
  quoted <- !is.na(text) & (startsWith(text, "`") | startsWith(text, "\"") | startsWith(text, "'"))
  if (any(quoted)) {
    text[quoted] <- sub("^([`\"'])(.*)\\1$", "\\2", text[quoted])
  }
  text
}

# Whether the symbol `id` follows `$` or `@`.
is_member <- function(pd, id) {
  rows <- child_rows(pd, parent_of(pd, id))
  at <- match(id, pd$id[rows])
  !is.na(at) && at > 1L && pd$token[rows[at - 1L]] %in% c("'$'", "'@'")
}

# The package the symbol `id` is qualified with (`pkg::name`), NA for none.
namespace_of <- function(pd, id) {
  rows <- child_rows(pd, parent_of(pd, id))
  at <- match(id, pd$id[rows])
  if (!is.na(at) && at > 2L && pd$token[rows[at - 1L]] %in% c("NS_GET", "NS_GET_INT")) {
    pd$text[rows[at - 2L]]
  } else {
    NA_character_
  }
}

# Whether the symbol `id` is the target of an assignment (`sort <- TRUE`).
is_assigned <- function(pd, id) {
  expr <- parent_of(pd, id)
  assignment <- parent_of(pd, expr)
  if (assignment == 0L) {
    return(FALSE)
  }
  rows <- child_rows(pd, assignment)
  tokens <- pd$token[rows]
  exprs <- pd$id[rows[tokens == "expr"]]
  (any(tokens %in% c("LEFT_ASSIGN", "EQ_ASSIGN")) && identical(exprs[1L], expr)) ||
    (any(tokens == "RIGHT_ASSIGN") && identical(exprs[length(exprs)], expr))
}

# The function that holds token `id`, as locale_excuse() documents it: the
# target of the top-level assignment it is in, with the name of a function
# defined as a named argument inside it (`X$f`), or the S4 definition it is in;
# "" otherwise.
enclosing_function <- function(id, pd) {
  path <- ancestors(pd, id)
  top <- path[length(path)]
  kids <- children(pd, top)
  if (!any(kids$token %in% c("LEFT_ASSIGN", "EQ_ASSIGN"))) {
    return(s4_definition(pd, kids))
  }
  lhs <- kids$id[kids$token == "expr"][1L]
  name <- bare_name(parse_text(pd, lhs))
  method <- named_function_argument(pd, path)
  if (is.na(method)) name else paste0(name, "$", method)
}

# The ids from token `id` up to its top-level expression.
ancestors <- function(pd, id) {
  path <- integer()
  current <- id
  while (current != 0L) {
    path <- c(path, current)
    current <- parent_of(pd, current)
  }
  path
}

# The name of the outermost function in `path` that is defined as a named
# argument of a call (`f` in `list(f = function() ...)`), NA when none is.
named_function_argument <- function(pd, path) {
  found <- NA_character_
  for (id in path) {
    if (!any(pd$token[child_rows(pd, id)] == "FUNCTION")) {
      next
    }
    siblings <- child_rows(pd, parent_of(pd, id))
    at <- match(id, pd$id[siblings])
    if (!is.na(at) && at > 2L && pd$token[siblings[at - 1L]] == "EQ_SUB" &&
        pd$token[siblings[at - 2L]] %in% c("SYMBOL_SUB", "STR_CONST")) {
      name_row <- siblings[at - 2L]
      text <- if (pd$token[name_row] == "STR_CONST") string_token_text(pd, name_row) else pd$text[name_row]
      found <- bare_name(text)
    }
  }
  found
}

# "setMethod(<first argument>, <second argument>)" for a top-level S4
# definition (`kids` are the tokens of the top-level expression), "" for
# anything else.
s4_definition <- function(pd, kids) {
  head_rows <- if (nrow(kids) > 0L && kids$token[1L] == "expr") child_rows(pd, kids$id[1L]) else integer()
  definers <- c("setMethod", "setGeneric", "setReplaceMethod", "setValidity")
  fn_rows <- head_rows[pd$token[head_rows] == "SYMBOL_FUNCTION_CALL"]
  if (length(fn_rows) == 0L || !any(pd$text[fn_rows] %in% definers)) {
    return("")
  }
  args <- utils::head(kids$id[kids$token == "expr"][-1L], 2L)
  shown <- parse_text(pd, args)
  sprintf("%s(%s)", pd$text[fn_rows], paste(shown, collapse = ", "))
}

check_excuses <- function(excuses, call = rlang::caller_env()) {
  columns <- c("file", "fn", "call", "reason")
  if (is.null(excuses)) {
    return(data.frame(file = character(), fn = character(), call = character(), reason = character(), n = integer()))
  }
  if (!is.data.frame(excuses) || !all(columns %in% names(excuses))) {
    lf_abort(
      "`excuses` must be a data frame with the columns `file`, `fn`, `call` and `reason`, and optionally `n`.",
      class = "excuses",
      call = call
    )
  }
  for (column in columns) {
    value <- excuses[[column]]
    blank <- if (column == "fn") is.na(value) else is.na(value) | !nzchar(trimws(value))
    if (!is.character(value) || any(blank)) {
      lf_abort(
        sprintf("`excuses$%s` must be text without missing%s values.", column, if (column == "fn") "" else " or empty"),
        class = "excuses",
        argument = column,
        call = call
      )
    }
  }
  n <- if ("n" %in% names(excuses)) excuses$n else rep(1L, nrow(excuses))
  if (!is.numeric(n) || anyNA(n) || any(!is.finite(n) | n < 1 | n != round(n) | n > .Machine$integer.max)) {
    lf_abort(
      "`excuses$n` must be whole numbers from 1 to the largest integer.",
      class = "excuses", argument = "n", call = call
    )
  }
  out <- data.frame(
    file = file_label(excuses$file), fn = excuses$fn, call = excuses$call, reason = excuses$reason, n = as.integer(n)
  )
  if (anyDuplicated(site_key(out)) > 0L) {
    lf_abort(
      "`excuses` must not name the same file, function and call twice; give the count in `n`.",
      class = "excuses",
      call = call
    )
  }
  out
}

# One string for the file, function and call of each row; "\r" is in no name.
site_key <- function(rows) {
  paste(rows$file, rows$fn, rows$call, sep = "\r")
}

# The reported calls that no excuse covers: those with no excuse, and every
# call of an excused name in a function that holds a different number of them
# than its excuse states.
apply_excuses <- function(found, excuses) {
  keys <- site_key(found)
  counts <- table(keys)
  at <- match(keys, site_key(excuses))
  expected <- excuses$n[at]
  held <- as.integer(counts[keys])
  covered <- !is.na(at) & expected == held
  mismatch <- !is.na(at) & !covered
  found$why[mismatch] <- sprintf(
    "%s; the excuse for %s is for %d %s, but it holds %d (the excuse says: %s)",
    found$why[mismatch], holder(found$fn[mismatch]), expected[mismatch],
    ifelse(expected[mismatch] == 1L, "call", "calls"), held[mismatch], excuses$reason[at[mismatch]]
  )
  found[!covered, , drop = FALSE]
}

holder <- function(fn) {
  ifelse(nzchar(fn), paste0(fn, "()"), "the top level")
}

stale_excuses <- function(found, excuses) {
  used <- site_key(excuses) %in% site_key(found)
  stale <- excuses[!used, , drop = FALSE]
  data.frame(
    file = stale$file,
    line = rep(NA_integer_, nrow(stale)),
    fn = stale$fn,
    call = stale$call,
    code = rep(NA_character_, nrow(stale)),
    why = sprintf(
      "stale excuse: %s holds no reported call of %s() (the excuse says: %s)",
      holder(stale$fn), stale$call, stale$reason
    )
  )
}
