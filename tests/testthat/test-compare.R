test_that("lf_lt() and its siblings compare by bytes under every collation", {
  x <- c("B", "a", "z", "\u00e9", "10", "a")
  y <- c("a", "B", "\u00e9", "z", "9", "a")
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(lf_lt(x, y), c(TRUE, FALSE, TRUE, FALSE, TRUE, FALSE), info = collation)
      expect_identical(lf_le(x, y), c(TRUE, FALSE, TRUE, FALSE, TRUE, TRUE), info = collation)
      expect_identical(lf_gt(x, y), c(FALSE, TRUE, FALSE, TRUE, FALSE, FALSE), info = collation)
      expect_identical(lf_ge(x, y), c(FALSE, TRUE, FALSE, TRUE, FALSE, TRUE), info = collation)
    })
  }
})

test_that("lf_lt() recycles, names and keeps dimensions as base R does under the C collation", {
  withr::with_collate("C", {
    m <- matrix(c("a", "B", "c", "D"), 2L, dimnames = list(c("r1", "r2"), c("c1", "c2")))
    expect_identical(lf_lt(m, "b"), m < "b")
    expect_identical(lf_lt(c(p = "a", q = "c"), c("b", "b")), c(p = "a", q = "c") < c("b", "b"))
    expect_identical(lf_lt("b", c(p = "a", q = "c")), "b" < c(p = "a", q = "c"))
    expect_identical(outcome(lf_lt(c("a", "b", "c"), c("b", "a"))), outcome(c("a", "b", "c") < c("b", "a")))
    expect_identical(lf_lt(character(), "a"), logical())
    expect_identical(lf_lt(NA_character_, "a"), NA)
    expect_identical(lf_ge("a", "a"), TRUE)
  })
})

test_that("lf_lt() refuses what is not text", {
  expect_error(lf_lt(1, "a"), class = "localefree_error_type")
  expect_error(lf_lt("a", factor("a")), class = "localefree_error_type")
  expect_error(lf_gt("a", NULL), class = "localefree_error_type")
  expect_error(lf_le(invalid_utf8(), "a"), class = "localefree_error_invalid_text")
  err <- expect_error(lf_ge("a", bytes_marked()), class = "localefree_error_invalid_text")
  expect_identical(err$argument, "e2")
})

test_that("lf_min(), lf_max() and lf_range() take the byte order", {
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(lf_min(c("b", "B", "a")), "B", info = collation)
      expect_identical(lf_max(c("b", "B", "a"), "\u00e9"), "\u00e9", info = collation)
      expect_identical(lf_range(c(x = "b", y = "Z"), "a"), c("Z", "b"), info = collation)
    })
  }
  expect_identical(lf_min("a"), "a")
  expect_identical(lf_max(c(n = "a")), "a")
})

test_that("lf_min() and its siblings return NA for a missing value, or drop it with na.rm", {
  expect_identical(lf_min(c("b", NA)), NA_character_)
  expect_identical(lf_max(c("b", NA, "c"), na.rm = TRUE), "c")
  expect_identical(lf_range(c("b", NA, "a")), c(NA_character_, NA_character_))
  expect_identical(lf_range(c("b", NA, "a"), na.rm = TRUE), c("a", "b"))
  expect_identical(lf_max(NA_character_), NA_character_)
})

test_that("lf_min() and its siblings have no value of nothing", {
  expect_error(lf_min(character()), class = "localefree_error_empty")
  expect_error(lf_max(), class = "localefree_error_empty")
  expect_error(lf_max(NA_character_, na.rm = TRUE), class = "localefree_error_empty")
  err <- expect_error(lf_range(character()), class = "localefree_error_empty")
  expect_match(conditionMessage(err), "`lf_range()`", fixed = TRUE)
  expect_error(lf_min(1), class = "localefree_error_type")
  expect_error(lf_max("a", 1), class = "localefree_error_type")
  expect_error(lf_range("a", na.rm = NA), class = "localefree_error_argument")
  expect_error(lf_min(invalid_utf8()), class = "localefree_error_invalid_text")
})

test_that("lf_pmin() and lf_pmax() work element by element as base R does under the C collation", {
  withr::with_collate("C", {
    x <- c(p = "a", q = "z", r = NA)
    y <- c("B", "b", "c")
    expect_identical(lf_pmax(x, y), pmax(x, y))
    expect_identical(lf_pmin(x, y), pmin(x, y))
    expect_identical(lf_pmax(x, y, na.rm = TRUE), pmax(x, y, na.rm = TRUE))
    m <- matrix(c("a", "D", "c", "B"), 2L)
    expect_identical(lf_pmin(m, "b"), pmin(m, "b"))
    expect_identical(outcome(lf_pmax(c("a", "b", "c"), c("b", "a"))), outcome(pmax(c("a", "b", "c"), c("b", "a"))))
    expect_identical(lf_pmax(character(), "a"), pmax(character(), "a"))
    expect_identical(lf_pmin("a"), "a")
  })
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(lf_pmax(c("a", "B"), c("B", "\u00e9")), c("a", "\u00e9"), info = collation)
    })
  }
})

test_that("lf_pmin() and lf_pmax() refuse no arguments and what is not text", {
  expect_error(lf_pmin(), class = "localefree_error_argument")
  expect_error(lf_pmax("a", 1), class = "localefree_error_type")
  expect_error(lf_pmax("a", na.rm = "yes"), class = "localefree_error_argument")
})

test_that("lf_median() returns the middle value, and asks which for an even count", {
  expect_identical(lf_median(c("c", "a", "B")), "a")
  expect_identical(lf_median(c(n = "x")), "x")
  expect_error(lf_median(c("d", "c", "a", "b")), class = "localefree_error_even")
  expect_identical(lf_median(c("d", "c", "a", "b"), even = "lower"), "b")
  expect_identical(lf_median(c("d", "c", "a", "b"), even = "upper"), "c")
  expect_identical(lf_median(c("b", NA, "a")), NA_character_)
  expect_identical(lf_median(c("b", NA, "a", "c"), na.rm = TRUE), "b")
  expect_error(lf_median(character()), class = "localefree_error_empty")
  expect_error(lf_median(NA_character_, na.rm = TRUE), class = "localefree_error_empty")
  expect_error(lf_median(1), class = "localefree_error_type")
  expect_error(lf_median("a", even = "middle"), class = "localefree_error_argument")
  expect_error(lf_median("a", na.rm = NA), class = "localefree_error_argument")
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(lf_median(c("a", "B", "\u00e9")), "a", info = collation)
    })
  }
})

# Base mode ------------------------------------------------------------------

test_that("the comparisons return what base R returns under the C collation, for text", {
  x <- c(p = "b", q = "B", r = "a", s = NA, t = "\u00e9", u = "z")
  for (op in c("<", "<=", ">", ">=")) {
    call <- substitute(OP(x, "b"), list(OP = as.name(op)))
    expect_like_base(eval(call))
    expect_like_base(eval(substitute(OP("b", x), list(OP = as.name(op)))))
  }
  m <- matrix(c("a", "B", "c", "D"), 2L, dimnames = list(c("r1", "r2"), c("c1", "c2")))
  expect_like_base(m < "b")
  expect_like_base(m < m)
  expect_like_base(c("a", "b", "c") < c("b", "a"))
  expect_like_base(c(a = "a", b = "b") < c(x = "b", y = "a", z = "c", w = "d"))
  expect_like_base(character() < "a")
  expect_like_base(NULL < "a")
  expect_like_base(m < c("a", "b", "c"))
  expect_like_base(matrix("a", 2L, 2L) < matrix("b", 3L, 1L))
})

test_that("the comparisons turn numbers, logical, complex and raw values into text as base R does", {
  expect_like_base(10 < "9")
  expect_like_base("9" < 10)
  expect_like_base((0.1 + 0.2) <= "0.3")
  expect_like_base(c(1 / 3, 1e5, 123456.7, 1e15, 123456789012345678, -1, Inf, -Inf, NaN, NA) < "5")
  expect_like_base(c(TRUE, FALSE, NA) > "S")
  expect_like_base(1L >= "1")
  expect_like_base(1i < "a")
  expect_like_base(as.raw(c(1, 255)) < "1")
  expect_like_base(c(a = 1, b = 2) < c(x = "10", y = "2"))
})

test_that("factors, dates and other objects with methods take base R's path", {
  expect_like_base(factor(c("a", "b")) < "b")
  expect_like_base(factor(c("a", "b"), levels = c("b", "a"), ordered = TRUE) < "a")
  expect_like_base(as.Date("2024-01-01") < "2024-02-01")
  expect_like_base("2024-02-01" > as.Date("2024-01-01"))
  expect_like_base(list(1) < "a")
  expect_like_base(1 < 2)
  expect_like_base(c(1, NA) > c(0, 1))
})

test_that("a character vector whose class has no methods is compared as text", {
  foo <- structure(c(x = "B", y = "a"), class = "foo")
  expect_like_base(foo < "a")
  expect_like_base("a" < foo)
  expect_like_base(structure("a", class = "foo", extra = 1) < c("b", "c"))
})

test_that("a comparison without a second argument is base R's error", {
  expect_like_base(`<`("a"))
  expect_like_base(`<=`("a"))
  expect_like_base(`>`("a"))
  expect_like_base(`>=`("a"))
})

test_that("lf_min(), lf_max() and lf_range() return what base R returns under the C collation", {
  expect_like_base(max(c(a = "b", b = "B", c = "a")))
  expect_like_base(min(c("b", "B", "a"), "\u00e9"))
  expect_like_base(max(10, "9"))
  expect_like_base(min(c(1, NA), "a"))
  expect_like_base(max(c(1, NA), "a", na.rm = TRUE))
  expect_like_base(max(c(1, NaN), "a", na.rm = TRUE))
  expect_like_base(max(NaN, "a"))
  expect_like_base(min(NaN, "a"))
  expect_like_base(max(NA, "a", na.rm = TRUE))
  # A logical value becomes "1" or "0" here, not "TRUE" or "FALSE".
  expect_like_base(max(TRUE, "S"))
  expect_like_base(min(c(TRUE, FALSE), "1"))
  expect_like_base(max(NULL, "a"))
  expect_like_base(max(character()))
  expect_like_base(min(NA_character_, na.rm = TRUE))
  expect_like_base(max("a", na.rm = NA))
  expect_like_base(max("b", "B", na.rm = 1))
  expect_like_base(max("a", na.rm = "yes"))
  expect_like_base(max(1i, "a"))
  expect_like_base(max(as.raw(1), "a"))
  expect_like_base(max(list("a")))
  expect_like_base(max(c(3, 1)))
  expect_like_base(min(c(3, 1)))
  expect_like_base(min("a", na.rm = NA))
  expect_like_base(max(factor("a")))
  expect_like_base(max(factor(c("a", "b"), ordered = TRUE)))
  expect_like_base(min(structure(c("b", "B"), class = "foo")))
  expect_like_base(range(c("b", "a", NA)))
  expect_like_base(range(c("b", "a", NA), na.rm = TRUE))
  expect_like_base(range(character()))
  expect_like_base(range(c("b", "a"), finite = TRUE))
  expect_like_base(range(c("b", "a", NA), 1, finite = TRUE))
  expect_like_base(range(c(3, 1, NA), na.rm = TRUE))
  expect_like_base(range(NaN, "a"))
  expect_like_base(range(as.Date(c("2024-02-01", "2024-01-01")), na.rm = TRUE))
  expect_like_base(range(structure(c("b", "B"), class = "foo")))
  expect_like_base(range(list("b", "a")))
})

test_that("lf_pmin() and lf_pmax() return what base R returns under the C collation", {
  expect_like_base(pmax(c(a = "b", b = "a"), c("a", "c", "d")))
  expect_like_base(pmin(c(a = "b", b = "a"), c("a", "c", "d")))
  expect_like_base(pmax(c("b", "a"), 10))
  expect_like_base(pmax(c(NaN, 1), "a"))
  expect_like_base(pmax(c("b", NA), c(NA, "a")))
  expect_like_base(pmax(c("b", NA), c(NA, "a"), na.rm = TRUE))
  expect_like_base(pmin(c("b", NA), c(NA, NA), na.rm = TRUE))
  expect_like_base(pmax(character(), "a"))
  expect_like_base(pmax(NULL, "a"))
  expect_like_base(pmin(matrix(c("a", "D", "c", "B"), 2L), "b"))
  expect_like_base(pmax("B", c("a", "\u00e9")))
  expect_like_base(pmax())
  expect_like_base(pmin(NULL))
  expect_like_base(pmax(1i, "a"))
  expect_like_base(pmax(c(3, 1), 2))
  expect_like_base(pmax(TRUE, "S"))
})

test_that("lf_pmin() and lf_pmax() run base R's loop for objects, comparing text by bytes", {
  foo <- structure(c("a", "z", NA), class = "foo")
  expect_like_base(pmax(foo, "b"))
  expect_like_base(pmin(foo, "b"))
  expect_like_base(pmax(foo, c("b", "B", "c"), na.rm = TRUE))
  expect_like_base(pmax(foo, c("b", "B")))
  expect_like_base(pmax(c("b", "B"), foo))
  expect_like_base(pmax("b", foo))
  expect_like_base(pmin(foo, character()))
  expect_like_base(pmax(factor(c("a", "b")), factor(c("b", "a"))))
  expect_like_base(pmax(factor(c("a", "b"), ordered = TRUE), factor(c("b", "a"), ordered = TRUE)))
  expect_like_base(pmin(as.Date(c("2024-02-01", NA)), as.Date("2024-01-15"), na.rm = TRUE))
})

test_that("lf_pmax() leaves an S4 object to base R", {
  setClass("LfS4Num", contains = "numeric", where = globalenv())
  withr::defer(removeClass("LfS4Num", where = globalenv()))
  x <- methods::new("LfS4Num", c(1, 5))
  expect_identical(lf_pmax(x, 3, strict = FALSE), pmax(x, 3))
})

test_that("lf_median() returns what base R's median() returns under the C collation", {
  expect_like_base(median(c("c", "a", "B")))
  expect_like_base(median(c(x = "b", y = "a", z = "c")))
  expect_like_base(median(c("b", "a")))
  expect_like_base(median(c("b", NA)))
  expect_like_base(median(c("b", NA, "a", "c"), na.rm = TRUE))
  expect_like_base(median(character()))
  expect_like_base(median(NA_character_, na.rm = TRUE))
  expect_like_base(median(c("\u00e9", "z", "a")))
  expect_like_base(median(c(3, 1, 2)))
  expect_like_base(median(factor(c("a", "b"))))
  expect_like_base(median(as.Date(c("2024-01-01", "2024-01-03"))))
  expect_like_base(median(structure(c("B", "a", "c"), class = "foo")))
  expect_like_base(median(NULL))
})

test_that("the comparison replacements refuse text that is not valid UTF-8", {
  expect_error(lf_lt(invalid_utf8(), "a"), class = "localefree_error_invalid_text")
  expect_error(lf_max(bytes_marked(), "a"), class = "localefree_error_invalid_text")
  expect_error(lf_pmax(bytes_marked(), "a"), class = "localefree_error_invalid_text")
  expect_error(lf_median(c(invalid_utf8(), "a", "b")), class = "localefree_error_invalid_text")
})

test_that("an empty lf_max() in base mode warns with a classed warning", {
  expect_warning(lf_max(character(), strict = FALSE), class = "localefree_warning_empty")
  expect_warning(
    lf_min(NA_character_, na.rm = TRUE, strict = FALSE),
    "no non-missing arguments, returning NA",
    fixed = TRUE
  )
})

test_that("the base-mode comparison gives base R's result on a long numeric vector", {
  # Numbers take base R's own path, so the result is base R's, element for element.
  x <- seq_len(1e5)
  expect_identical(lf_lt(x, 5e4, strict = FALSE), x < 5e4)
})
