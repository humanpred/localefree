labels <- c("b", "B", "a", "10", "9", "\u00e9", "z", "A")
labels_sorted <- c("10", "9", "A", "B", "a", "b", "z", "\u00e9")

test_that("lf_sort() sorts by bytes under every collation", {
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(lf_sort(labels), labels_sorted, info = collation)
      expect_identical(lf_sort(labels, decreasing = TRUE), rev(labels_sorted), info = collation)
    })
  }
})

test_that("lf_sort() is what base R's radix sort and the C collation give", {
  expect_identical(lf_sort(labels), sort(labels, method = "radix"))
  withr::with_collate("C", expect_identical(lf_sort(labels), sort(labels)))
})

test_that("lf_sort() places missing values by na.last and keeps names", {
  x <- c(p = "b", q = NA, r = "a")
  expect_identical(lf_sort(x), c(r = "a", p = "b"))
  expect_identical(lf_sort(x, na.last = TRUE), c(r = "a", p = "b", q = NA))
  expect_identical(lf_sort(x, na.last = FALSE), c(q = NA, r = "a", p = "b"))
  expect_identical(lf_sort(x, decreasing = TRUE, na.last = TRUE), c(p = "b", r = "a", q = NA))
})

test_that("lf_sort() is stable, also decreasing", {
  x <- c(first = "a", second = "b", third = "a", fourth = "b")
  expect_identical(names(lf_sort(x)), c("first", "third", "second", "fourth"))
  expect_identical(names(lf_sort(x, decreasing = TRUE)), c("second", "fourth", "first", "third"))
})

test_that("lf_sort() of empty, missing and single input", {
  expect_identical(lf_sort(character()), character())
  expect_identical(lf_sort(NA_character_), character())
  expect_identical(lf_sort(NA_character_, na.last = TRUE), NA_character_)
  expect_identical(lf_sort("x"), "x")
  expect_identical(lf_sort(c(a = "x")), c(a = "x"))
  expect_identical(lf_sort(c("", "")), c("", ""))
})

test_that("lf_sort() reads Latin-1 as text and refuses bytes and invalid UTF-8", {
  expect_identical(lf_sort(c("z", latin1_marked(), "a")), c("a", latin1_marked(), "z"))
  expect_error(lf_sort(c("a", bytes_marked())), class = "localefree_error_invalid_text")
  expect_error(lf_sort(invalid_utf8()), class = "localefree_error_invalid_text")
})

test_that("lf_sort() refuses what is not text and bad arguments", {
  expect_error(lf_sort(factor("a")), class = "localefree_error_type")
  expect_error(lf_sort(1), class = "localefree_error_type")
  expect_error(lf_sort(NULL), class = "localefree_error_type")
  expect_error(lf_sort(list("a")), class = "localefree_error_type")
  expect_error(lf_sort(NA_integer_), class = "localefree_error_type")
  expect_error(lf_sort("a", decreasing = NA), class = "localefree_error_argument")
  expect_error(lf_sort("a", decreasing = c(TRUE, FALSE)), class = "localefree_error_argument")
  expect_error(lf_sort("a", na.last = "keep"), class = "localefree_error_argument")
  expect_error(lf_sort("a", na.last = c(TRUE, FALSE)), class = "localefree_error_argument")
})

test_that("lf_order() orders by bytes, then by later keys of any locale-free kind", {
  expect_identical(lf_order(c("b", "a", "B")), c(3L, 2L, 1L))
  expect_identical(lf_order(c("b", "a", "b", "a"), c(2, 2, 1, 1)), c(4L, 2L, 3L, 1L))
  expect_identical(lf_order(c("b", "a", "b"), c(TRUE, FALSE, FALSE)), c(2L, 3L, 1L))
  dates <- as.Date(c("2024-02-01", "2024-01-01", "2024-01-01"))
  expect_identical(lf_order(c("a", "a", "a"), dates), c(2L, 3L, 1L))
  # A factor is ordered by its codes, as base R orders it.
  f <- factor(c("x", "y", "x"), levels = c("y", "x"))
  expect_identical(lf_order(c("a", "a", "a"), f), c(2L, 1L, 3L))
  expect_identical(lf_order(f, c("b", "a", "a")), c(2L, 3L, 1L))
  expect_identical(lf_order(c(3L, 1L, 2L)), c(2L, 3L, 1L))
  # One `decreasing` for each key.
  expect_identical(
    lf_order(c("a", "a", "b"), c("x", "y", "z"), decreasing = c(TRUE, FALSE)),
    c(3L, 1L, 2L)
  )
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(lf_order(labels), match(labels_sorted, labels), info = collation)
    })
  }
})

test_that("lf_order() places missing values, drops them with na.last = NA, and is stable", {
  x <- c("b", NA, "a", "b")
  expect_identical(lf_order(x), c(3L, 1L, 4L, 2L))
  expect_identical(lf_order(x, na.last = FALSE), c(2L, 3L, 1L, 4L))
  expect_identical(lf_order(x, na.last = NA), c(3L, 1L, 4L))
  expect_identical(lf_order(x, decreasing = TRUE), c(1L, 4L, 3L, 2L))
})

test_that("lf_order() of empty, missing and single input, and its errors", {
  expect_identical(lf_order(character()), integer())
  expect_identical(lf_order(character(), integer()), integer())
  expect_identical(lf_order(NA_character_), 1L)
  expect_identical(lf_order(NA_character_, na.last = NA), integer())
  expect_identical(lf_order("a"), 1L)
  expect_error(lf_order(), class = "localefree_error_argument")
  expect_error(lf_order(c("a", "b"), 1), class = "localefree_error_length")
  expect_error(lf_order(character(), 1), class = "localefree_error_length")
  expect_error(lf_order(list("a")), class = "localefree_error_type")
  expect_error(lf_order("a", NULL), class = "localefree_error_type")
  expect_error(lf_order(as.POSIXlt("2024-01-01")), class = "localefree_error_type")
  expect_error(lf_order("a", decreasing = c(TRUE, FALSE, TRUE)), class = "localefree_error_argument")
  expect_error(lf_order("a", decreasing = NA), class = "localefree_error_argument")
  expect_error(lf_order("a", decreasing = "yes"), class = "localefree_error_argument")
  expect_error(lf_order("a", na.last = "keep"), class = "localefree_error_argument")
  expect_error(lf_order(bytes_marked()), class = "localefree_error_invalid_text")
})

test_that("lf_rank() ranks by bytes with every ties method", {
  x <- c(p = "b", q = "a", r = "B", s = "a")
  expect_identical(lf_rank(x), c(p = 4, q = 2.5, r = 1, s = 2.5))
  expect_identical(lf_rank(x, ties.method = "first"), c(p = 4L, q = 2L, r = 1L, s = 3L))
  expect_identical(lf_rank(x, ties.method = "last"), c(p = 4L, q = 3L, r = 1L, s = 2L))
  expect_identical(lf_rank(x, ties.method = "min"), c(p = 4L, q = 2L, r = 1L, s = 2L))
  expect_identical(lf_rank(x, ties.method = "max"), c(p = 4L, q = 3L, r = 1L, s = 3L))
  withr::with_seed(1L, random <- lf_rank(x, ties.method = "random"))
  expect_identical(sort(unname(random[c("q", "s")])), c(2L, 3L))
  expect_identical(unname(random[c("p", "r")]), c(4L, 1L))
  # The same as base R's rank() under the C collation.
  withr::with_collate("C", expect_identical(lf_rank(x), rank(x)))
})

test_that("lf_rank() handles missing values as rank() does", {
  x <- c("b", NA, "a")
  expect_identical(lf_rank(x), c(2, 3, 1))
  expect_identical(lf_rank(x, na.last = "keep"), c(2, NA, 1))
  expect_identical(lf_rank(x, na.last = FALSE), c(3, 1, 2))
  expect_identical(lf_rank(x, na.last = NA), c(2, 1))
  expect_identical(lf_rank(character()), numeric())
  expect_identical(lf_rank("a"), 1)
  expect_identical(lf_rank(NA_character_, na.last = "keep"), NA_real_)
  expect_error(lf_rank(1), class = "localefree_error_type")
  expect_error(lf_rank("a", na.last = "drop"), class = "localefree_error_argument")
  expect_error(lf_rank("a", ties.method = "dense"), class = "localefree_error_argument")
})

test_that("lf_xtfrm() is the minimum rank in byte order, and byte_key() a dense key", {
  expect_identical(lf_xtfrm(c(x = "b", y = "a", z = "b", w = NA)), c(2L, 1L, 2L, NA))
  expect_identical(lf_xtfrm(c("c", "a", "a", "b")), c(4L, 1L, 1L, 3L))
  expect_identical(lf_xtfrm(character()), integer())
  expect_identical(lf_xtfrm(NA_character_), NA_integer_)
  expect_identical(lf_xtfrm("a"), 1L)
  expect_identical(order(lf_xtfrm(labels)), lf_order(labels))
  expect_error(lf_xtfrm(factor("a")), class = "localefree_error_type")
  expect_error(lf_xtfrm(1), class = "localefree_error_type")
  expect_error(lf_xtfrm(invalid_utf8()), class = "localefree_error_invalid_text")
  expect_identical(byte_key(c("c", "a", "a", NA, "b")), c(3L, 1L, 1L, NA, 2L))
})

# Base mode ------------------------------------------------------------------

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
      expect_identical(lf_sort(x, partial = 2L, strict = FALSE)[2L], "a", info = collation)
      expect_identical(lf_sort(x, partial = c(1L, 5L), strict = FALSE)[c(1L, 5L)], c("B", "\u00e9"), info = collation)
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
    got <- withr::with_seed(3L, withr::with_collate(collation, lf_rank(x, ties.method = "random", strict = FALSE)))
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

test_that("base-mode sort() binds positional arguments as base R does", {
  x <- c("b", "a", NA)
  expect_identical(lf_sort(x, FALSE, TRUE, strict = FALSE), c("a", "b", NA))
  expect_identical(lf_replacements()$sort(x, FALSE, TRUE), sort(x, FALSE, TRUE))
  expect_identical(lf_sort(x, TRUE, FALSE, strict = FALSE), c(NA, "b", "a"))
})

test_that("base-mode partial sorting is base R's own, bounds and missing values included", {
  named <- c(d = "b", e = "a", f = NA, g = "B", h = "a")
  for (case in list(
    list(partial = 0L, na.last = FALSE), list(partial = 10L, na.last = TRUE), list(partial = 10L, na.last = FALSE),
    list(partial = 2L, na.last = TRUE), list(partial = 2L, na.last = NA), list(partial = c(1L, 3L), na.last = FALSE)
  )) {
    for (method in c("auto", "shell", "quick", "qu")) {
      args <- c(list(named), case, list(method = method))
      base <- withr::with_collate("C", outcome(do.call(sort, args)))
      expect_identical(outcome(do.call(lf_sort, c(args, list(strict = FALSE)))), base, info = paste(case, method))
    }
  }
})
