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
    expect_identical(stringi::stri_trans_toupper("i") == "\u0130", locale != "lt_LT", info = locale)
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
