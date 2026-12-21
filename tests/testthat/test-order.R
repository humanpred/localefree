labels <- c("b", "B", "a", "10", "9", "\u00e9", "z", "A")
labels_sorted <- c("10", "9", "A", "B", "a", "b", "z", "\u00e9")

test_that("text_sort() sorts by bytes under every collation", {
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(text_sort(labels), labels_sorted, info = collation)
      expect_identical(text_sort(labels, decreasing = TRUE), rev(labels_sorted), info = collation)
    })
  }
})

test_that("text_sort() is what base R's radix sort and the C collation give", {
  expect_identical(text_sort(labels), sort(labels, method = "radix"))
  withr::with_collate("C", expect_identical(text_sort(labels), sort(labels)))
})

test_that("text_sort() places missing values by na.last and keeps names", {
  x <- c(p = "b", q = NA, r = "a")
  expect_identical(text_sort(x), c(r = "a", p = "b"))
  expect_identical(text_sort(x, na.last = TRUE), c(r = "a", p = "b", q = NA))
  expect_identical(text_sort(x, na.last = FALSE), c(q = NA, r = "a", p = "b"))
  expect_identical(text_sort(x, decreasing = TRUE, na.last = TRUE), c(p = "b", r = "a", q = NA))
})

test_that("text_sort() is stable, also decreasing", {
  x <- c(first = "a", second = "b", third = "a", fourth = "b")
  expect_identical(names(text_sort(x)), c("first", "third", "second", "fourth"))
  expect_identical(names(text_sort(x, decreasing = TRUE)), c("second", "fourth", "first", "third"))
})

test_that("text_sort() of empty, missing and single input", {
  expect_identical(text_sort(character()), character())
  expect_identical(text_sort(NA_character_), character())
  expect_identical(text_sort(NA_character_, na.last = TRUE), NA_character_)
  expect_identical(text_sort("x"), "x")
  expect_identical(text_sort(c(a = "x")), c(a = "x"))
  expect_identical(text_sort(c("", "")), c("", ""))
})

test_that("text_sort() reads Latin-1 as text and refuses bytes and invalid UTF-8", {
  expect_identical(text_sort(c("z", latin1_marked(), "a")), c("a", latin1_marked(), "z"))
  expect_error(text_sort(c("a", bytes_marked())), class = "localefree_error_invalid_text")
  expect_error(text_sort(invalid_utf8()), class = "localefree_error_invalid_text")
})

test_that("text_sort() refuses what is not text and bad arguments", {
  expect_error(text_sort(factor("a")), class = "localefree_error_type")
  expect_error(text_sort(1), class = "localefree_error_type")
  expect_error(text_sort(NULL), class = "localefree_error_type")
  expect_error(text_sort(list("a")), class = "localefree_error_type")
  expect_error(text_sort(NA), class = "localefree_error_type")
  expect_error(text_sort("a", decreasing = NA), class = "localefree_error_argument")
  expect_error(text_sort("a", decreasing = c(TRUE, FALSE)), class = "localefree_error_argument")
  expect_error(text_sort("a", na.last = "keep"), class = "localefree_error_argument")
  expect_error(text_sort("a", na.last = c(TRUE, FALSE)), class = "localefree_error_argument")
})

test_that("text_order() orders by bytes, then by later keys of any locale-free kind", {
  expect_identical(text_order(c("b", "a", "B")), c(3L, 2L, 1L))
  expect_identical(text_order(c("b", "a", "b", "a"), c(2, 2, 1, 1)), c(4L, 2L, 3L, 1L))
  expect_identical(text_order(c("b", "a", "b"), c(TRUE, FALSE, FALSE)), c(2L, 3L, 1L))
  dates <- as.Date(c("2024-02-01", "2024-01-01", "2024-01-01"))
  expect_identical(text_order(c("a", "a", "a"), dates), c(2L, 3L, 1L))
  # A factor is ordered by its codes, as base R orders it.
  f <- factor(c("x", "y", "x"), levels = c("y", "x"))
  expect_identical(text_order(c("a", "a", "a"), f), c(2L, 1L, 3L))
  expect_identical(text_order(f, c("b", "a", "a")), c(2L, 3L, 1L))
  expect_identical(text_order(c(3L, 1L, 2L)), c(2L, 3L, 1L))
  # One `decreasing` for each key.
  expect_identical(
    text_order(c("a", "a", "b"), c("x", "y", "z"), decreasing = c(TRUE, FALSE)),
    c(3L, 1L, 2L)
  )
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(text_order(labels), match(labels_sorted, labels), info = collation)
    })
  }
})

test_that("text_order() places missing values, drops them with na.last = NA, and is stable", {
  x <- c("b", NA, "a", "b")
  expect_identical(text_order(x), c(3L, 1L, 4L, 2L))
  expect_identical(text_order(x, na.last = FALSE), c(2L, 3L, 1L, 4L))
  expect_identical(text_order(x, na.last = NA), c(3L, 1L, 4L))
  expect_identical(text_order(x, decreasing = TRUE), c(1L, 4L, 3L, 2L))
})

test_that("text_order() of empty, missing and single input, and its errors", {
  expect_identical(text_order(character()), integer())
  expect_identical(text_order(character(), integer()), integer())
  expect_identical(text_order(NA_character_), 1L)
  expect_identical(text_order(NA_character_, na.last = NA), integer())
  expect_identical(text_order("a"), 1L)
  expect_error(text_order(), class = "localefree_error_argument")
  expect_error(text_order(c("a", "b"), 1), class = "localefree_error_length")
  expect_error(text_order(character(), 1), class = "localefree_error_length")
  expect_error(text_order(list("a")), class = "localefree_error_type")
  expect_error(text_order("a", NULL), class = "localefree_error_type")
  expect_error(text_order(as.POSIXlt("2024-01-01")), class = "localefree_error_type")
  expect_error(text_order("a", decreasing = c(TRUE, FALSE, TRUE)), class = "localefree_error_argument")
  expect_error(text_order("a", decreasing = NA), class = "localefree_error_argument")
  expect_error(text_order("a", decreasing = "yes"), class = "localefree_error_argument")
  expect_error(text_order("a", na.last = "keep"), class = "localefree_error_argument")
  expect_error(text_order(bytes_marked()), class = "localefree_error_invalid_text")
})

test_that("text_rank() ranks by bytes with every ties method", {
  x <- c(p = "b", q = "a", r = "B", s = "a")
  expect_identical(text_rank(x), c(p = 4, q = 2.5, r = 1, s = 2.5))
  expect_identical(text_rank(x, ties.method = "first"), c(p = 4L, q = 2L, r = 1L, s = 3L))
  expect_identical(text_rank(x, ties.method = "last"), c(p = 4L, q = 3L, r = 1L, s = 2L))
  expect_identical(text_rank(x, ties.method = "min"), c(p = 4L, q = 2L, r = 1L, s = 2L))
  expect_identical(text_rank(x, ties.method = "max"), c(p = 4L, q = 3L, r = 1L, s = 3L))
  withr::with_seed(1L, random <- text_rank(x, ties.method = "random"))
  expect_identical(sort(unname(random[c("q", "s")])), c(2L, 3L))
  expect_identical(unname(random[c("p", "r")]), c(4L, 1L))
  # The same as base R's rank() under the C collation.
  withr::with_collate("C", expect_identical(text_rank(x), rank(x)))
})

test_that("text_rank() handles missing values as rank() does", {
  x <- c("b", NA, "a")
  expect_identical(text_rank(x), c(2, 3, 1))
  expect_identical(text_rank(x, na.last = "keep"), c(2, NA, 1))
  expect_identical(text_rank(x, na.last = FALSE), c(3, 1, 2))
  expect_identical(text_rank(x, na.last = NA), c(2, 1))
  expect_identical(text_rank(character()), numeric())
  expect_identical(text_rank("a"), 1)
  expect_identical(text_rank(NA_character_, na.last = "keep"), NA_real_)
  expect_error(text_rank(1), class = "localefree_error_type")
  expect_error(text_rank("a", na.last = "drop"), class = "localefree_error_argument")
  expect_error(text_rank("a", ties.method = "dense"))
})

test_that("text_key() is a dense integer key in byte order", {
  expect_identical(text_key(c(x = "b", y = "a", z = "b", w = NA)), c(2L, 1L, 2L, NA))
  expect_identical(text_key(character()), integer())
  expect_identical(text_key(NA_character_), NA_integer_)
  expect_identical(text_key("a"), 1L)
  expect_identical(order(text_key(labels)), text_order(labels))
  expect_error(text_key(factor("a")), class = "localefree_error_type")
  expect_error(text_key(invalid_utf8()), class = "localefree_error_invalid_text")
})
