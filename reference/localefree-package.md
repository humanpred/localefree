# localefree: text ordering and case mapping that do not depend on the locale

Base R's [`toupper()`](https://rdrr.io/r/base/chartr.html) and
[`tolower()`](https://rdrr.io/r/base/chartr.html) follow the session's
locale (in a Turkish locale `toupper("i")` is the dotted capital I,
U+0130), and [`sort()`](https://rdrr.io/r/base/sort.html),
[`order()`](https://rdrr.io/r/base/order.html),
[`rank()`](https://rdrr.io/r/base/rank.html), `<`,
[`min()`](https://rdrr.io/r/base/Extremes.html),
[`max()`](https://rdrr.io/r/base/Extremes.html),
[`pmin()`](https://rdrr.io/r/base/Extremes.html),
[`pmax()`](https://rdrr.io/r/base/Extremes.html) and
[`median()`](https://rdrr.io/r/stats/median.html) put text in the order
of the session's collation, so the same code gives different results on
different machines. This package gives the same result everywhere:

## Details

- One family of functions named after base R's,
  [`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md),
  [`lf_order()`](https://humanpred.github.io/localefree/reference/lf_sort.md),
  [`lf_rank()`](https://humanpred.github.io/localefree/reference/lf_sort.md),
  [`lf_xtfrm()`](https://humanpred.github.io/localefree/reference/lf_sort.md),
  [`lf_lt()`](https://humanpred.github.io/localefree/reference/lf_lt.md)
  and its siblings,
  [`lf_min()`](https://humanpred.github.io/localefree/reference/lf_min.md)
  and its siblings
  ([`lf_max()`](https://humanpred.github.io/localefree/reference/lf_min.md),
  [`lf_range()`](https://humanpred.github.io/localefree/reference/lf_min.md),
  [`lf_pmin()`](https://humanpred.github.io/localefree/reference/lf_min.md),
  [`lf_pmax()`](https://humanpred.github.io/localefree/reference/lf_min.md),
  [`lf_median()`](https://humanpred.github.io/localefree/reference/lf_min.md)),
  [`lf_toupper()`](https://humanpred.github.io/localefree/reference/lf_toupper.md),
  [`lf_tolower()`](https://humanpred.github.io/localefree/reference/lf_toupper.md),
  [`lf_casefold()`](https://humanpred.github.io/localefree/reference/lf_toupper.md),
  and the case folding
  [`lf_fold()`](https://humanpred.github.io/localefree/reference/lf_toupper.md).
  Each is strict by default (text only, classed errors, no silent `NA`);
  with `strict = FALSE` it returns what base R's function returns for
  every input, with only the dependence on the locale removed.
  [`lf_replacements()`](https://humanpred.github.io/localefree/reference/lf_replacements.md)
  collects those forms under base R's names, for binding into an
  evaluation environment.

- A character vector class,
  [`localefree()`](https://humanpred.github.io/localefree/reference/localefree.md),
  whose sorting and comparison follow the bytes wherever R dispatches on
  class, with the places it cannot reach listed in
  [`localefree_limits()`](https://humanpred.github.io/localefree/reference/localefree_limits.md).

- A scanner,
  [`find_locale_calls()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md)
  and
  [`expect_locale_free()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md),
  that finds calls in R source files whose result depends on the locale.

Text is ordered by its UTF-8 bytes, which is the order of its Unicode
code points: upper case before lower case (`"B"` before `"a"`), digits
before letters, and every character outside ASCII after `"z"`. This is
the order base R gives with the collation set to `"C"`, and the order of
`order(method = "radix")`. Case is changed by Unicode's default full
case mapping, the mapping of no particular language.

## See also

Useful links:

- <https://humanpred.github.io/localefree/>

- <https://github.com/humanpred/localefree>

- Report bugs at <https://github.com/humanpred/localefree/issues>

## Author

**Maintainer**: Bill Denney <wdenney@humanpredictions.com>
([ORCID](https://orcid.org/0000-0002-5759-428X))

Authors:

- Bill Denney <wdenney@humanpredictions.com>
  ([ORCID](https://orcid.org/0000-0002-5759-428X))
