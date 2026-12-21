test_that("lf_sort() returns what base R's sort() returns under the C collation", {
  x <- c(b = "b", B = "B", a = "a", e = "\u00e9", z = "z", n = NA, t = "10", n9 = "9")
  expect_like_base(sort(x))
  expect_like_base(sort(x, decreasing = TRUE))
  expect_like_base(sort(x, na.last = TRUE))
  expect_like_base(sort(x, na.last = FALSE))
  expect_like_base(sort(unname(x), method = "radix"))
  expect_like_base(sort(unname(x), method = "quick"))
  expect_like_base(sort(unname(x), method = "shell", decreasing = TRUE, na.last = TRUE))
  expect_like_base(sort(unname(x), index.return = TRUE))
  expect_like_base(sort(unname(x), method = "radix", index.return = TRUE))
  expect_like_base(sort(c(a = "b", b = "a", c = "b")))
  expect_like_base(sort(character()))
  expect_like_base(sort(NA_character_))
  expect_like_base(sort("a"))
  expect_like_base(sort(matrix(c("b", "a"), 1L)))
})

test_that("lf_sort() gives base R's errors", {
  expect_like_base(sort(c("b", "a"), decreasing = NA))
  expect_like_base(sort(c("b", "a"), decreasing = c(TRUE, FALSE)))
  expect_like_base(sort(c("b", "a"), method = "bubble"))
  expect_like_base(sort(c("b", "a"), partial = 1, method = "radix"))
  expect_like_base(sort(c("b", "a"), partial = 1, decreasing = TRUE))
  expect_like_base(sort(c("b", "a"), index.return = TRUE, na.last = TRUE))
  expect_like_base(sort(list("b", "a")))
})

test_that("lf_sort() with partial puts the partial positions in their place", {
  x <- c("d", "B", "a", "c", "\u00e9")
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(lf_sort(x, partial = 2L)[2L], "a", info = collation)
      expect_identical(lf_sort(x, partial = c(1L, 5L))[c(1L, 5L)], c("B", "\u00e9"), info = collation)
    })
  }
})

test_that("lf_sort() passes everything that is not text to base R", {
  expect_like_base(sort(c(10, 9, 100, NA)))
  expect_like_base(sort(c(TRUE, FALSE, NA), na.last = TRUE))
  expect_like_base(sort(factor(c("b", "a", "B"), levels = c("b", "B", "a"))))
  expect_like_base(sort(as.Date(c("2024-02-01", "2024-01-01"))))
  expect_like_base(sort(NULL))
  expect_like_base(sort(as.POSIXlt(c("2024-02-01", "2024-01-01"), tz = "UTC")))
  expect_like_base(sort(c(3L, 1L, 2L), decreasing = TRUE))
})

test_that("a character vector whose class has no methods is sorted as text", {
  foo <- structure(c(b = "b", a = "a", B = "B"), class = "foo")
  expect_like_base(sort(foo))
  expect_like_base(sort(foo, decreasing = TRUE))
  expect_like_base(order(foo))
  expect_like_base(rank(foo))
  expect_like_base(xtfrm(foo))
})

test_that("lf_order() returns what base R's order() returns under the C collation", {
  x <- c("b", "B", "a", NA, "\u00e9", "b")
  y <- c(2, 1, 1, 1, 1, 1)
  expect_like_base(order(x))
  expect_like_base(order(x, y))
  expect_like_base(order(y, x))
  expect_like_base(order(x, decreasing = TRUE))
  expect_like_base(order(x, na.last = FALSE))
  expect_like_base(order(x, na.last = NA))
  expect_like_base(order(x, y, na.last = NA))
  expect_like_base(order(x, method = "radix"))
  expect_like_base(order(x, y, method = "radix", decreasing = c(TRUE, FALSE)))
  expect_like_base(order(x, y, decreasing = c(TRUE, FALSE)))
  expect_like_base(order(x, c(1, 2)))
  expect_like_base(order(x, method = "bubble"))
  expect_like_base(order(character()))
  expect_like_base(order())
  expect_like_base(order(NA_character_))
  expect_like_base(order(y))
  expect_like_base(order(factor(c("b", "a")), c("b", "a")))
  expect_like_base(order(as.Date(c("2024-02-01", "2024-01-01")), c("a", "b")))
  expect_like_base(order(list("b", "a")))
})

test_that("lf_rank() returns what base R's rank() returns under the C collation", {
  x <- c(p = "b", q = "B", r = "a", s = NA, t = "b")
  for (ties in c("average", "first", "last", "max", "min")) {
    expect_like_base(rank(x, ties.method = ties))
  }
  # The random ties draw the same numbers from the same seed.
  random <- withr::with_seed(3L, withr::with_collate("C", rank(x, ties.method = "random")))
  for (collation in available_collations()) {
    got <- withr::with_seed(3L, withr::with_collate(collation, lf_rank(x, ties.method = "random")))
    expect_identical(got, random, info = collation)
  }
  expect_like_base(rank(x, na.last = FALSE))
  expect_like_base(rank(x, na.last = NA))
  expect_like_base(rank(x, na.last = "keep"))
  expect_like_base(rank(x, na.last = c(TRUE, FALSE)))
  expect_like_base(rank(x, ties.method = "dense"))
  expect_like_base(rank(character()))
  expect_like_base(rank(c(3, 1, 2)))
  expect_like_base(rank(factor(c("b", "a"))))
})

test_that("lf_xtfrm() returns what base R's xtfrm() returns under the C collation", {
  expect_like_base(xtfrm(c(p = "b", q = "B", r = "a", s = NA, t = "b")))
  expect_like_base(xtfrm(character()))
  expect_like_base(xtfrm(c(3, 1)))
  expect_like_base(xtfrm(factor(c("b", "a"))))
  expect_like_base(xtfrm(as.Date("2024-01-01")))
})

test_that("the ordering replacements refuse text that is not valid UTF-8", {
  expect_error(lf_sort(c("a", invalid_utf8())), class = "localefree_error_invalid_text")
  expect_error(lf_order(bytes_marked()), class = "localefree_error_invalid_text")
  expect_error(lf_rank(invalid_utf8()), class = "localefree_error_invalid_text")
  expect_error(lf_xtfrm(invalid_utf8()), class = "localefree_error_invalid_text")
  expect_identical(lf_sort(c("z", latin1_marked())), c(latin1_marked(), "z"))
  expect_identical(Encoding(lf_sort(c("z", latin1_marked()))[1L]), "latin1")
})

test_that("has_method() finds S3 methods and S4 objects", {
  expect_false(has_method("a", "sort"))
  expect_true(has_method(factor("a"), "Ops"))
  expect_false(has_method(structure("a", class = "foo"), c("Ops", "sort")))
  expect_true(has_method(as.Date("2024-01-01"), "xtfrm"))
  setClass("LfS4Test", representation(x = "character"), where = globalenv())
  withr::defer(removeClass("LfS4Test", where = globalenv()))
  expect_true(has_method(methods::new("LfS4Test", x = "a"), "sort"))
})
