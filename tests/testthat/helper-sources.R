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
    description <- file.path(root, "DESCRIPTION")
    if (file.exists(description) && dir.exists(file.path(root, "R")) &&
      identical(unname(read.dcf(description, fields = "Package")[1L, 1L]), "localefree")) {
      return(normalizePath(root))
    }
  }
  if (identical(Sys.getenv("LOCALEFREE_REQUIRE_SOURCES"), "true")) {
    testthat::fail("LOCALEFREE_REQUIRE_SOURCES is true, but localefree's R sources are not reachable from the tests")
  }
  testthat::skip("localefree's R sources are not reachable from the tests")
}

# The sites in localefree's own code that the scanner reports and that do not
# depend on the locale, each with its reason.
localefree_excuses <- function() {
  rbind(
    locale_excuse("R/base-order.R", "lf_sort", "sort", "base R's sort() for what is not text, or an object with its own sort()"),
    locale_excuse("R/base-order.R", "sort_text", "sort.int", "the integer key of the text in byte order"),
    locale_excuse("R/base-order.R", "lf_order", "order", "integer keys of text in byte order, and keys that are not text"),
    locale_excuse("R/base-order.R", "lf_rank", "rank", "the integer key of the text in byte order, or what is not text"),
    locale_excuse("R/base-order.R", "lf_xtfrm", c("rank", "xtfrm"), "the integer key of the text, or what is not text"),
    locale_excuse("R/order.R", "text_order", "order", "integer keys and numbers, by the radix method"),
    locale_excuse("R/order.R", "text_rank", "rank", "the integer key of the text in byte order"),
    locale_excuse(
      "R/scan.R", "scan_rules", c("toupper", "tolower", "casefold", "stri_trans_toupper", "stri_trans_tolower", "stri_trans_totitle"),
      "the names the scanner looks for"
    )
  )
}
