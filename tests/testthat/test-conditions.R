test_that("errors and warnings carry their own class and the package's", {
  err <- expect_error(lf_abort("message", class = "thing"), class = "localefree_error_thing")
  expect_s3_class(err, c("localefree_error_thing", "localefree_error", "rlang_error"))
  expect_identical(conditionMessage(err), "message")
  warning <- expect_warning(lf_warn("careful", class = "thing"), class = "localefree_warning_thing")
  expect_s3_class(warning, c("localefree_warning_thing", "localefree_warning"))
  expect_identical(conditionMessage(warning), "careful")
})

test_that("check_flag() takes TRUE or FALSE only", {
  expect_invisible(check_flag(TRUE, "x"))
  expect_identical(check_flag(FALSE, "x"), FALSE)
  for (bad in list(NA, c(TRUE, FALSE), logical(), 1, "TRUE", NULL)) {
    err <- expect_error(check_flag(bad, "flag"), class = "localefree_error_argument")
    expect_identical(err$argument, "flag")
  }
})

test_that("check_na_last() takes TRUE, FALSE or NA, and \"keep\" where asked", {
  expect_identical(check_na_last(NA), NA)
  expect_identical(check_na_last(TRUE), TRUE)
  expect_identical(check_na_last("keep", keep = TRUE), "keep")
  expect_error(check_na_last("keep"), class = "localefree_error_argument")
  err <- expect_error(check_na_last(c(TRUE, FALSE), keep = TRUE), class = "localefree_error_argument")
  expect_match(conditionMessage(err), 'or "keep"', fixed = TRUE)
  expect_error(check_na_last(1), class = "localefree_error_argument")
})

test_that("check_choice() takes one of the choices, the first by default", {
  expect_identical(check_choice(c("a", "b"), c("a", "b"), "arg"), "a")
  expect_identical(check_choice("b", c("a", "b"), "arg"), "b")
  for (bad in list("c", NA_character_, c("a", "b", "c"), 1, character())) {
    err <- expect_error(check_choice(bad, c("a", "b"), "arg"), class = "localefree_error_argument")
    expect_identical(conditionMessage(err), '`arg` must be one of "a", "b".')
  }
})

test_that("unexpected_dots() names the arguments that are not allowed", {
  expect_identical(unexpected_dots(list(na.last = TRUE), "na.last"), character())
  expect_identical(unexpected_dots(list(1, partial = 2, 3), "na.last"), c("..", "partial"))
  expect_identical(unexpected_dots(list(), character()), character())
})

test_that("an argument of the other mode is refused, naming the mode it belongs to", {
  err <- expect_error(abort_mode_arguments("method", strict = TRUE), class = "localefree_error_argument")
  expect_match(conditionMessage(err), "`method` is taken only with `strict = FALSE`.", fixed = TRUE)
  err <- expect_error(abort_mode_arguments(c("a", "b"), strict = FALSE), class = "localefree_error_argument")
  expect_match(conditionMessage(err), "`a`, `b` are taken only with `strict = TRUE`.", fixed = TRUE)
})

# Every exported lf_ function but lf_replacements(), with an argument it takes in both modes.
lf_functions <- function() {
  list(
    lf_sort = list("a"), lf_order = list("a"), lf_rank = list("a"), lf_xtfrm = list("a"),
    lf_lt = list("a", "b"), lf_le = list("a", "b"), lf_gt = list("a", "b"), lf_ge = list("a", "b"),
    lf_min = list("a"), lf_max = list("a"), lf_range = list("a"), lf_pmin = list("a"), lf_pmax = list("a"),
    lf_median = list("a"), lf_toupper = list("a"), lf_tolower = list("a"), lf_casefold = list("a"),
    lf_fold = list("a")
  )
}

test_that("every lf_ function is listed here, takes `strict` last, and validates it", {
  exported <- setdiff(grep("^lf_", getNamespaceExports("localefree"), value = TRUE), "lf_replacements")
  expect_setequal(names(lf_functions()), exported)
  for (name in names(lf_functions())) {
    fun <- get(name, envir = asNamespace("localefree"))
    formals <- formals(fun)
    expect_identical(names(formals)[length(formals)], "strict", info = name)
    expect_identical(formals$strict, TRUE, info = name)
    args <- lf_functions()[[name]]
    for (bad in list(NA, "TRUE", c(TRUE, FALSE), 1)) {
      expect_error(do.call(fun, c(args, list(strict = bad))), class = "localefree_error_argument", info = name)
    }
    # Both modes accept the plain call.
    expect_no_error(do.call(fun, c(args, list(strict = TRUE))))
    expect_no_error(do.call(fun, c(args, list(strict = FALSE))))
  }
})

test_that("each mode refuses the arguments of the other", {
  expect_error(lf_sort("a", partial = 1), class = "localefree_error_argument")
  expect_error(lf_sort("a", method = "radix"), class = "localefree_error_argument")
  expect_error(lf_sort("a", index.return = TRUE), class = "localefree_error_argument")
  expect_error(lf_sort("a", FALSE, NA), class = "localefree_error_argument")
  expect_identical(lf_sort(c("b", NA, "a"), na.last = TRUE), c("a", "b", NA))
  expect_error(lf_order("a", method = "radix"), class = "localefree_error_argument")
  expect_error(lf_range("a", finite = TRUE), class = "localefree_error_argument")
  expect_error(lf_median("a", trim = 1), class = "localefree_error_argument")
  expect_error(lf_median("a", even = "lower", strict = FALSE), class = "localefree_error_argument")
  expect_error(lf_casefold("a", upper = NA), class = "localefree_error_argument")
  expect_error(lf_lt("a"), class = "localefree_error_argument")
  expect_error(lf_ge("a"), class = "localefree_error_argument")
})
