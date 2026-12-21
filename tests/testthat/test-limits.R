# Every row of localefree_limits() is evaluated against the class, so the
# table on the help page of localefree() is the class's measured behaviour.

limits_x <- function() {
  localefree(c("b", "B", "a"))
}

# A collation under which the byte order and the session's order differ, so
# that "keeps the byte order" and "ignores the class" can be told apart.
differing_collation <- function() {
  for (collation in available_collations()) {
    differs <- withr::with_collate(collation, !identical(sort(c("b", "B", "a")), c("B", "a", "b")))
    if (differs) {
      return(collation)
    }
  }
  NULL
}

limits_value <- function(value) {
  if (is_localefree(value)) vctrs::vec_data(value) else value
}

limits_eval <- function(call, x) {
  eval(parse(text = call, keep.source = FALSE)[[1L]], list(x = x), globalenv())
}

test_that("every row of localefree_limits() is what the class does", {
  collation <- differing_collation()
  skip_if(is.null(collation), "no collation here orders text otherwise than by bytes")
  limits <- localefree_limits()
  x <- limits_x()
  plain <- vctrs::vec_data(x)
  for (i in seq_len(nrow(limits))) {
    row <- limits[i, ]
    if (!is.na(row$needs) && !requireNamespace(row$needs, quietly = TRUE)) {
      next
    }
    got <- withr::with_collate(collation, limits_eval(row$call, x))
    on_plain_c <- withr::with_collate("C", limits_eval(row$call, plain))
    on_plain_session <- withr::with_collate(collation, limits_eval(row$call, plain))
    info <- paste(row$call, "--", row$result)
    if (row$result %in% c("keeps the byte order", "no locale involved")) {
      expect_identical(limits_value(got), on_plain_c, info = info)
    } else {
      expect_identical(limits_value(got), on_plain_session, info = info)
    }
    if (row$result %in% c("keeps the byte order", "ignores the class") && !identical(on_plain_c, on_plain_session)) {
      # The call orders text: its result tells the byte order from the session's.
      expect_identical(
        identical(limits_value(got), on_plain_c), row$result == "keeps the byte order",
        info = info
      )
    }
    if (is.na(row$class_kept)) {
      expect_false(is.character(got) && !is.factor(got), info = info)
    } else {
      expect_true(is.character(got), info = info)
      expect_identical(is_localefree(got), row$class_kept, info = info)
    }
  }
})

test_that("each kind of result in localefree_limits() is shown by at least one call that orders text", {
  limits <- localefree_limits()
  expect_setequal(
    unique(limits$result),
    c("keeps the byte order", "no locale involved", "drops the class", "ignores the class")
  )
  expect_false(anyDuplicated(limits$call) > 0L)
  expect_true(all(limits$needs[!is.na(limits$needs)] %in% "dplyr"))
})

test_that("the help page table is built from localefree_limits()", {
  md <- strsplit(limits_markdown(), "\n", fixed = TRUE)[[1L]]
  limits <- localefree_limits()
  expect_identical(length(md), nrow(limits) + 2L)
  expect_identical(md[1L], "| Call | Result | Still `localefree` | Note |")
  expect_identical(md[3L], "| `sort(x)` | keeps the byte order | yes |  |")
  expect_true(any(grepl("`order(x)` | keeps the byte order |  |", md, fixed = TRUE)))
})
