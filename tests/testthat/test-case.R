test_that("lf_toupper() and lf_tolower() change ASCII case and nothing else", {
  expect_identical(lf_toupper(c("pc", "Ex", "vs ", " dm", "a1-b", "", NA)), c("PC", "EX", "VS ", " DM", "A1-B", "", NA))
  expect_identical(lf_tolower(c("PC", "Ex", "CSV", " XLSX ", "", NA)), c("pc", "ex", "csv", " xlsx ", "", NA))
  expect_identical(lf_toupper(paste(letters, collapse = "")), paste(LETTERS, collapse = ""))
  expect_identical(lf_tolower(paste(LETTERS, collapse = "")), paste(letters, collapse = ""))
  # Every printable ASCII character: the letters change, nothing else does.
  ascii <- intToUtf8(32:126, multiple = TRUE)
  az <- paste(letters, collapse = "")
  upper_az <- paste(LETTERS, collapse = "")
  expect_identical(lf_toupper(ascii), chartr(az, upper_az, ascii))
  expect_identical(lf_tolower(ascii), chartr(upper_az, az, ascii))
})

test_that("lf_toupper() and lf_tolower() use Unicode's full case mapping", {
  expect_identical(lf_toupper(c("stra\u00dfe", "\u00df")), c("STRASSE", "SS"))
  expect_identical(lf_tolower(c("STRASSE", "\u00df", "\u1e9e")), c("strasse", "\u00df", "\u00df"))
  expect_identical(lf_toupper(c("i", "I", "\u0130", "\u0131")), c("I", "I", "\u0130", "I"))
  expect_identical(lf_tolower(c("i", "I", "\u0130", "\u0131")), c("i", "i", "i\u0307", "\u0131"))
  expect_identical(lf_tolower("\u03a3\u0391\u03a3"), "\u03c3\u03b1\u03c2")
  expect_identical(lf_toupper("\ufb01ve"), "FIVE")
  expect_identical(lf_toupper(c("\u00e9", "\u00f1")), c("\u00c9", "\u00d1"))
})

test_that("lf_fold() is Unicode's full case folding", {
  expect_identical(lf_fold(c("Stra\u00dfe", "STRASSE", "STRA\u1e9eE")), rep("strasse", 3L))
  expect_identical(lf_fold(c("I", "\u0130", "\u0131", "i")), c("i", "i\u0307", "\u0131", "i"))
  expect_identical(lf_fold(c("\ufb01ve", "\u03a3\u038a\u03a3")), c("five", "\u03c3\u03af\u03c3"))
  expect_identical(lf_fold(c(" A ", NA)), c(" a ", NA))
})

# The premise of the next test: stringi's own calls without a fixed locale
# follow its default locale, so that the next test proves something where
# they do.  Some builds of stringi set and report the default locale but do
# not case by it; there this test is skipped (see skip_unless_stringi_follows()).
test_that("stringi's own case mapping follows its default locale, \"root\" and \"und\" included", {
  for (locale in c("tr_TR", "az_AZ")) {
    skip_unless_stringi_follows(locale)
    local_stringi_locale(locale)
    expect_identical(stringi::stri_trans_toupper("i"), "\u0130", info = locale)
    expect_identical(stringi::stri_trans_tolower("I"), "\u0131", info = locale)
    expect_identical(stringi::stri_trans_toupper("i", locale = "root"), "\u0130", info = locale)
    expect_identical(stringi::stri_trans_toupper("i", locale = "und"), "\u0130", info = locale)
  }
  skip_unless_stringi_follows("lt_LT")
  local_stringi_locale("lt_LT")
  expect_identical(stringi::stri_trans_tolower("\u00cc"), "i\u0307\u0300")
})

# The package's own results under each default locale, asserted everywhere:
# they do not depend on whether stringi follows its default.
test_that("the case functions do not follow stringi's default locale", {
  x <- c("i", "I", "\u0130", "\u0131", "pcall")
  upper <- c("I", "I", "\u0130", "I", "PCALL")
  lower <- c("i", "i", "i\u0307", "\u0131", "pcall")
  fold <- c("i", "i", "i\u0307", "\u0131", "pcall")
  for (locale in c("tr_TR", "az_AZ", "lt_LT")) {
    local_stringi_locale(locale)
    expect_identical(lf_toupper(x), upper, info = locale)
    expect_identical(lf_tolower(x), lower, info = locale)
    expect_identical(lf_fold(x), fold, info = locale)
    # Lithuanian keeps the dot of an i with an accent; these functions do not.
    expect_identical(lf_tolower("\u00cc"), "\u00ec", info = locale)
  }
})

test_that("the case functions do not follow a Turkish session locale, where base R does", {
  x <- c("i", "I", "pcall")
  local_turkish_ctype()
  expect_identical(toupper("i"), "\u0130")
  expect_identical(lf_toupper(x), c("I", "I", "PCALL"))
  expect_identical(lf_tolower(x), c("i", "i", "pcall"))
  expect_identical(lf_fold(x), c("i", "i", "pcall"))
})

test_that("the type, length, names and attributes of the input are kept", {
  expect_identical(lf_toupper(character()), character())
  expect_identical(lf_tolower(character()), character())
  expect_identical(lf_fold(character()), character())
  expect_identical(lf_toupper(NA_character_), NA_character_)
  expect_identical(lf_toupper("a"), "A")
  expect_identical(lf_toupper(c(a = "x", b = NA)), c(a = "X", b = NA))
  m <- matrix(c("a", "b"), 1L, dimnames = list("r", c("p", "q")))
  expect_identical(lf_toupper(m), matrix(c("A", "B"), 1L, dimnames = list("r", c("p", "q"))))
  expect_identical(lf_toupper(structure("a", class = "foo")), structure("A", class = "foo"))
})

test_that("a factor's levels are mapped and merge into the first that maps alike", {
  f <- factor(c("iv", "IV", "po", NA), levels = c("po", "iv", "IV"))
  expect_identical(lf_toupper(f), factor(c("IV", "IV", "PO", NA), levels = c("PO", "IV")))
  o <- factor(c("Lo", "HI", "lo"), levels = c("Lo", "lo", "HI"), ordered = TRUE)
  expect_identical(lf_tolower(o), factor(c("lo", "hi", "lo"), levels = c("lo", "hi"), ordered = TRUE))
  out <- lf_fold(addNA(factor(c("A", NA, "a"))))
  expect_identical(levels(out), c("a", NA))
  expect_identical(as.integer(out), c(1L, 2L, 1L))
  plain <- lf_toupper(factor(c("a", NA)))
  expect_identical(levels(plain), "A")
  expect_identical(as.integer(plain), c(1L, NA))
  named <- structure(factor(c("a", "b")), names = c("x", "y"))
  expected <- factor(c("A", "B"))
  names(expected) <- c("x", "y")
  expect_identical(lf_toupper(named), expected)
  expect_identical(lf_toupper(factor(character())), factor(character()))
})

test_that("Latin-1 text is read as text; bytes and invalid UTF-8 are refused", {
  expect_identical(lf_toupper(latin1_marked()), "FA\u00c7ADE")
  expect_identical(Encoding(lf_toupper(latin1_marked())), "UTF-8")
  expect_error(lf_toupper(bytes_marked()), class = "localefree_error_invalid_text")
  expect_error(lf_tolower(invalid_utf8()), class = "localefree_error_invalid_text")
  expect_error(lf_fold(factor(invalid_utf8())), class = "localefree_error_invalid_text")
})

test_that("anything but text or a factor is refused", {
  expect_error(lf_toupper(1), class = "localefree_error_type")
  expect_error(lf_tolower(NA_integer_), class = "localefree_error_type")
  expect_error(lf_fold(NULL), class = "localefree_error_type")
  expect_error(lf_toupper(list("a")), class = "localefree_error_type")
  expect_error(lf_toupper(data.frame(x = "a")), class = "localefree_error_type")
})

# Base mode ------------------------------------------------------------------

test_that("lf_toupper(), lf_tolower() and lf_casefold() return what base R returns for ASCII text", {
  ascii <- intToUtf8(32:126, multiple = TRUE)
  expect_like_base(toupper(ascii))
  expect_like_base(tolower(ascii))
  expect_like_base(casefold(ascii, upper = TRUE))
  expect_like_base(casefold(ascii))
  expect_like_base(toupper(c(a = "x", b = NA)))
  expect_like_base(toupper(matrix(c("a", "b"), 1L, dimnames = list("r", c("p", "q")))))
  expect_like_base(toupper(structure("a", class = "foo", names = "n")))
  expect_like_base(tolower(character()))
  expect_like_base(toupper(NA_character_))
  expect_like_base(toupper("i"))
})

test_that("anything else is turned into text first, as base R does", {
  expect_like_base(toupper(factor(c(a = "x", b = "y"))))
  expect_like_base(toupper(c(a = 1.5, b = NA)))
  expect_like_base(tolower(c(TRUE, NA)))
  expect_like_base(toupper(NULL))
  expect_like_base(toupper(list("a", 1)))
  expect_like_base(toupper(as.Date("2024-01-01")))
  expect_like_base(toupper(1i))
  expect_like_base(casefold("a", upper = NA))
  expect_like_base(toupper(new.env()))
})

test_that("beyond ASCII the mapping is Unicode's full one, the same in every locale", {
  expect_identical(lf_toupper(c("\u00e9", "\u00df", "i")), c("\u00c9", "SS", "I"))
  expect_identical(
    lf_tolower(c("\u00c9", "\u0130", "\u03a3\u0391\u03a3")),
    c("\u00e9", "i\u0307", "\u03c3\u03b1\u03c2")
  )
  for (locale in c("tr_TR", "az_AZ", "lt_LT")) {
    local_stringi_locale(locale)
    expect_identical(lf_toupper("i"), "I", info = locale)
    expect_identical(lf_tolower(c("I", "\u00cc")), c("i", "\u00ec"), info = locale)
  }
})

test_that("lf_toupper() and lf_tolower() do not follow a Turkish session locale, where base R does", {
  local_turkish_ctype()
  expect_identical(toupper("i"), "\u0130")
  expect_identical(tolower("I"), "\u0131")
  expect_identical(lf_toupper(c(a = "i", b = "pcall")), c(a = "I", b = "PCALL"))
  expect_identical(lf_tolower("I"), "i")
  expect_identical(lf_casefold("i", upper = TRUE), "I")
})

test_that("text that is not valid UTF-8, or is marked as bytes, is refused", {
  expect_error(lf_toupper(bytes_marked()), class = "localefree_error_invalid_text")
  expect_error(lf_tolower(invalid_utf8()), class = "localefree_error_invalid_text")
  expect_identical(lf_toupper(latin1_marked()), "FA\u00c7ADE")
})

# The premise of case_map_text() taking the leading U+FEFF off before mapping:
# stringi's case mappers drop one, as a byte-order mark, though its other
# transforms keep it (stringi issue 537).  When this fails, stringi keeps it,
# and case_map_text() can call the mapper on the text as it is.  Skipped on
# CRAN, where a new stringi would otherwise fail the package's check.
test_that("stringi's case mappers drop one leading U+FEFF that its other transforms keep", {
  skip_on_cran()
  x <- c("\ufeffabc", "\ufeff", "\ufeff\ufeffa", "a\ufeffb")
  expect_identical(
    stringi::stri_trans_toupper(x, locale = "en_US_POSIX"),
    c("ABC", "", "\ufeffA", "A\ufeffB")
  )
  expect_identical(
    stringi::stri_trans_tolower(x, locale = "en_US_POSIX"),
    c("abc", "", "\ufeffa", "a\ufeffb")
  )
  expect_identical(stringi::stri_trans_casefold(x), c("abc", "", "\ufeffa", "a\ufeffb"))
  expect_identical(
    stringi::stri_trans_general(x, "Any-Upper"),
    c("\ufeffABC", "\ufeff", "\ufeff\ufeffA", "A\ufeffB")
  )
})

test_that("a leading U+FEFF is kept, as base R keeps it", {
  x <- c("\ufeff", "\ufeff\ufeffa", "\ufeffi", "\ufeff\u00df", "a\ufeffb", "\ufeff\u03a3")
  upper <- c("\ufeff", "\ufeff\ufeffA", "\ufeffI", "\ufeffSS", "A\ufeffB", "\ufeff\u03a3")
  lower <- c("\ufeff", "\ufeff\ufeffa", "\ufeffi", "\ufeff\u00df", "a\ufeffb", "\ufeff\u03c3")
  fold <- c("\ufeff", "\ufeff\ufeffa", "\ufeffi", "\ufeffss", "a\ufeffb", "\ufeff\u03c3")
  for (strict in c(TRUE, FALSE)) {
    expect_identical(lf_toupper(x, strict = strict), upper)
    expect_identical(lf_tolower(x, strict = strict), lower)
    expect_identical(lf_fold(x, strict = strict), fold)
    expect_identical(lf_casefold(x, upper = TRUE, strict = strict), upper)
  }
  ascii_bom <- c("\ufeff", "\ufeff\ufeffa", "\ufeffi", "a\ufeffb")
  expect_identical(lf_toupper(ascii_bom, strict = FALSE), toupper(ascii_bom))
  expect_identical(lf_tolower(ascii_bom, strict = FALSE), tolower(ascii_bom))
  expect_identical(lf_toupper(factor("\ufeffa")), factor("\ufeffA"))
  expect_identical(lf_replacements()$toupper(x), upper)
})
