# utf8_text() decides what text is; byte_levels() and byte_rank() are the
# byte order every function of the package uses.

test_that("text in UTF-8, Latin-1 and ASCII is returned as UTF-8 without attributes", {
  x <- c(a = "caf\u00e9", b = NA, c = "plain")
  expect_identical(utf8_text(x), c("caf\u00e9", NA, "plain"))
  expect_identical(Encoding(utf8_text(latin1_marked())), "UTF-8")
  expect_identical(utf8_text(latin1_marked()), "fa\u00e7ade")
  expect_identical(utf8_text(character()), character())
  expect_identical(utf8_text(NA_character_), NA_character_)
  expect_identical(utf8_text(matrix(c("a", "b"), 1L)), c("a", "b"))
})

test_that("text marked as bytes, or not valid UTF-8, is refused with the positions", {
  err <- expect_error(utf8_text(c("a", bytes_marked(), "b", invalid_utf8())), class = "localefree_error_invalid_text")
  expect_s3_class(err, "localefree_error")
  expect_identical(err$positions, c(2L, 4L))
  expect_identical(err$argument, "x")
  expect_match(conditionMessage(err), "At positions 2, 4.", fixed = TRUE)
  many <- expect_error(utf8_text(rep(invalid_utf8(), 7L), arg = "y"), class = "localefree_error_invalid_text")
  expect_match(conditionMessage(many), "At positions 1, 2, 3, 4, 5 and more.", fixed = TRUE)
  expect_match(conditionMessage(many), "`y`", fixed = TRUE)
  one <- expect_error(utf8_text(invalid_utf8()), class = "localefree_error_invalid_text")
  expect_match(conditionMessage(one), "At position 1.", fixed = TRUE)
})

test_that("the byte order is the order of the code points, the same under every collation", {
  # One character from each UTF-8 length, and ASCII of each kind.
  x <- c("\U0001f600", "\u20ac", "\u00e9", "z", "a", "B", "9", "10", " ", "", "\u00e9a", "e\u0301")
  expected <- c("", " ", "10", "9", "B", "a", "e\u0301", "z", "\u00e9", "\u00e9a", "\u20ac", "\U0001f600")
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(byte_levels(utf8_text(x)), expected, info = collation)
    })
  }
  # The order is that of the code points.
  points <- vapply(expected[-1L], function(s) utf8ToInt(s)[1L], integer(1))
  expect_false(is.unsorted(points))
})

test_that("byte_rank() is a dense rank, NA kept, and byte_levels() maps it back", {
  text <- c("b", "a", NA, "b", "c")
  expect_identical(byte_rank(text), c(2L, 1L, NA, 2L, 3L))
  expect_identical(byte_levels(text), c("a", "b", "c"))
  expect_identical(byte_rank(character()), integer())
  expect_identical(byte_levels(character()), character())
  expect_identical(byte_levels(c(NA_character_, NA_character_)), character())
})

test_that("describe_type() names a type or a class", {
  expect_identical(describe_type(NULL), "NULL")
  expect_identical(describe_type(1), "a double vector")
  expect_identical(describe_type(1L), "an integer vector")
  expect_identical(describe_type(list(1)), "a list")
  expect_identical(describe_type(as.raw(1)), "a raw vector")
  expect_identical(describe_type(factor("a")), "an object of class <factor>")
})

test_that("in a C session unmarked text must be ASCII; marked text is read by its mark", {
  local_ctype(c("C", "POSIX"))
  expect_false(isTRUE(l10n_info()[["UTF-8"]]))
  utf8_bytes <- rawToChar(as.raw(c(0x63, 0xc3, 0xa9)))
  err <- expect_error(utf8_text(c("abc", utf8_bytes)), class = "localefree_error_invalid_text")
  expect_identical(err$positions, 2L)
  expect_error(lf_lt(utf8_bytes, "d"), class = "localefree_error_invalid_text")
  expect_identical(utf8_text(c("abc", NA)), c("abc", NA))
  expect_identical(utf8_text("caf\u00e9"), "caf\u00e9")
  expect_identical(utf8_text(latin1_marked()), "fa\u00e7ade")
  expect_identical(lf_sort(c("b", "B", "\u00e9")), c("B", "b", "\u00e9"))
})

test_that("in a session whose native encoding is not UTF-8, unmarked text must be valid in it", {
  # Code page 932 (Shift-JIS), where 0x81 begins a two-byte character.
  local_ctype(c("Japanese_Japan.932", "ja_JP.SJIS", "ja_JP.sjis"), required = "LOCALEFREE_REQUIRE_NATIVE_LOCALE")
  expect_false(isTRUE(l10n_info()[["UTF-8"]]))
  expect_error(utf8_text(rawToChar(as.raw(c(0x61, 0x81, 0x20)))), class = "localefree_error_invalid_text")
  hiragana_a <- rawToChar(as.raw(c(0x82, 0xa0)))
  expect_identical(utf8_text(hiragana_a), "\u3042")
  expect_identical(Encoding(utf8_text(hiragana_a)), "UTF-8")
  expect_identical(lf_sort(c(hiragana_a, "a")), c("a", hiragana_a))
})

test_that("in a C session a lone byte above 0x7F is refused with the positions", {
  local_ctype(c("C", "POSIX"))
  bytes <- c(rawToChar(as.raw(0x80)), "ok", rawToChar(as.raw(0xff)), rawToChar(as.raw(c(0x61, 0x80))))
  err <- expect_error(utf8_text(bytes), class = "localefree_error_invalid_text")
  expect_identical(err$positions, c(1L, 3L, 4L))
  # Asked directly, iconv() stops on such a byte on some platforms and returns
  # NA on others; either way the string is not text.
  expect_identical(native_to_utf8(c("a", rawToChar(as.raw(0x80)))), c("a", NA))
})

test_that("a string iconv() stops on is refused like one it cannot translate", {
  expect_identical(native_to_utf8_one(rawToChar(as.raw(0x61))), "a")
  expect_identical(na_text(simpleError("x")), NA_character_)
  local_ctype(c("Japanese_Japan.932", "ja_JP.SJIS", "ja_JP.sjis"), required = "LOCALEFREE_REQUIRE_NATIVE_LOCALE")
  expect_identical(native_to_utf8(c("a", rawToChar(as.raw(c(0x82, 0xa0))))), c("a", "\u3042"))
})
