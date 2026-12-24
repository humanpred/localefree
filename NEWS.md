# localefree 0.0.0.9000

* `find_locale_calls()` and `expect_locale_free()` judge a literal the same in
  every session locale. A case literal beyond ASCII (`toupper('\u00e9')`) is
  reported where the locale is not UTF-8, where it was taken for plain ASCII;
  a literal holding bytes written as `\x` or octal escapes is reported as not
  text, where it stopped the scan in a UTF-8 session.

* `find_locale_calls()` and `expect_locale_free()` are faster, by about 15 to 45
  times on large packages, with the same findings. They also read a string
  literal longer than about 1000 bytes in full, where they stopped with a
  parse error or named a function after the parser's placeholder.

* The case functions keep a leading U+FEFF (ZERO WIDTH NO-BREAK SPACE);
  stringi's case mappers drop one, as a byte-order mark.

* First version: one family of locale-free functions for ordering, comparing
  and changing the case of text (`lf_sort()`, `lf_lt()`, `lf_max()`,
  `lf_toupper()` and the rest), strict by default and returning what base R
  returns with `strict = FALSE`; `lf_replacements()`; the `localefree`
  character class; and a scanner for locale-dependent calls in R source files.
