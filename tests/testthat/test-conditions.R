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
  expect_identical(
    unexpected_dots(list(1, partial = 2, 3), "na.last"),
    c("unnamed argument 1 of `...`", "`partial`", "unnamed argument 3 of `...`")
  )
  expect_identical(unexpected_dots(list(), character()), character())
})

test_that("an argument of the other mode is refused, naming the mode it belongs to", {
  err <- expect_error(abort_mode_arguments("`method`", strict = TRUE), class = "localefree_error_argument")
  expect_match(conditionMessage(err), "`method` is taken only with `strict = FALSE`.", fixed = TRUE)
  err <- expect_error(abort_mode_arguments(c("`a`", "`b`"), strict = FALSE), class = "localefree_error_argument")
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
  err <- expect_error(lf_sort("a", FALSE, NA), class = "localefree_error_argument")
  expect_match(conditionMessage(err), "unnamed argument 1 of `...` is taken only with `strict = FALSE`.", fixed = TRUE)
  expect_identical(lf_sort(c("b", NA, "a"), na.last = TRUE), c("a", "b", NA))
  expect_error(lf_order("a", method = "radix"), class = "localefree_error_argument")
  expect_error(lf_range("a", finite = TRUE), class = "localefree_error_argument")
  expect_error(lf_median("a", trim = 1), class = "localefree_error_argument")
  expect_error(lf_median("a", even = "lower", strict = FALSE), class = "localefree_error_argument")
  expect_error(lf_casefold("a", upper = NA), class = "localefree_error_argument")
  expect_error(lf_lt("a"), class = "localefree_error_argument")
  expect_error(lf_ge("a"), class = "localefree_error_argument")
})

test_that("check_no_dots() refuses any argument, naming it or its position", {
  expect_null(check_no_dots(list(), "f"))
  err <- expect_error(check_no_dots(list(FALSE, b = 1), "f"), class = "localefree_error_argument")
  expect_match(
    conditionMessage(err), "`f()` takes no further arguments: unnamed argument 1 of `...`, `b`.",
    fixed = TRUE
  )
})

test_that("`strict` can be reached neither by position nor by a partial name", {
  for (name in names(lf_functions())) {
    formals <- names(formals(get(name, envir = asNamespace("localefree"))))
    # Arguments after `...` match only by their full name.
    expect_identical(formals[length(formals)], "strict", info = name)
    expect_true("..." %in% formals[-length(formals)], info = name)
  }
  # A stray positional argument or a partial name is an error, or text, in strict mode.
  positional <- list(
    lf_lt = list("a", "b", FALSE), lf_le = list("a", "b", FALSE), lf_gt = list("a", "b", FALSE),
    lf_ge = list("a", "b", FALSE), lf_xtfrm = list("a", FALSE), lf_toupper = list("a", FALSE),
    lf_tolower = list("a", FALSE), lf_fold = list("a", FALSE), lf_casefold = list("a", TRUE, FALSE),
    lf_rank = list("a", TRUE, "average", FALSE), lf_sort = list("a", FALSE, FALSE),
    lf_median = list("a", FALSE, FALSE), lf_min = list("a", FALSE), lf_max = list("a", FALSE),
    lf_range = list("a", FALSE), lf_pmin = list("a", FALSE), lf_pmax = list("a", FALSE)
  )
  for (name in names(positional)) {
    fun <- get(name, envir = asNamespace("localefree"))
    expect_error(do.call(fun, positional[[name]]), class = "localefree_error", info = name)
    partial <- c(positional[[name]][-length(positional[[name]])], list(stri = FALSE))
    expect_error(do.call(fun, partial), class = "localefree_error", info = paste(name, "stri"))
  }
  # lf_order() takes any number of keys, so FALSE is one more key, ordered as
  # in strict mode.
  expect_identical(lf_order(c("b", "a"), c(FALSE, TRUE)), c(2L, 1L))
  expect_identical(lf_order(c("b", "a"), stri = c(FALSE, TRUE)), c(2L, 1L))
})

test_that("in strict mode a logical NA is missing text wherever text is taken", {
  calls <- list(
    lf_sort = list(NA), lf_rank = list(NA), lf_xtfrm = list(NA), lf_lt = list(NA, "a"), lf_le = list("a", NA),
    lf_gt = list(NA, "a"), lf_ge = list(NA, NA), lf_min = list("a", NA), lf_max = list(NA, na.rm = TRUE),
    lf_range = list(NA, "b"), lf_pmin = list(c("a", "b"), NA), lf_pmax = list(NA, "b"), lf_median = list(NA),
    lf_toupper = list(c(p = NA)), lf_tolower = list(NA), lf_casefold = list(NA), lf_fold = list(NA),
    lf_order = list(NA), localefree = list(NA), as_localefree = list(NA)
  )
  for (name in names(calls)) {
    fun <- get(name, envir = asNamespace("localefree"))
    args <- calls[[name]]
    as_text <- lapply(args, missing_text_arg)
    expect_identical(outcome(do.call(fun, args)), outcome(do.call(fun, as_text)), info = name)
    # A missing number, or a logical with a value, is still not text.
    typed <- lapply(args, missing_integer_arg)
    if (name != "lf_order" && !identical(typed, args)) {
      expect_error(do.call(fun, typed), class = "localefree_error_type", info = name)
    }
  }
  expect_error(lf_min("a", c(TRUE, NA)), class = "localefree_error_type")
  expect_identical(lf_min("a", NA), NA_character_)
  expect_identical(lf_pmin(localefree(c("a", "b")), NA), localefree(c(NA_character_, NA_character_)))
  expect_identical(pmin(localefree(c("a", "b")), NA), localefree(c(NA_character_, NA_character_)))
})

test_that("a misspelled or partial name is not an argument, in lf_sort() as elsewhere", {
  err <- expect_error(lf_sort("a", str = FALSE), class = "localefree_error_argument")
  expect_match(conditionMessage(err), "`str` is not an argument of `lf_sort()`.", fixed = TRUE)
  expect_match(conditionMessage(err), "Write `strict` in full", fixed = TRUE)
  err <- expect_error(lf_sort("a", foo = 1, bar = 2), class = "localefree_error_argument")
  expect_match(conditionMessage(err), "`foo`, `bar` are not arguments of `lf_sort()`.", fixed = TRUE)
  # The arguments of base R's sort() belong to base mode.
  err <- expect_error(lf_sort("a", partial = 1), class = "localefree_error_argument")
  expect_match(conditionMessage(err), "`partial` is taken only with `strict = FALSE`", fixed = TRUE)
})

test_that("a call base R rejects is rejected in base mode too", {
  rejected <- list(
    lf_toupper = list("a", 1), lf_tolower = list("a", 1), lf_casefold = list("a", FALSE, 1),
    lf_xtfrm = list("a", 1), lf_rank = list("a", TRUE, "average", 1), lf_lt = list("a", "b", 1),
    lf_le = list("a", "b", 1), lf_gt = list("a", "b", 1), lf_ge = list("a", "b", 1)
  )
  base <- list(
    lf_toupper = toupper, lf_tolower = tolower, lf_casefold = casefold, lf_xtfrm = xtfrm, lf_rank = rank,
    lf_lt = `<`, lf_le = `<=`, lf_gt = `>`, lf_ge = `>=`
  )
  for (name in names(rejected)) {
    expect_error(do.call(base[[name]], rejected[[name]]), info = name)
    fun <- get(name, envir = asNamespace("localefree"))
    expect_error(
      do.call(fun, c(rejected[[name]], list(strict = FALSE))),
      class = "localefree_error_argument", info = name
    )
  }
  # Where base R raises its own error for an argument it does not take, so does base mode.
  expect_identical(outcome(lf_sort(c("b", "a"), foo = 1, strict = FALSE)), outcome(sort(c("b", "a"), foo = 1)))
})

test_that("an empty logical vector is empty text in every strict function", {
  calls <- list(
    lf_sort = list(logical()), lf_order = list(logical()), lf_rank = list(logical()), lf_xtfrm = list(logical()),
    lf_lt = list(logical(), "a"), lf_le = list(logical(), "a"), lf_gt = list("a", logical()),
    lf_ge = list(logical(), logical()), lf_min = list("a", logical()), lf_max = list(logical(), "b"),
    lf_range = list(logical(), "b"), lf_pmin = list(logical(), "a"), lf_pmax = list("a", logical()),
    lf_median = list(c(logical(), NA)), lf_toupper = list(logical()), lf_tolower = list(logical()),
    lf_casefold = list(logical()), lf_fold = list(logical()), localefree = list(logical()),
    as_localefree = list(logical())
  )
  exported <- setdiff(grep("^lf_", getNamespaceExports("localefree"), value = TRUE), "lf_replacements")
  expect_setequal(setdiff(names(calls), c("localefree", "as_localefree")), exported)
  for (name in names(calls)) {
    fun <- get(name, envir = asNamespace("localefree"))
    args <- calls[[name]]
    as_text <- lapply(args, empty_logical_as_text)
    expect_identical(outcome(do.call(fun, args)), outcome(do.call(fun, as_text)), info = name)
  }
  # Known answers, so the comparison cannot pass on a wrong answer for text.
  expect_identical(lf_sort(logical()), character())
  expect_identical(lf_toupper(logical()), character())
  expect_identical(lf_lt(logical(), "a"), logical())
  expect_identical(lf_max(logical(), "b"), "b")
  expect_identical(localefree(logical()), localefree())
})

test_that("a logical NA has known answers, not only the answers of NA_character_", {
  expect_identical(lf_sort(c(NA, NA), na.last = TRUE), c(NA_character_, NA_character_))
  expect_identical(lf_rank(NA, na.last = "keep"), NA_real_)
  expect_identical(lf_xtfrm(c(p = NA)), NA_integer_)
  expect_identical(lf_lt(c(p = NA), "a"), c(p = NA))
  expect_identical(lf_min("b", NA, na.rm = TRUE), "b")
  expect_error(lf_max(NA, na.rm = TRUE), class = "localefree_error_empty")
  expect_identical(lf_pmax(c("a", "b"), NA), c(NA_character_, NA_character_))
  expect_identical(lf_median(c(NA, NA)), NA_character_)
  expect_identical(lf_toupper(c(p = NA)), c(p = NA_character_))
  expect_identical(localefree(NA), localefree(NA_character_))
  expect_identical(vctrs::vec_data(localefree(NA)), NA_character_)
})
