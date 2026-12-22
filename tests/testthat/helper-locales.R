# The collations this session can switch to, the current one first.  A
# collation counts only when it reads back as the one asked for: setting one
# that is not installed warns and leaves the current one in place.
available_collations <- function() {
  candidates <- c("C", "en_US.UTF-8", "de_DE.UTF-8", "tr_TR.UTF-8", "C.UTF-8")
  usable <- vapply(candidates, collation_settable, logical(1))
  unique(c(Sys.getlocale("LC_COLLATE"), candidates[usable]))
}

collation_settable <- function(locale) {
  identical(suppressWarnings(withr::with_collate(locale, Sys.getlocale("LC_COLLATE"))), locale)
}

# The Turkish UTF-8 locales this machine can set for LC_CTYPE, by the same
# read-back rule.
turkish_ctype_locales <- function() {
  candidates <- c("tr_TR.UTF-8", "tr_TR.utf8")
  candidates[vapply(candidates, ctype_settable, logical(1))]
}

ctype_settable <- function(locale) {
  identical(suppressWarnings(withr::with_locale(c(LC_CTYPE = locale), Sys.getlocale("LC_CTYPE"))), locale)
}

# Set stringi's default locale for the rest of the calling test, restoring it
# when the test ends, failing expectations included.
local_stringi_locale <- function(locale, env = parent.frame()) {
  old <- suppressMessages(stringi::stri_locale_get())
  suppressMessages(stringi::stri_locale_set(locale))
  withr::defer(suppressMessages(stringi::stri_locale_set(old)), envir = env)
  invisible(old)
}

# Whether stringi's own case mapping follows its default locale on this build:
# with `locale` as the default, a mapping that locale changes.
stringi_follows_default <- function(locale) {
  local_stringi_locale(locale)
  if (locale == "lt_LT") {
    return(identical(stringi::stri_trans_tolower("\u00cc"), "i\u0307\u0300"))
  }
  identical(stringi::stri_trans_toupper("i"), "\u0130")
}

# Skip the calling test where stringi does not case by its default locale,
# which is so on some builds (one compiled from source for R 4.1 sets and
# reports the default locale and still cases by the root locale); fail
# instead when LOCALEFREE_REQUIRE_STRINGI_LOCALE is "true" (the CI jobs where
# it holds).
skip_unless_stringi_follows <- function(locale) {
  if (stringi_follows_default(locale)) {
    return(invisible(TRUE))
  }
  if (identical(Sys.getenv("LOCALEFREE_REQUIRE_STRINGI_LOCALE"), "true")) {
    testthat::fail(sprintf("LOCALEFREE_REQUIRE_STRINGI_LOCALE is true, but stringi does not case by %s", locale))
  }
  testthat::skip(sprintf("stringi on this build does not follow its default locale (%s) in case mapping", locale))
}

# A string with a mark of "bytes"; R cannot mark ASCII text so, so it holds
# a byte above 0x7f.
bytes_marked <- function() {
  x <- "\u00e7abc"
  Encoding(x) <- "bytes"
  x
}

# Bytes that are not valid UTF-8 (a lone Latin-1 c-cedilla), unmarked.
invalid_utf8 <- function() {
  rawToChar(as.raw(c(0x66, 0x61, 0xe7, 0x61, 0x64, 0x65)))
}

latin1_marked <- function() {
  x <- rawToChar(as.raw(c(0x66, 0x61, 0xe7, 0x61, 0x64, 0x65)))
  Encoding(x) <- "latin1"
  x
}

# What evaluating `expr` gives: its value, the messages of its warnings in
# order, and the message of its error (NULL when there is none).  Two calls
# that should behave alike are compared with expect_identical() on this.
outcome <- function(expr) {
  value <- NULL
  warnings <- testthat::capture_warnings(value <- tryCatch(expr, error = identity))
  if (inherits(value, "error")) {
    return(list(value = NULL, warnings = warnings, error = conditionMessage(value)))
  }
  list(value = value, warnings = warnings, error = NULL)
}

# A Turkish session locale in which base R's toupper() follows the locale
# (Windows R keeps its own case tables in every locale), set for LC_CTYPE for
# the rest of the calling test; the test is skipped where there is none, and
# fails instead when LOCALEFREE_REQUIRE_TURKISH is "true" (the CI job that
# installs the locale).
local_turkish_ctype <- function(env = parent.frame()) {
  for (locale in turkish_ctype_locales()) {
    if (withr::with_locale(c(LC_CTYPE = locale), identical(toupper("i"), "\u0130"))) {
      withr::local_locale(c(LC_CTYPE = locale), .local_envir = env)
      return(invisible(locale))
    }
  }
  if (identical(Sys.getenv("LOCALEFREE_REQUIRE_TURKISH"), "true")) {
    testthat::fail(
      "LOCALEFREE_REQUIRE_TURKISH is true, but no Turkish locale makes toupper(\"i\") the dotted capital I"
    )
  }
  testthat::skip("no Turkish session locale in which base R's toupper() follows the locale")
}

# Expect `expr`, written with base R's function names, to give the same value,
# warnings and error with the replacements of lf_replacements() bound in place
# of base R's functions, under every collation this session can set, as base R
# gives under the collation "C", whose order is the byte order.
expect_like_base <- function(expr, env = parent.frame()) {
  expr <- substitute(expr)
  base <- withr::with_collate("C", outcome(eval(expr, env)))
  mask <- list2env(lf_replacements(), parent = env)
  for (collation in available_collations()) {
    got <- withr::with_collate(collation, outcome(eval(expr, mask)))
    expect_identical(got, base, info = paste(collation, paste(deparse(expr), collapse = " ")))
  }
  invisible(base)
}

# Set LC_CTYPE to the first of `candidates` this machine can set, for the rest
# of the calling test; skip where none can be set, or fail when `required`
# names an environment variable that is "true".
local_ctype <- function(candidates, required = NULL, env = parent.frame()) {
  for (locale in candidates) {
    if (ctype_settable(locale)) {
      # Windows R warns that a code page other than UTF-8 "may cause problems":
      # that is what these tests are about.
      suppressWarnings(withr::local_locale(c(LC_CTYPE = locale), .local_envir = env))
      return(invisible(locale))
    }
  }
  if (!is.null(required) && identical(Sys.getenv(required), "true")) {
    testthat::fail(sprintf("%s is true, but none of %s can be set", required, paste(candidates, collapse = ", ")))
  }
  testthat::skip(sprintf("none of the locales %s can be set here", paste(candidates, collapse = ", ")))
}

# A logical NA argument as NA_character_ (or as NA_integer_), with its
# attributes, for comparing the strict functions' reading of a logical NA.
missing_text_arg <- function(arg) {
  if (!is.logical(arg) || !all(is.na(arg))) {
    return(arg)
  }
  out <- rep(NA_character_, length(arg))
  attributes(out) <- attributes(arg)
  out
}

missing_integer_arg <- function(arg) {
  if (!is.logical(arg) || !all(is.na(arg)) || length(arg) == 0L) {
    return(arg)
  }
  out <- rep(NA_integer_, length(arg))
  attributes(out) <- attributes(arg)
  out
}

# An empty logical argument as an empty character vector.
empty_logical_as_text <- function(arg) {
  if (is.logical(arg) && length(arg) == 0L) character() else arg
}
