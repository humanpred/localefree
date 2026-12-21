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
    "  h <- text_upper(x)",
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
  found <- find_locale_calls(root)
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
  found <- find_locale_calls(root)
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
  found <- find_locale_calls(root)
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
  found <- find_locale_calls(root)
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
  found <- find_locale_calls(root)
  expect_identical(found$fn, c("outer", "quoted", "", "lst$f"))
})

test_that("excuses remove the calls they name and stale excuses are reported", {
  root <- scan_fixture(c(
    "f <- function(x) sort(x)",
    "g <- function(x) c(sort(x), order(x))",
    "h <- function(x) toupper(x)"
  ), package = TRUE)
  found <- find_locale_calls(root)
  expect_identical(found$file, rep("R/a.R", 4L))
  excuses <- rbind(
    locale_excuse("R/a.R", "g", c("sort", "order"), "numbers"),
    locale_excuse("R/a.R", "f", "sort", "numbers"),
    locale_excuse("R/a.R", "gone", "sort", "an old reason"),
    locale_excuse("R/b.R", "h", "toupper", "a typo in the file")
  )
  left <- find_locale_calls(root, excuses)
  expect_identical(left$line, c(3L, NA, NA))
  expect_identical(left$call, c("toupper", "sort", "toupper"))
  expect_identical(left$file, c("R/a.R", "R/a.R", "R/b.R"))
  expect_identical(
    left$why[2L],
    "stale excuse: gone() holds no reported call of sort() (the excuse says: an old reason)"
  )
  expect_identical(left$code[2L], NA_character_)
  top <- find_locale_calls(root, locale_excuse("R/a.R", "", "sort", "none at the top level"))
  expect_match(top$why[nrow(top)], "stale excuse: the top level holds", fixed = TRUE)
})

test_that("find_locale_calls() takes a package, a directory or files", {
  root <- scan_fixture("f <- function(x) toupper(x)", package = TRUE)
  writeLines("g <- function(x) tolower(x)", file.path(root, "R", "b.r"))
  writeLines("h <- function(x) sort(x)", file.path(root, "R", "notes.txt"))
  expect_identical(find_locale_calls(root)$file, c("R/a.R", "R/b.r"))
  expect_identical(find_locale_calls(file.path(root, "R"))$file, c("a.R", "b.r"))
  one <- file.path(root, "R", "a.R")
  expect_identical(find_locale_calls(one)$file, one)
  expect_identical(find_locale_calls(c(one, file.path(root, "R", "b.r")))$call, c("toupper", "tolower"))
})

test_that("a clean file, an empty file and a file of comments give no rows", {
  root <- scan_fixture("f <- function(x) text_upper(x)")
  writeLines(character(), file.path(root, "empty.R"))
  writeLines("# toupper(x)", file.path(root, "comment.R"))
  found <- find_locale_calls(root)
  expect_identical(found, data.frame(
    file = character(), line = integer(), fn = character(), call = character(), code = character(), why = character()
  ))
})

test_that("find_locale_calls() refuses bad paths, unparseable files and malformed excuses", {
  root <- scan_fixture("f <- function(x) {")
  expect_error(find_locale_calls(root), class = "localefree_error_parse")
  empty <- withr::local_tempdir()
  expect_error(find_locale_calls(empty), class = "localefree_error_no_files")
  expect_error(find_locale_calls(file.path(empty, "nothing.R")), class = "localefree_error_path")
  expect_error(find_locale_calls(c(empty, empty)), class = "localefree_error_path")
  expect_error(find_locale_calls(NA_character_), class = "localefree_error_path")
  expect_error(find_locale_calls(character()), class = "localefree_error_path")
  expect_error(find_locale_calls(1), class = "localefree_error_path")
  good <- scan_fixture("f <- function(x) toupper(x)")
  expect_error(find_locale_calls(good, excuses = data.frame(file = "a.R")), class = "localefree_error_excuses")
  expect_error(find_locale_calls(good, excuses = list()), class = "localefree_error_excuses")
  bad_reason <- data.frame(file = "a.R", fn = "f", call = "toupper", reason = " ")
  expect_error(find_locale_calls(good, excuses = bad_reason), class = "localefree_error_excuses")
  bad_fn <- data.frame(file = "a.R", fn = NA_character_, call = "toupper", reason = "r")
  expect_error(find_locale_calls(good, excuses = bad_fn), class = "localefree_error_excuses")
  expect_error(locale_excuse("a.R", "f", "toupper", character()), class = "localefree_error_excuses")
  expect_error(locale_excuse("a.R", "f", 1, "r"), class = "localefree_error_excuses")
  expect_error(locale_excuse("a.R", "f", NA_character_, "r"), class = "localefree_error_excuses")
})

test_that("locale_excuse() recycles its arguments into rows", {
  expect_identical(
    locale_excuse("R/a.R", "f", c("sort", "order"), "integers"),
    data.frame(file = "R/a.R", fn = "f", call = c("sort", "order"), reason = "integers")
  )
  expect_identical(locale_excuse("R/a.R", "", "sort", "top level")$fn, "")
})

test_that("expect_locale_free() passes on clean code and fails listing what it found", {
  clean <- scan_fixture("f <- function(x) text_sort(x)")
  expect_success(expect_locale_free(clean))
  dirty <- scan_fixture(c("f <- function(x) toupper(x)", "g <- function(x) sort(x)"))
  expect_failure(expect_locale_free(dirty), "2 locale-dependent calls or stale excuses found", fixed = TRUE)
  expect_failure(expect_locale_free(dirty), "a.R:1: f(): f <- function(x) toupper(x)", fixed = TRUE)
  expect_failure(
    expect_locale_free(clean, locale_excuse("a.R", "f", "sort", "gone")),
    "a.R: stale excuse: f() holds no reported call of sort()",
    fixed = TRUE
  )
  found <- expect_locale_free(clean)
  expect_identical(nrow(found), 0L)
})

test_that("the scan rules cover the case and ordering functions the documentation names", {
  rules <- scan_rules()
  expect_false(anyDuplicated(rules$name) > 0L)
  expect_true(all(rules$unless %in% c("always", "radix", "levels", "locale")))
  expect_true(all(rules$package %in% c("base", "stringi", "vctrs")))
  # Every rule names a function its package has.
  for (i in seq_len(nrow(rules))) {
    expect_true(exists(rules$name[i], envir = asNamespace(rules$package[i]), inherits = FALSE), info = rules$name[i])
  }
})

test_that("localefree's own R files make no locale-dependent call but at the excused sites", {
  root <- localefree_source_root()
  expect_locale_free(root, localefree_excuses())
})
