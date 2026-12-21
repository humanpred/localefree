test_that("text_lt() and its siblings compare by bytes under every collation", {
  x <- c("B", "a", "z", "\u00e9", "10", "a")
  y <- c("a", "B", "\u00e9", "z", "9", "a")
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(text_lt(x, y), c(TRUE, FALSE, TRUE, FALSE, TRUE, FALSE), info = collation)
      expect_identical(text_le(x, y), c(TRUE, FALSE, TRUE, FALSE, TRUE, TRUE), info = collation)
      expect_identical(text_gt(x, y), c(FALSE, TRUE, FALSE, TRUE, FALSE, FALSE), info = collation)
      expect_identical(text_ge(x, y), c(FALSE, TRUE, FALSE, TRUE, FALSE, TRUE), info = collation)
    })
  }
})

test_that("text_lt() recycles, names and keeps dimensions as base R does under the C collation", {
  withr::with_collate("C", {
    m <- matrix(c("a", "B", "c", "D"), 2L, dimnames = list(c("r1", "r2"), c("c1", "c2")))
    expect_identical(text_lt(m, "b"), m < "b")
    expect_identical(text_lt(c(p = "a", q = "c"), c("b", "b")), c(p = "a", q = "c") < c("b", "b"))
    expect_identical(text_lt("b", c(p = "a", q = "c")), "b" < c(p = "a", q = "c"))
    expect_identical(outcome(text_lt(c("a", "b", "c"), c("b", "a"))), outcome(c("a", "b", "c") < c("b", "a")))
    expect_identical(text_lt(character(), "a"), logical())
    expect_identical(text_lt(NA_character_, "a"), NA)
    expect_identical(text_ge("a", "a"), TRUE)
  })
})

test_that("text_lt() refuses what is not text", {
  expect_error(text_lt(1, "a"), class = "localefree_error_type")
  expect_error(text_lt("a", factor("a")), class = "localefree_error_type")
  expect_error(text_gt("a", NULL), class = "localefree_error_type")
  expect_error(text_le(invalid_utf8(), "a"), class = "localefree_error_invalid_text")
  err <- expect_error(text_ge("a", bytes_marked()), class = "localefree_error_invalid_text")
  expect_identical(err$argument, "y")
})

test_that("text_min(), text_max() and text_range() take the byte order", {
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(text_min(c("b", "B", "a")), "B", info = collation)
      expect_identical(text_max(c("b", "B", "a"), "\u00e9"), "\u00e9", info = collation)
      expect_identical(text_range(c(x = "b", y = "Z"), "a"), c("Z", "b"), info = collation)
    })
  }
  expect_identical(text_min("a"), "a")
  expect_identical(text_max(c(n = "a")), "a")
})

test_that("text_min() and its siblings return NA for a missing value, or drop it with na.rm", {
  expect_identical(text_min(c("b", NA)), NA_character_)
  expect_identical(text_max(c("b", NA, "c"), na.rm = TRUE), "c")
  expect_identical(text_range(c("b", NA, "a")), c(NA_character_, NA_character_))
  expect_identical(text_range(c("b", NA, "a"), na.rm = TRUE), c("a", "b"))
  expect_identical(text_max(NA_character_), NA_character_)
})

test_that("text_min() and its siblings have no value of nothing", {
  expect_error(text_min(character()), class = "localefree_error_empty")
  expect_error(text_max(), class = "localefree_error_empty")
  expect_error(text_max(NA_character_, na.rm = TRUE), class = "localefree_error_empty")
  err <- expect_error(text_range(character()), class = "localefree_error_empty")
  expect_match(conditionMessage(err), "`text_range()`", fixed = TRUE)
  expect_error(text_min(1), class = "localefree_error_type")
  expect_error(text_max("a", 1), class = "localefree_error_type")
  expect_error(text_range("a", na.rm = NA), class = "localefree_error_argument")
  expect_error(text_min(invalid_utf8()), class = "localefree_error_invalid_text")
})

test_that("text_pmin() and text_pmax() work element by element as base R does under the C collation", {
  withr::with_collate("C", {
    x <- c(p = "a", q = "z", r = NA)
    y <- c("B", "b", "c")
    expect_identical(text_pmax(x, y), pmax(x, y))
    expect_identical(text_pmin(x, y), pmin(x, y))
    expect_identical(text_pmax(x, y, na.rm = TRUE), pmax(x, y, na.rm = TRUE))
    m <- matrix(c("a", "D", "c", "B"), 2L)
    expect_identical(text_pmin(m, "b"), pmin(m, "b"))
    expect_identical(outcome(text_pmax(c("a", "b", "c"), c("b", "a"))), outcome(pmax(c("a", "b", "c"), c("b", "a"))))
    expect_identical(text_pmax(character(), "a"), pmax(character(), "a"))
    expect_identical(text_pmin("a"), "a")
  })
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(text_pmax(c("a", "B"), c("B", "\u00e9")), c("a", "\u00e9"), info = collation)
    })
  }
})

test_that("text_pmin() and text_pmax() refuse no arguments and what is not text", {
  expect_error(text_pmin(), class = "localefree_error_argument")
  expect_error(text_pmax("a", 1), class = "localefree_error_type")
  expect_error(text_pmax("a", na.rm = "yes"), class = "localefree_error_argument")
})

test_that("text_median() returns the middle value, and asks which for an even count", {
  expect_identical(text_median(c("c", "a", "B")), "a")
  expect_identical(text_median(c(n = "x")), "x")
  expect_error(text_median(c("d", "c", "a", "b")), class = "localefree_error_even")
  expect_identical(text_median(c("d", "c", "a", "b"), even = "lower"), "b")
  expect_identical(text_median(c("d", "c", "a", "b"), even = "upper"), "c")
  expect_identical(text_median(c("b", NA, "a")), NA_character_)
  expect_identical(text_median(c("b", NA, "a", "c"), na.rm = TRUE), "b")
  expect_error(text_median(character()), class = "localefree_error_empty")
  expect_error(text_median(NA_character_, na.rm = TRUE), class = "localefree_error_empty")
  expect_error(text_median(1), class = "localefree_error_type")
  expect_error(text_median("a", even = "middle"))
  expect_error(text_median("a", na.rm = NA), class = "localefree_error_argument")
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(text_median(c("a", "B", "\u00e9")), "a", info = collation)
    })
  }
})
