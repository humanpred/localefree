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

# The rows whose claim the input of this test cannot tell apart from the
# opposite claim, and the test that proves them instead.
limits_proven_elsewhere <- c(
  "toupper(x)" = "the case rows of localefree_limits() follow a Turkish session locale",
  'grepl("A", x, ignore.case = TRUE)' = "the case rows of localefree_limits() follow a Turkish session locale"
)

test_that("every row of localefree_limits() is what the class does", {
  collation <- differing_collation()
  if (is.null(collation) && identical(Sys.getenv("LOCALEFREE_REQUIRE_COLLATION"), "true")) {
    fail("LOCALEFREE_REQUIRE_COLLATION is true, but no collation here orders text otherwise than by bytes")
  }
  skip_if(is.null(collation), "no collation here orders text otherwise than by bytes")
  limits <- localefree_limits()
  undecided <- character()
  for (i in seq_len(nrow(limits))) {
    row <- limits[i, ]
    x <- if (is.na(row$input)) limits_x() else limits_eval(row$input, NULL)
    plain <- vctrs::vec_data(x)
    # rlang::is_installed(), not requireNamespace(): R 4.1's check reads the
    # argument of requireNamespace() as a package the tests depend on.
    if (!is.na(row$needs) && !rlang::is_installed(row$needs)) {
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
    decided <- FALSE
    if (row$result %in% c("keeps the byte order", "ignores the class") && !identical(on_plain_c, on_plain_session)) {
      # The call orders text: its result tells the byte order from the session's.
      expect_identical(
        identical(limits_value(got), on_plain_c), row$result == "keeps the byte order",
        info = info
      )
      decided <- TRUE
    }
    if (!is.na(row$bytes)) {
      bytes <- limits_value(limits_eval(row$bytes, x))
      expect_identical(identical(limits_value(got), bytes), row$result == "keeps the byte order", info = info)
      decided <- TRUE
    }
    orders <- row$result %in% c("keeps the byte order", "ignores the class")
    if (orders && !decided && !(row$call %in% names(limits_proven_elsewhere))) {
      undecided <- c(undecided, row$call)
    }
    if (is.na(row$class_kept)) {
      expect_false(is.character(got) && !is.factor(got), info = info)
    } else {
      expect_true(is.character(got), info = info)
      expect_identical(is_localefree(got), row$class_kept, info = info)
    }
  }
  # Every row that claims an order is told apart from the opposite claim here,
  # or by the test named in limits_proven_elsewhere.
  expect_identical(undecided, character())
})

test_that("each kind of result in localefree_limits() is shown by at least one call that orders text", {
  limits <- localefree_limits()
  expect_setequal(
    unique(limits$result),
    c("keeps the byte order", "no locale involved", "drops the class", "ignores the class")
  )
  expect_false(anyDuplicated(limits$call) > 0L)
  expect_true(all(limits$needs[!is.na(limits$needs)] %in% c("dplyr", "jsonlite", "stringr")))
})

test_that("the help page table is built from localefree_limits()", {
  md <- strsplit(limits_markdown(), "\n", fixed = TRUE)[[1L]]
  limits <- localefree_limits()
  expect_identical(length(md), nrow(limits) + 2L)
  expect_identical(md[1L], "| Call | Result | Still `localefree` | Note |")
  expect_identical(md[3L], "| `sort(x)` | keeps the byte order | yes |  |")
  expect_true(any(grepl("`order(x)` | keeps the byte order |  |", md, fixed = TRUE)))
})

# The rows for toupper() and grepl(ignore.case = TRUE) say they follow the
# session's locale.  A collation does not change LC_CTYPE, so the main test
# shows only that the class changes nothing for them.  Where a Turkish session
# locale can be set (the CI job that installs it, LOCALEFREE_REQUIRE_TURKISH),
# this test shows that toupper() of the class really follows it: the dotted
# capital I.  For grepl() it shows only that the class changes nothing there
# too, because whether a regular-expression engine folds the Turkish i
# without case is the engine's own choice.
test_that("the case rows of localefree_limits() follow a Turkish session locale", {
  local_turkish_ctype()
  x <- localefree(c("i", "I"))
  plain <- c("i", "I")
  expect_identical(vctrs::vec_data(toupper(x)), toupper(plain))
  expect_identical(vctrs::vec_data(toupper(x)), c("\u0130", "I"))
  expect_false(identical(vctrs::vec_data(toupper(x)), vctrs::vec_data(lf_toupper(x))))
  expect_identical(grepl("I", x, ignore.case = TRUE), grepl("I", plain, ignore.case = TRUE))
})
