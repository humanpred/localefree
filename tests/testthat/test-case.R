test_that("text_upper() and text_lower() change ASCII case and nothing else", {
  expect_identical(text_upper(c("pc", "Ex", "vs ", " dm", "a1-b", "", NA)), c("PC", "EX", "VS ", " DM", "A1-B", "", NA))
  expect_identical(text_lower(c("PC", "Ex", "CSV", " XLSX ", "", NA)), c("pc", "ex", "csv", " xlsx ", "", NA))
  expect_identical(text_upper(paste(letters, collapse = "")), paste(LETTERS, collapse = ""))
  expect_identical(text_lower(paste(LETTERS, collapse = "")), paste(letters, collapse = ""))
  # Every printable ASCII character: the letters change, nothing else does.
  ascii <- intToUtf8(32:126, multiple = TRUE)
  az <- paste(letters, collapse = "")
  upper_az <- paste(LETTERS, collapse = "")
  expect_identical(text_upper(ascii), chartr(az, upper_az, ascii))
  expect_identical(text_lower(ascii), chartr(upper_az, az, ascii))
})

test_that("text_upper() and text_lower() use Unicode's full case mapping", {
  expect_identical(text_upper(c("stra\u00dfe", "\u00df")), c("STRASSE", "SS"))
  expect_identical(text_lower(c("STRASSE", "\u00df", "\u1e9e")), c("strasse", "\u00df", "\u00df"))
  expect_identical(text_upper(c("i", "I", "\u0130", "\u0131")), c("I", "I", "\u0130", "I"))
  expect_identical(text_lower(c("i", "I", "\u0130", "\u0131")), c("i", "i", "i\u0307", "\u0131"))
  expect_identical(text_lower("\u03a3\u0391\u03a3"), "\u03c3\u03b1\u03c2")
  expect_identical(text_upper("\ufb01ve"), "FIVE")
  expect_identical(text_upper(c("\u00e9", "\u00f1")), c("\u00c9", "\u00d1"))
})

test_that("text_fold() is Unicode's full case folding", {
  expect_identical(text_fold(c("Stra\u00dfe", "STRASSE", "STRA\u1e9eE")), rep("strasse", 3L))
  expect_identical(text_fold(c("I", "\u0130", "\u0131", "i")), c("i", "i\u0307", "\u0131", "i"))
  expect_identical(text_fold(c("\ufb01ve", "\u03a3\u038a\u03a3")), c("five", "\u03c3\u03af\u03c3"))
  expect_identical(text_fold(c(" A ", NA)), c(" a ", NA))
})

test_that("the case functions do not follow stringi's default locale", {
  x <- c("i", "I", "\u0130", "\u0131", "pcall")
  upper <- c("I", "I", "\u0130", "I", "PCALL")
  lower <- c("i", "i", "i\u0307", "\u0131", "pcall")
  fold <- c("i", "i", "i\u0307", "\u0131", "pcall")
  for (locale in c("tr_TR", "az_AZ")) {
    local_stringi_locale(locale)
    # stringi's own calls without a fixed locale do change, so the test proves something.
    expect_identical(stringi::stri_trans_toupper("i"), "\u0130", info = locale)
    expect_identical(stringi::stri_trans_tolower("I"), "\u0131", info = locale)
    expect_identical(stringi::stri_trans_toupper("i", locale = "root"), "\u0130", info = locale)
    expect_identical(stringi::stri_trans_toupper("i", locale = "und"), "\u0130", info = locale)
    expect_identical(text_upper(x), upper, info = locale)
    expect_identical(text_lower(x), lower, info = locale)
    expect_identical(text_fold(x), fold, info = locale)
  }
  # Lithuanian keeps the dot of an i with an accent; these functions do not.
  local_stringi_locale("lt_LT")
  expect_identical(stringi::stri_trans_tolower("\u00cc"), "i\u0307\u0300")
  expect_identical(text_lower("\u00cc"), "\u00ec")
  expect_identical(text_upper(x), upper)
})

test_that("the case functions do not follow a Turkish session locale, where base R does", {
  x <- c("i", "I", "pcall")
  local_turkish_ctype()
  expect_identical(toupper("i"), "\u0130")
  expect_identical(text_upper(x), c("I", "I", "PCALL"))
  expect_identical(text_lower(x), c("i", "i", "pcall"))
  expect_identical(text_fold(x), c("i", "i", "pcall"))
})

test_that("the type, length, names and attributes of the input are kept", {
  expect_identical(text_upper(character()), character())
  expect_identical(text_lower(character()), character())
  expect_identical(text_fold(character()), character())
  expect_identical(text_upper(NA_character_), NA_character_)
  expect_identical(text_upper("a"), "A")
  expect_identical(text_upper(c(a = "x", b = NA)), c(a = "X", b = NA))
  m <- matrix(c("a", "b"), 1L, dimnames = list("r", c("p", "q")))
  expect_identical(text_upper(m), matrix(c("A", "B"), 1L, dimnames = list("r", c("p", "q"))))
  expect_identical(text_upper(structure("a", class = "foo")), structure("A", class = "foo"))
})

test_that("a factor's levels are mapped and merge into the first that maps alike", {
  f <- factor(c("iv", "IV", "po", NA), levels = c("po", "iv", "IV"))
  expect_identical(text_upper(f), factor(c("IV", "IV", "PO", NA), levels = c("PO", "IV")))
  o <- factor(c("Lo", "HI", "lo"), levels = c("Lo", "lo", "HI"), ordered = TRUE)
  expect_identical(text_lower(o), factor(c("lo", "hi", "lo"), levels = c("lo", "hi"), ordered = TRUE))
  out <- text_fold(addNA(factor(c("A", NA, "a"))))
  expect_identical(levels(out), c("a", NA))
  expect_identical(as.integer(out), c(1L, 2L, 1L))
  plain <- text_upper(factor(c("a", NA)))
  expect_identical(levels(plain), "A")
  expect_identical(as.integer(plain), c(1L, NA))
  named <- structure(factor(c("a", "b")), names = c("x", "y"))
  expected <- factor(c("A", "B"))
  names(expected) <- c("x", "y")
  expect_identical(text_upper(named), expected)
  expect_identical(text_upper(factor(character())), factor(character()))
})

test_that("Latin-1 text is read as text; bytes and invalid UTF-8 are refused", {
  expect_identical(text_upper(latin1_marked()), "FA\u00c7ADE")
  expect_identical(Encoding(text_upper(latin1_marked())), "UTF-8")
  expect_error(text_upper(bytes_marked()), class = "localefree_error_invalid_text")
  expect_error(text_lower(invalid_utf8()), class = "localefree_error_invalid_text")
  expect_error(text_fold(factor(invalid_utf8())), class = "localefree_error_invalid_text")
})

test_that("anything but text or a factor is refused", {
  expect_error(text_upper(1), class = "localefree_error_type")
  expect_error(text_lower(NA), class = "localefree_error_type")
  expect_error(text_fold(NULL), class = "localefree_error_type")
  expect_error(text_upper(list("a")), class = "localefree_error_type")
  expect_error(text_upper(data.frame(x = "a")), class = "localefree_error_type")
})
