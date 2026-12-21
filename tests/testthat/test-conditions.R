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
