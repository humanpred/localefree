# Changelog

## localefree 0.0.0.9000

- The case functions keep a leading U+FEFF (ZERO WIDTH NO-BREAK SPACE);
  stringi’s case mappers drop one, as a byte-order mark.

- First version: one family of locale-free functions for ordering,
  comparing and changing the case of text
  ([`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md),
  [`lf_lt()`](https://humanpred.github.io/localefree/reference/lf_lt.md),
  [`lf_max()`](https://humanpred.github.io/localefree/reference/lf_min.md),
  [`lf_toupper()`](https://humanpred.github.io/localefree/reference/lf_toupper.md)
  and the rest), strict by default and returning what base R returns
  with `strict = FALSE`;
  [`lf_replacements()`](https://humanpred.github.io/localefree/reference/lf_replacements.md);
  the `localefree` character class; and a scanner for locale-dependent
  calls in R source files.
