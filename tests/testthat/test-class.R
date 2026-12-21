x_plain <- c(p = "b", q = "B", r = "a", s = "\u00e9", t = "z")

test_that("localefree() makes a vctrs character vector of UTF-8 text, names kept", {
  x <- localefree(x_plain)
  expect_s3_class(x, c("localefree", "vctrs_vctr", "character"), exact = TRUE)
  expect_true(is.character(x))
  expect_true(is_localefree(x))
  expect_false(is_localefree(x_plain))
  expect_identical(vctrs::vec_data(x), x_plain)
  expect_identical(names(x), names(x_plain))
  expect_identical(localefree(), vctrs::new_vctr(character(), class = "localefree", inherit_base_type = TRUE))
  expect_identical(length(localefree(NA_character_)), 1L)
  expect_identical(vctrs::vec_data(localefree(latin1_marked())), "fa\u00e7ade")
  expect_identical(localefree(x), x)
})

test_that("localefree() refuses what is not text", {
  expect_error(localefree(1), class = "localefree_error_type")
  expect_error(localefree(factor("a")), class = "localefree_error_type")
  expect_error(localefree(NULL), class = "localefree_error_type")
  expect_error(localefree(NA), class = "localefree_error_type")
  expect_error(localefree(invalid_utf8()), class = "localefree_error_invalid_text")
  expect_error(localefree(bytes_marked()), class = "localefree_error_invalid_text")
})

test_that("as_localefree() takes text, factors and localefree vectors", {
  x <- localefree(x_plain)
  expect_identical(as_localefree(x), x)
  expect_identical(as_localefree(x_plain), x)
  expect_identical(as_localefree(factor(c(a = "b", b = "a"))), localefree(c(a = "b", b = "a")))
  expect_identical(as_localefree(character()), localefree())
  expect_error(as_localefree(1), class = "localefree_error_type")
  expect_error(as_localefree(TRUE), class = "localefree_error_type")
  expect_error(as_localefree(list("a")), class = "localefree_error_type")
})

test_that("sorting, ordering, ranking and comparing follow the bytes under every collation", {
  x <- localefree(x_plain)
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(sort(x), localefree(text_sort(x_plain)), info = collation)
      expect_identical(sort(x, decreasing = TRUE), localefree(text_sort(x_plain, decreasing = TRUE)), info = collation)
      expect_identical(order(x), text_order(x_plain), info = collation)
      expect_identical(rank(x), text_rank(x_plain), info = collation)
      expect_identical(xtfrm(x), text_key(x_plain), info = collation)
      expect_identical(x < "a", text_lt(x_plain, "a"), info = collation)
      expect_identical(x <= "a", text_le(x_plain, "a"), info = collation)
      expect_identical("a" > x, text_gt("a", x_plain), info = collation)
      expect_identical(x >= x, text_ge(x_plain, x_plain), info = collation)
      expect_identical(min(x), localefree("B"), info = collation)
      expect_identical(max(x, "Z"), localefree("\u00e9"), info = collation)
      expect_identical(range(x), localefree(c("B", "\u00e9")), info = collation)
      expect_identical(median(x), localefree("b"), info = collation)
      expect_identical(pmin(x, "a"), localefree(c(p = "a", q = "B", r = "a", s = "a", t = "a")), info = collation)
      expect_identical(vctrs::vec_sort(x), sort(x), info = collation)
    })
  }
})

test_that("the methods keep missing values and refuse what Layer 1 refuses", {
  x <- localefree(c("b", NA, "a"))
  expect_identical(sort(x), localefree(c("a", "b")))
  expect_identical(sort(x, na.last = TRUE), localefree(c("a", "b", NA)))
  expect_identical(max(x), localefree(NA_character_))
  expect_identical(max(x, na.rm = TRUE), localefree("b"))
  expect_identical(median(x), localefree(NA_character_))
  expect_identical(median(x, na.rm = TRUE, even = "lower"), localefree("a"))
  expect_error(median(x, na.rm = TRUE), class = "localefree_error_even")
  expect_error(max(localefree()), class = "localefree_error_empty")
  expect_error(max(x, 1), class = "localefree_error_type")
  expect_error(x < 1, class = "localefree_error_type")
  expect_error(sum(x))
  expect_error(x + 1)
  expect_identical(x == "a", c(FALSE, NA, TRUE))
  expect_identical(x != "a", c(TRUE, NA, FALSE))
  expect_identical(!is.na(x), c(TRUE, FALSE, TRUE))
})

test_that("the class combines with plain text in either order under vctrs, and with c() when it comes first", {
  x <- localefree(c("b", "a"))
  expect_identical(c(x, "z"), localefree(c("b", "a", "z")))
  expect_identical(vctrs::vec_c("z", x), localefree(c("z", "b", "a")))
  expect_identical(vctrs::vec_c(x, x), localefree(c("b", "a", "b", "a")))
  expect_identical(vctrs::vec_ptype2(x, "z"), localefree())
  expect_identical(vctrs::vec_ptype2("z", x), localefree())
  expect_identical(vctrs::vec_cast("z", localefree()), localefree("z"))
  expect_identical(vctrs::vec_cast(x, character()), c("b", "a"))
  expect_identical(vctrs::vec_cast(x, localefree()), x)
  expect_error(vctrs::vec_c(x, 1))
  expect_error(vctrs::vec_cast(invalid_utf8(), localefree()), class = "localefree_error_invalid_text")
  # Base R's c() dispatches on its first argument only.
  expect_identical(c("z", x), c("z", "b", "a"))
})

test_that("subsetting, repeating, unique and data frames keep the class", {
  x <- localefree(c(p = "b", q = "B", r = "b"))
  expect_identical(x[2:3], localefree(c(q = "B", r = "b")))
  expect_identical(rep(x, 2L)[4L], localefree(c(p = "b")))
  expect_identical(unique(unname(x)), localefree(c("b", "B")))
  d <- data.frame(k = unname(x), v = 1:3)
  expect_true(is_localefree(d$k))
  expect_identical(d[order(d$k), "v"], c(2L, 1L, 3L))
  expect_true(is_localefree(rbind(d, data.frame(k = "z", v = 4L))$k))
})

test_that("dplyr orders and combines the class by its bytes", {
  skip_if_not_installed("dplyr")
  x <- localefree(c("b", "B", "a", "\u00e9"))
  d <- data.frame(k = x, v = 1:4)
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(dplyr::arrange(d, k)$v, c(2L, 3L, 1L, 4L), info = collation)
      expect_identical(dplyr::arrange(d, dplyr::desc(k))$v, c(4L, 1L, 3L, 2L), info = collation)
    })
  }
  expect_identical(dplyr::if_else(c(TRUE, FALSE, TRUE, FALSE), x, "z"), localefree(c("b", "z", "a", "z")))
  expect_identical(dplyr::if_else(c(TRUE, FALSE, TRUE, FALSE), "z", x), localefree(c("z", "B", "z", "\u00e9")))
  expect_true(is_localefree(dplyr::bind_rows(data.frame(k = "z"), d)$k))
})

test_that("the class prints and formats its text", {
  x <- localefree(c(a = "b", b = NA))
  expect_identical(format(x), format(c(a = "b", b = NA)))
  expect_identical(vctrs::vec_ptype_abbr(x), "lfree")
  expect_identical(vctrs::vec_ptype_full(x), "localefree")
  expect_output(print(x), "<localefree[2]>", fixed = TRUE)
  expect_identical(as.character(x), c("b", NA))
})

test_that("the comparison proxy and the order proxy give the byte order", {
  x <- localefree(c("b", "B", "\u00e9", "z"))
  expect_identical(vctrs::vec_compare(x, localefree(c("a", "a", "z", "\u00e9"))), c(1L, -1L, 1L, -1L))
  expect_identical(vctrs::vec_proxy_order(x), c(2L, 1L, 4L, 3L))
  expect_identical(vctrs::vec_rank(x), c(2L, 1L, 4L, 3L))
})
