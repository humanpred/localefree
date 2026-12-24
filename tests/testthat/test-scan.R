# Write `lines` to a file `name` in a new temporary directory, removed when
# the calling test ends, and return the directory.
scan_fixture <- function(lines, name = "a.R", package = FALSE, env = parent.frame()) {
  root <- withr::local_tempdir(.local_envir = env)
  dir <- root
  if (package) {
    writeLines("Package: fixture", file.path(root, "DESCRIPTION"))
    dir <- file.path(root, "R")
    dir.create(dir)
  }
  writeLines(lines, file.path(dir, name), useBytes = TRUE)
  root
}

test_that("the case functions are found however they are called, and not in comments, strings or members", {
  root <- scan_fixture(c(
    "f <- function(x) {",
    "  a <- toupper(x)",
    "  b <- base::tolower(x)",
    "  c <- casefold(x, upper = TRUE)",
    "  d <- chartr('abc', 'ABC', x)",
    "  e <- vapply(x, toupper, character(1))",
    "  g <- do.call('tolower', list(x))",
    "  h <- lf_toupper(x)",
    "  k <- x$toupper",
    "  # toupper(x) in a comment",
    "  l <- 'tolower(x)'",
    "  m <- stringi::stri_trans_toupper(x, locale = 'en_US_POSIX')",
    "  n <- `toupper`(x)",
    "  o <- do.call(`toupper`, list(x))",
    "  p <- sapply(x, \"toupper\")",
    "  q <- match.fun(\"tolower\")",
    "  r <- get('casefold')",
    "  s <- stri_trans_tolower(x)",
    "  t <- stringi::stri_trans_totitle(x, locale = 'root')",
    "  u <- x$tolower(1)",
    "  v <- \"toupper or tolower\"",
    "  w <- stringi::stri_trans_casefold(x)",
    "  y <- stringi::stri_trans_toupper(x, locale = '')",
    "  z <- toupper_label(x)",
    "  aa <- mypkg::toupper(x)",
    "  bb <- stringi::stri_trans_toupper(x, locale = loc)",
    "}"
  ))
  found <- find_locale_calls(root, rules = "all")
  expect_identical(found$line, c(2L, 3L, 4L, 6L, 7L, 13L, 14L, 15L, 16L, 17L, 18L, 19L, 23L, 26L))
  expect_identical(
    found$call,
    c(
      "toupper", "tolower", "casefold", "toupper", "tolower", "toupper", "toupper", "toupper", "tolower",
      "casefold", "stri_trans_tolower", "stri_trans_totitle", "stri_trans_toupper", "stri_trans_toupper"
    )
  )
  expect_identical(unique(found$fn), "f")
  expect_identical(unique(found$file), "a.R")
  expect_identical(found$code[1L], "a <- toupper(x)")
  expect_identical(found$why[1L], "changes case by the session's locale (LC_CTYPE)")
  expect_match(found$why[4L], "passed as a function", fixed = TRUE)
  expect_match(found$why[5L], "called by do.call()", fixed = TRUE)
  expect_match(found$why[8L], "named in a string", fixed = TRUE)
})

test_that("the ordering functions are found unless the radix method is written", {
  root <- scan_fixture(c(
    "f <- function(x, y) {",
    "  a <- sort(x)",
    "  b <- order(x, decreasing = TRUE)",
    "  c <- rank(x)",
    "  d <- lapply(x, sort)",
    "  e <- sort(x, method = 'radix')",
    "  g <- order(x, y, method = \"radix\")",
    "  h <- sort(x, method = 'shell')",
    "  i <- sort.int(x)",
    "  j <- base::sort(x)",
    "  k <- xtfrm(x)",
    "  l <- sort.list(x, method = 'radix')",
    "  m <- x[order]",
    "  order <- c(1, 2)",
    "  sort <- TRUE",
    "  n <- lapply(x, order)",
    "  o <- do.call(order, list(x))",
    "  p <- do.call('sort', list(x))",
    "  q <- do.call(text_sort, list(x))",
    "  r <- x$sort(1)",
    "  s <- merge(x, y, sort = sort)",
    "  t <- method_radix <- 'radix'",
    "  u <- sort(x, method = t)",
    "}"
  ))
  found <- find_locale_calls(root, rules = "all")
  expect_identical(found$line, c(2L, 3L, 4L, 5L, 8L, 9L, 10L, 11L, 17L, 18L, 21L, 23L))
  expect_identical(
    found$call,
    c("sort", "order", "rank", "sort", "sort", "sort.int", "sort", "xtfrm", "order", "sort", "sort", "sort")
  )
})

test_that("factor() is found without levels, and stringi and vctrs orderings without a named locale", {
  root <- scan_fixture(c(
    "a <- factor(x)",
    "b <- factor(x, levels = c('b', 'a'))",
    "c <- factor(x, c('b', 'a'))",
    "d <- ordered(x)",
    "e <- as.factor(x)",
    "f <- stringi::stri_sort(x)",
    "g <- stringi::stri_sort(x, locale = 'C')",
    "h <- stri_cmp_lt(x, y, locale = 'und')",
    "i <- vctrs::vec_sort(x)",
    "j <- vec_order(x)",
    "k <- factor(x = x, levels = l)",
    "l <- as.ordered(x)"
  ))
  found <- find_locale_calls(root, rules = "all")
  expect_identical(found$line, c(1L, 4L, 5L, 6L, 8L, 9L, 10L, 12L))
  # A call outside a function is reported under the target of its assignment.
  expect_identical(found$fn, c("a", "d", "e", "f", "h", "i", "j", "l"))
  expect_identical(
    found$call,
    c("factor", "ordered", "as.factor", "stri_sort", "stri_cmp_lt", "vec_sort", "vec_order", "as.ordered")
  )
})

test_that("names at the top level and do.call() without a readable target", {
  root <- scan_fixture(c(
    "\"toupper\"",
    "toupper",
    "do.call()",
    "do.call(get_fun(), list(x))",
    "do.call(rank)"
  ))
  found <- find_locale_calls(root, rules = "all")
  expect_identical(found$line, c(1L, 2L, 5L))
  expect_identical(found$call, c("toupper", "toupper", "rank"))
  expect_identical(found$fn, c("", "", ""))
})

test_that("the function holding a call is named by its top-level assignment", {
  root <- scan_fixture(c(
    "outer <- function(x) {",
    "  inner <- function(y) toupper(y)",
    "  inner(x)",
    "}",
    "\"quoted\" = function(x) tolower(x)",
    "toupper(1)",
    "lst$f <- function(x) sort(x)"
  ))
  found <- find_locale_calls(root, rules = "all")
  expect_identical(found$fn, c("outer", "quoted", "", "lst$f"))
})

test_that("excuses remove the calls they name and stale excuses are reported", {
  root <- scan_fixture(c(
    "f <- function(x) sort(x)",
    "g <- function(x) c(sort(x), order(x))",
    "h <- function(x) toupper(x)"
  ), package = TRUE)
  found <- find_locale_calls(root, rules = "all")
  expect_identical(found$file, rep("R/a.R", 4L))
  excuses <- rbind(
    locale_excuse("R/a.R", "g", c("sort", "order"), "numbers"),
    locale_excuse("R/a.R", "f", "sort", "numbers"),
    locale_excuse("R/a.R", "gone", "sort", "an old reason"),
    locale_excuse("R/b.R", "h", "toupper", "a typo in the file")
  )
  left <- find_locale_calls(root, excuses, rules = "all")
  expect_identical(left$line, c(3L, NA, NA))
  expect_identical(left$call, c("toupper", "sort", "toupper"))
  expect_identical(left$file, c("R/a.R", "R/a.R", "R/b.R"))
  expect_identical(
    left$why[2L],
    "stale excuse: gone() holds no reported call of sort() (the excuse says: an old reason)"
  )
  expect_identical(left$code[2L], NA_character_)
  top <- find_locale_calls(root, locale_excuse("R/a.R", "", "sort", "none at the top level"), rules = "all")
  expect_match(top$why[nrow(top)], "stale excuse: the top level holds", fixed = TRUE)
})

test_that("find_locale_calls() takes a package, a directory or files", {
  root <- scan_fixture("f <- function(x) toupper(x)", package = TRUE)
  writeLines("g <- function(x) tolower(x)", file.path(root, "R", "b.r"))
  writeLines("h <- function(x) sort(x)", file.path(root, "R", "notes.txt"))
  expect_identical(find_locale_calls(root, rules = "all")$file, c("R/a.R", "R/b.r"))
  expect_identical(find_locale_calls(file.path(root, "R"), rules = "all")$file, c("a.R", "b.r"))
  one <- file.path(root, "R", "a.R")
  expect_identical(find_locale_calls(one, rules = "all")$file, file_label(one))
  expect_identical(file_label(one), gsub("/+", "/", gsub("\\", "/", one, fixed = TRUE)))
  expect_identical(find_locale_calls(c(one, file.path(root, "R", "b.r")), rules = "all")$call, c("toupper", "tolower"))
})

test_that("a clean file, an empty file and a file of comments give no rows", {
  root <- scan_fixture("f <- function(x) lf_toupper(x)")
  writeLines(character(), file.path(root, "empty.R"))
  writeLines("# toupper(x)", file.path(root, "comment.R"))
  found <- find_locale_calls(root, rules = "all")
  expect_identical(found, data.frame(
    file = character(), line = integer(), fn = character(), call = character(), code = character(), why = character()
  ))
})

test_that("find_locale_calls() refuses bad paths, unparseable files and malformed excuses", {
  root <- scan_fixture("f <- function(x) {")
  expect_error(find_locale_calls(root, rules = "all"), class = "localefree_error_parse")
  empty <- withr::local_tempdir()
  expect_error(find_locale_calls(empty, rules = "all"), class = "localefree_error_no_files")
  expect_error(find_locale_calls(file.path(empty, "nothing.R"), rules = "all"), class = "localefree_error_path")
  expect_error(find_locale_calls(c(empty, empty), rules = "all"), class = "localefree_error_path")
  expect_error(find_locale_calls(NA_character_, rules = "all"), class = "localefree_error_path")
  expect_error(find_locale_calls(character(), rules = "all"), class = "localefree_error_path")
  expect_error(find_locale_calls(1, rules = "all"), class = "localefree_error_path")
  good <- scan_fixture("f <- function(x) toupper(x)")
  expect_error(
    find_locale_calls(good, excuses = data.frame(file = "a.R"), rules = "all"),
    class = "localefree_error_excuses"
  )
  expect_error(find_locale_calls(good, excuses = list(), rules = "all"), class = "localefree_error_excuses")
  bad_reason <- data.frame(file = "a.R", fn = "f", call = "toupper", reason = " ")
  expect_error(find_locale_calls(good, excuses = bad_reason, rules = "all"), class = "localefree_error_excuses")
  bad_fn <- data.frame(file = "a.R", fn = NA_character_, call = "toupper", reason = "r")
  expect_error(find_locale_calls(good, excuses = bad_fn, rules = "all"), class = "localefree_error_excuses")
  expect_identical(nrow(locale_excuse("a.R", "f", "toupper", character())), 0L)
  expect_error(locale_excuse("a.R", "f", c("sort", "order"), c("a", "b", "c")), class = "localefree_error_excuses")
  expect_error(locale_excuse("a.R", "f", "sort", "r", n = 0), class = "localefree_error_excuses")
  expect_error(locale_excuse("a.R", "f", "sort", "r", n = 1.5), class = "localefree_error_excuses")
  expect_error(locale_excuse("a.R", "f", "sort", "r", n = "1"), class = "localefree_error_excuses")
  expect_error(
    check_excuses(rbind(locale_excuse("a.R", "f", "sort", "r"), locale_excuse("./a.R", "f", "sort", "s"))),
    class = "localefree_error_excuses"
  )
  expect_error(locale_excuse("a.R", "f", 1, "r"), class = "localefree_error_excuses")
  expect_error(locale_excuse("a.R", "f", NA_character_, "r"), class = "localefree_error_excuses")
})

test_that("locale_excuse() recycles its arguments into rows", {
  expect_identical(
    locale_excuse("R/a.R", "f", c("sort", "order"), "integers"),
    data.frame(file = "R/a.R", fn = "f", call = c("sort", "order"), reason = "integers", n = 1L)
  )
  expect_identical(locale_excuse("R/a.R", "", "sort", "top level")$fn, "")
})

test_that("expect_locale_free() passes on clean code and fails listing what it found", {
  clean <- scan_fixture("f <- function(x) lf_sort(x)")
  expect_success(expect_locale_free(clean, rules = "all"))
  dirty <- scan_fixture(c("f <- function(x) toupper(x)", "g <- function(x) sort(x)"))
  expect_failure(
    expect_locale_free(dirty, rules = "all"), "2 locale-dependent calls or stale excuses found",
    fixed = TRUE
  )
  expect_failure(expect_locale_free(dirty, rules = "all"), "a.R:1: f(): f <- function(x) toupper(x)", fixed = TRUE)
  expect_failure(
    expect_locale_free(clean, locale_excuse("a.R", "f", "sort", "gone"), rules = "all"),
    "a.R: stale excuse: f() holds no reported call of sort()",
    fixed = TRUE
  )
  found <- expect_locale_free(clean, rules = "all")
  expect_identical(nrow(found), 0L)
})

test_that("the scan rules cover the case and ordering functions the documentation names", {
  rules <- scan_rules()
  expect_false(anyDuplicated(rules$name) > 0L)
  expect_true(all(rules$unless %in% c("always", "literal", "radix", "levels", "locale")))
  expect_identical(unique(rules$group), scan_groups)
  expect_true(all(rules$package %in% c("base", "stringi", "vctrs")))
  # Every rule names a function its package has.
  for (i in seq_len(nrow(rules))) {
    # sort_by() is in base R from 4.4.
    if (rules$name[i] == "sort_by" && getRversion() < "4.4.0") next
    expect_true(exists(rules$name[i], envir = asNamespace(rules$package[i]), inherits = FALSE), info = rules$name[i])
  }
})

test_that("localefree's own R files make no locale-dependent call but at the excused sites", {
  root <- localefree_source_root()
  expect_locale_free(root, localefree_excuses(), rules = "all")
})

test_that("an excuse states how many calls it covers, and a different count reports them all", {
  root <- scan_fixture(c(
    "f <- function(x) c(sort(x), sort(x))",
    "g <- function(x) sort(x)"
  ))
  exact <- locale_excuse("a.R", c("f", "g"), "sort", "numbers", n = c(2L, 1L))
  expect_identical(nrow(find_locale_calls(root, exact, rules = "all")), 0L)
  # One more call than the excuse states: both of f()'s calls are reported again.
  more <- find_locale_calls(root, locale_excuse("a.R", c("f", "g"), "sort", "numbers"), rules = "all")
  expect_identical(more$line, c(1L, 1L))
  expect_match(
    more$why[1L], "the excuse for f() is for 1 call, but it holds 2 (the excuse says: numbers)",
    fixed = TRUE
  )
  # One fewer.
  fewer <- find_locale_calls(root, locale_excuse("a.R", c("f", "g"), "sort", "numbers", n = c(2L, 3L)), rules = "all")
  expect_identical(fewer$line, 2L)
  expect_match(fewer$why, "is for 3 calls, but it holds 1", fixed = TRUE)
  # A data frame without `n` counts one call for each row.
  plain <- data.frame(file = "a.R", fn = "g", call = "sort", reason = "numbers")
  expect_identical(find_locale_calls(root, plain, rules = "all")$line, c(1L, 1L))
  # The same file written as "./a.R".
  dotted <- locale_excuse("./a.R", "g", "sort", "numbers")
  expect_identical(find_locale_calls(root, dotted, rules = "all")$line, c(1L, 1L))
})

test_that("the default looks for the case group only, and rules select groups", {
  root <- scan_fixture(c(
    "a <- function(x) toupper(x)",
    "b <- function(x) sort(x)",
    "c <- function(x) factor(x)",
    "d <- function(x) stringi::stri_sort(x)",
    "e <- function(x) vctrs::vec_sort(x)",
    "f <- function(x) stringi::stri_trans_toupper(x)"
  ))
  expect_identical(find_locale_calls(root)$fn, c("a", "f"))
  expect_identical(find_locale_calls(root, rules = "case")$fn, c("a", "f"))
  expect_identical(find_locale_calls(root, rules = "sort")$fn, "b")
  expect_identical(find_locale_calls(root, rules = "factor")$fn, "c")
  expect_identical(find_locale_calls(root, rules = "stringi")$fn, "d")
  expect_identical(find_locale_calls(root, rules = "vctrs")$fn, "e")
  expect_identical(find_locale_calls(root, rules = c("vctrs", "sort"))$fn, c("b", "e"))
  everything <- c("a", "b", "c", "d", "e", "f")
  expect_identical(find_locale_calls(root, rules = "all")$fn, everything)
  expect_identical(find_locale_calls(root, rules = scan_groups)$fn, everything)
  # An excuse for a group not looked for is not stale.
  expect_identical(nrow(find_locale_calls(root, locale_excuse("a.R", "b", "sort", "numbers"), rules = "vctrs")), 1L)
  # A scan of no group would look clean, so it is refused.
  for (bad in list("cases", c("case", "case"), character(), NA_character_, 1, c("all", "case"), NULL)) {
    expect_error(find_locale_calls(root, rules = bad), class = "localefree_error_rules")
  }
  case_excuses <- locale_excuse("a.R", c("a", "f"), c("toupper", "stri_trans_toupper"), "ASCII")
  expect_success(expect_locale_free(root, excuses = case_excuses))
  expect_failure(expect_locale_free(root, rules = "all"))
})

test_that("arguments that make a call locale-free are read: radix, a named locale, an ASCII literal", {
  root <- scan_fixture(c(
    "a <- sort(x, method = c('radix'))",
    "b <- sort(x, method = 'ra')",
    "c <- order(x, method = 'r')",
    "d <- sort(x, method = 'shell')",
    "e <- stringi::stri_trans_toupper(x, 'tr')",
    "f <- stringi::stri_trans_tolower(x, '')",
    "g <- stringi::stri_trans_totitle(x, 'tr')",
    "h <- toupper('abc')",
    "i <- toupper('id')",
    "j <- tolower('\\u00c9')",
    "k <- casefold('ABC', upper = TRUE)",
    "l <- tolower(x = 'ABC')",
    "m <- toupper(paste('a', 'b'))",
    "n <- sort_by(x, y)",
    "o <- sort_by(x, y, method = 'radix')"
  ))
  found <- find_locale_calls(root, rules = "all")
  expect_identical(found$fn, c("d", "f", "g", "i", "j", "m", "n"))
})

test_that("a literal that is not plain ASCII text is reported, in any session locale", {
  # Raw characters beyond ASCII, \u escapes, and bytes written as \x or octal
  # escapes, whose meaning depends on the session's encoding; then literals
  # whose escapes give ASCII, which are safe.
  root <- scan_fixture(c(
    "a <- toupper('\u00e9\\x41')",
    "b <- toupper('\u00e9\\101')",
    "c <- toupper('\\xc3\\xa9')",
    "d <- toupper('\\xe9')",
    "e <- toupper('\u00e9\u00e9')",
    "f <- toupper('\\u00e9')",
    "g <- toupper(r\"(\u00e9)\")",
    "h <- stringi::stri_sort(x, locale = '\\xe9')",
    "i <- toupper('abc\\x41')",
    "j <- sort(x, method = '\\x72adix')",
    "k <- toupper('a\\tb')"
  ))
  expected <- c("a", "b", "c", "d", "e", "f", "g", "h")
  expect_identical(find_locale_calls(root, rules = "all")$fn, expected)
  local_ctype(c("C", "POSIX"))
  found <- find_locale_calls(root, rules = "all")
  expect_identical(found$fn, expected)
  expect_identical(found$code[5L], "e <- toupper('\u00e9\u00e9')")
})

test_that("a string names a rule's function where a function is expected", {
  root <- scan_fixture(c(
    "a <- lapply(x, 'sort')",
    "b <- 'sort'",
    "c <- match.fun('order')",
    "d <- do.call('order', list(x))",
    "e <- vapply(x, FUN = 'rank', numeric(1))",
    "f <- list(method = 'sort')",
    "g <- sapply(x, 'tolower')",
    "h <- c('tolower')"
  ))
  found <- find_locale_calls(root, rules = "all")
  expect_identical(found$fn, c("a", "c", "d", "e", "g", "h"))
  expect_match(found$why[1L], "named in a string", fixed = TRUE)
})

test_that("S4 definitions and functions defined as named arguments are told apart", {
  root <- scan_fixture(c(
    "setMethod('show', 'thing', function(object) sort(object))",
    "setGeneric('arrange', function(x) standardGeneric('arrange'))",
    "Thing <- R6::R6Class('Thing', public = list(",
    "  first = function() sort(x),",
    "  second = function() order(y)",
    "))",
    "helpers <- list(up = function(x) toupper(x))",
    "quoted <- list(\"down\" = function(x) tolower(x))",
    "\"sort\"",
    "local({ sort(z) })",
    "plain <- function(x) sort(x)"
  ))
  found <- find_locale_calls(root, rules = "all")
  expect_identical(
    found$fn,
    c("setMethod('show', 'thing')", "Thing$first", "Thing$second", "helpers$up", "quoted$down", "", "plain")
  )
})

test_that("files that are not R sources, or not UTF-8, are refused with the reason", {
  root <- withr::local_tempdir()
  rmd <- file.path(root, "doc.Rmd")
  writeLines(c("```{r}", "sort(x)", "```"), rmd)
  err <- expect_error(find_locale_calls(rmd, rules = "all"), class = "localefree_error_file_type")
  expect_match(conditionMessage(err), "Only R source files", fixed = TRUE)
  latin1 <- file.path(root, "latin1.R")
  writeBin(c(charToRaw("x <- 'caf"), as.raw(0xe9), charToRaw("'\n")), latin1)
  err <- expect_error(find_locale_calls(latin1, rules = "all"), class = "localefree_error_encoding")
  expect_match(conditionMessage(err), "Sources are read as UTF-8", fixed = TRUE)
  expect_match(conditionMessage(err), "Line 1 is not valid UTF-8.", fixed = TRUE)
})

test_that("files given by name are reported in byte order, and ./ paths as plain ones", {
  root <- withr::local_tempdir()
  writeLines("f <- function(x) sort(x)", file.path(root, "b.R"))
  writeLines("g <- function(x) sort(x)", file.path(root, "a.R"))
  withr::local_dir(root)
  expect_identical(find_locale_calls(c("./b.R", "a.R"), rules = "all")$file, c("a.R", "b.R"))
  expect_identical(file_label(c("./x/./y.R", "x//y.R", "x\\y.R")), c("x/y.R", "x/y.R", "x/y.R"))
})

test_that("an excuse for a function the scanner never reports, or with an impossible count, is refused", {
  root <- scan_fixture("f <- function(x) sort(x)")
  err <- expect_error(
    find_locale_calls(root, locale_excuse("a.R", "f", "sorrt", "numbers"), rules = "all"),
    class = "localefree_error_excuses"
  )
  expect_identical(err$unknown, "sorrt")
  # A real rule in a group not looked for is ignored, as documented.
  expect_identical(nrow(find_locale_calls(root, locale_excuse("a.R", "f", "sort", "numbers"))), 0L)
  for (n in list(1e10, Inf, -Inf, NaN)) {
    expect_error(locale_excuse("a.R", "f", "sort", "r", n = n), class = "localefree_error_excuses")
  }
})

test_that("a call whose function is written as a string is a call", {
  root <- scan_fixture(c(
    "a <- \"sort\"(x)",
    "b <- 'toupper'(x)",
    "c <- \"sort\"(x, method = \"radix\")",
    "d <- 'toupper'('abc')"
  ))
  found <- find_locale_calls(root, rules = "all")
  expect_identical(found$fn, c("a", "b"))
  expect_identical(found$call, c("sort", "toupper"))
  expect_identical(found$why[2L], "changes case by the session's locale (LC_CTYPE)")
})

test_that("one file under two spellings is scanned once, under the first spelling", {
  root <- withr::local_tempdir()
  dir.create(file.path(root, "sub"))
  writeLines("f <- function(x) c(sort(x), sort(x))", file.path(root, "a.R"))
  withr::local_dir(root)
  found <- find_locale_calls(c("a.R", "./a.R", "sub/../a.R", normalizePath("a.R")), rules = "all")
  expect_identical(found$file, c("a.R", "a.R"))
  expect_identical(
    nrow(find_locale_calls(c("a.R", "./a.R"), locale_excuse("a.R", "f", "sort", "numbers", n = 2L), rules = "all")),
    0L
  )
  # A dir/../ step is kept in the label: dir may be a link.
  expect_identical(file_label(c("sub/../a.R", "./x/./a.R")), c("sub/../a.R", "x/a.R"))
  # On Windows, normalizePath() returns the case the file has on disk, so A.R
  # is a.R; elsewhere two case spellings may count as two files, as documented.
  if (Sys.info()[["sysname"]] == "Windows") {
    expect_identical(find_locale_calls(c("a.R", "A.R"), rules = "all")$file, c("a.R", "a.R"))
  }
})

test_that("a source file with a NUL byte is refused, not read as nothing", {
  root <- withr::local_tempdir()
  path <- file.path(root, "nul.R")
  writeBin(c(charToRaw("toupper(x)\n"), as.raw(0L), charToRaw("\n")), path)
  err <- expect_error(find_locale_calls(path), class = "localefree_error_encoding")
  expect_match(conditionMessage(err), "holds a NUL byte", fixed = TRUE)
})

test_that("a subdirectory named like an R file is not a file", {
  root <- scan_fixture("f <- function(x) toupper(x)")
  dir.create(file.path(root, "x.R"))
  expect_identical(find_locale_calls(root)$file, "a.R")
})

test_that("two files whose names a case fold makes equal are both scanned", {
  root <- withr::local_tempdir()
  writeLines("f <- function(x) tolower(x)", file.path(root, "ss.R"))
  sharp <- file.path(root, "\u00df.R")
  writeLines("g <- function(x) toupper(x)", sharp)
  skip_if(!file.exists(sharp) || length(list.files(root)) < 2L, "this file system cannot hold both names")
  withr::local_dir(root)
  found <- find_locale_calls(c("ss.R", "\u00df.R"), rules = "case")
  expect_identical(found$fn, c("f", "g"))
})

test_that("a file given by its absolute path and its relative one is one file", {
  root <- scan_fixture("f <- function(x) toupper(x)")
  withr::local_dir(root)
  found <- find_locale_calls(c("a.R", normalizePath("a.R")))
  expect_identical(found$file, "a.R")
})

test_that("the parse-data index gives the same children, rows and call heads as a linear search, and long strings are read in full", {
  lines <- c(
    "# top comment",
    "lst$f <- function(x) {",
    "  a <- \"sort\"(x)",
    "  b <- ('toupper')(x)",
    "  c <- toupper('abc')",
    "  d <- do.call('sort', list(x))",
    "}",
    "setMethod('show', 'thing', function(object) sort(object))"
  )
  pd <- parse_data(lines, "a.R")

  for (id in c(0L, pd$id, max(pd$id) + 1L, NA_integer_)) {
    kids <- pd[which(pd$parent == id), , drop = FALSE]
    kids <- kids[order(kids$line1, kids$col1, method = "radix"), , drop = FALSE]
    attr(kids, "lf_index") <- NULL
    expect_identical(children(pd, id), kids)
    expect_identical(row_of(pd, id), match(id, pd$id))
  }
  do_call_id <- pd$id[pd$token == "SYMBOL_FUNCTION_CALL" & pd$text == "do.call"]
  first <- do_call_first(do_call_id, pd)
  expect_identical(first$text, "'sort'")
  expect_identical(attr(first, "lf_index", exact = TRUE), NULL)
  # A call's head is the expression its "(" follows: the tokens directly in it.
  head <- vapply(pd$id, is_token_call_head, logical(1L), pd = pd)
  expect_identical(
    pd$token[head],
    c("STR_CONST", "'('", "expr", "')'", rep("SYMBOL_FUNCTION_CALL", 5L))
  )
  expect_identical(
    pd$text[head],
    c("\"sort\"", "(", "", ")", "toupper", "do.call", "list", "setMethod", "sort")
  )

  # Long string literals (> 1000 bytes) are read in full for literal checks.
  long_safe <- paste(rep("a", 1200L), collapse = "")
  long_i <- paste0(long_safe, "i")
  root <- scan_fixture(c(
    sprintf("f <- function() toupper('%s')", long_safe),
    sprintf("g <- function() toupper('%s')", long_i)
  ))
  found <- find_locale_calls(root, rules = "case")
  expect_identical(found$fn, "g")
  expect_identical(found$call, "toupper")
  root <- scan_fixture(sprintf("l <- list('%s' = function(x) toupper(x))", long_safe))
  expect_identical(find_locale_calls(root, rules = "case")$fn, paste0("l$", long_safe))
})
