# The root of localefree's sources: LOCALEFREE_SOURCE_ROOT when it is set,
# else the package directory two levels above the tests (devtools::test()),
# else the copy R CMD check unpacks beside them.  Where none is found the
# calling test is skipped, or fails when LOCALEFREE_REQUIRE_SOURCES is "true"
# (the check workflow), so that the scan of the package's own code cannot pass
# by not running.
localefree_source_root <- function() {
  candidates <- c(
    Sys.getenv("LOCALEFREE_SOURCE_ROOT"),
    testthat::test_path("..", ".."),
    testthat::test_path("..", "..", "00_pkg_src", "localefree")
  )
  for (root in candidates[nzchar(candidates)]) {
    if (is_localefree_source(root)) {
      return(normalizePath(root))
    }
  }
  if (identical(Sys.getenv("LOCALEFREE_REQUIRE_SOURCES"), "true")) {
    testthat::fail("LOCALEFREE_REQUIRE_SOURCES is true, but localefree's R sources are not reachable")
  }
  testthat::skip("localefree's R sources are not reachable from the tests")
}

# Whether `root` holds localefree's sources.  An installed package has a
# DESCRIPTION and an R directory too, but no R files in it.
is_localefree_source <- function(root) {
  description <- file.path(root, "DESCRIPTION")
  if (!file.exists(description)) {
    return(FALSE)
  }
  package <- unname(read.dcf(description, fields = "Package")[1L, 1L])
  identical(package, "localefree") && length(list.files(file.path(root, "R"), pattern = "[.][Rr]$")) > 0L
}

# The sites in localefree's own code that the scanner reports and that do not
# depend on the locale, each with its reason.
localefree_excuses <- function() {
  not_text <- "what is not text, or an object with its own methods"
  rbind(
    locale_excuse("R/sort.R", "lf_sort", "sort", paste("base R's sort() for", not_text), n = 3L),
    locale_excuse("R/sort.R", "sort_text_int", c("sort.list", "order"), "the integer key of the text in byte order"),
    locale_excuse("R/sort.R", "partial_sort_text", "sort.int", "the integer key of the text in byte order"),
    locale_excuse("R/sort.R", "order_strict", "order", "integer keys and numbers, by the radix method"),
    locale_excuse("R/sort.R", "order_base", "order", paste("integer keys of text in byte order, and", not_text)),
    locale_excuse("R/sort.R", "lf_rank", "rank", paste("the integer key of text in byte order, or", not_text), n = 2L),
    locale_excuse("R/sort.R", "lf_xtfrm", c("rank", "xtfrm"), paste("the integer key of text, or", not_text)),
    locale_excuse(
      "R/scan.R", "scan_rules",
      c("toupper", "tolower", "casefold", "stri_trans_toupper", "stri_trans_tolower", "stri_trans_totitle"),
      "the names the scanner looks for"
    )
  )
}
