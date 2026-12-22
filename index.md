# localefree

The same R code can give different results on different machines,
because base R’s text functions follow the session’s locale:

- [`sort()`](https://rdrr.io/r/base/sort.html),
  [`order()`](https://rdrr.io/r/base/order.html),
  [`rank()`](https://rdrr.io/r/base/rank.html), `<`,
  [`min()`](https://rdrr.io/r/base/Extremes.html),
  [`max()`](https://rdrr.io/r/base/Extremes.html),
  [`pmin()`](https://rdrr.io/r/base/Extremes.html),
  [`pmax()`](https://rdrr.io/r/base/Extremes.html) and
  [`median()`](https://rdrr.io/r/stats/median.html) put text in the
  order of the session’s collation. On Windows and in an English locale
  `sort(c("b", "B", "a"))` is `"a" "b" "B"`; with the collation `"C"` it
  is `"B" "a" "b"`.
- [`toupper()`](https://rdrr.io/r/base/chartr.html) and
  [`tolower()`](https://rdrr.io/r/base/chartr.html) follow the session’s
  character type: in a Turkish locale `toupper("i")` is the dotted
  capital `"İ"`, not `"I"`.

`localefree` orders text by its UTF-8 bytes and changes its case by
Unicode’s default mapping, so the result is the same everywhere:

``` r

library(localefree)

x <- c("b", "B", "a", "é", "z")
sort(x)          # follows the session's collation
lf_sort(x)       # "B" "a" "b" "z" "é", on every machine
lf_toupper("i")  # "I", in every locale
```

Three consequences to know first:

``` r

lf_sort(c("b", "B", "é", "z", "10", "9"))  # "10" "9" "B" "b" "z" "é": upper case
                                            # before lower, accents after "z",
                                            # "10" before "9"
lf_toupper("straße")                        # "STRASSE": full Unicode case mapping
                                            # can change the number of characters
c("z", localefree("a"))                     # plain text: c() keeps the class only
                                            # when the localefree vector comes first
```

Comparison is by bytes, with no Unicode normalization: `"e\u0301"` (e
and a combining accent) and `"\u00e9"` look alike but are different
text; normalize with
[`stringi::stri_trans_nfc()`](https://rdrr.io/pkg/stringi/man/stri_trans_nf.html)
first where that matters.

## One family of functions, two modes

[`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md),
[`lf_order()`](https://humanpred.github.io/localefree/reference/lf_sort.md),
[`lf_rank()`](https://humanpred.github.io/localefree/reference/lf_sort.md),
[`lf_xtfrm()`](https://humanpred.github.io/localefree/reference/lf_sort.md);
[`lf_lt()`](https://humanpred.github.io/localefree/reference/lf_lt.md),
[`lf_le()`](https://humanpred.github.io/localefree/reference/lf_lt.md),
[`lf_gt()`](https://humanpred.github.io/localefree/reference/lf_lt.md),
[`lf_ge()`](https://humanpred.github.io/localefree/reference/lf_lt.md);
[`lf_min()`](https://humanpred.github.io/localefree/reference/lf_min.md),
[`lf_max()`](https://humanpred.github.io/localefree/reference/lf_min.md),
[`lf_range()`](https://humanpred.github.io/localefree/reference/lf_min.md),
[`lf_pmin()`](https://humanpred.github.io/localefree/reference/lf_min.md),
[`lf_pmax()`](https://humanpred.github.io/localefree/reference/lf_min.md),
[`lf_median()`](https://humanpred.github.io/localefree/reference/lf_min.md);
[`lf_toupper()`](https://humanpred.github.io/localefree/reference/lf_toupper.md),
[`lf_tolower()`](https://humanpred.github.io/localefree/reference/lf_toupper.md),
[`lf_casefold()`](https://humanpred.github.io/localefree/reference/lf_toupper.md);
and
[`lf_fold()`](https://humanpred.github.io/localefree/reference/lf_toupper.md)
(case folding, for matching).

Each is **strict** by default: it takes text, refuses anything else with
a classed error, and never returns a silent `NA`
([`lf_max()`](https://humanpred.github.io/localefree/reference/lf_min.md)
of nothing and
[`lf_median()`](https://humanpred.github.io/localefree/reference/lf_min.md)
of an even number of values are errors). With `strict = FALSE` it
returns what the base R function of the same name returns for every
input type (numbers, dates, factors and objects take base R’s own path),
with only the dependence on the locale removed:

``` r

lf_max(character())                   # an error
lf_max(character(), strict = FALSE)   # NA, with base R's warning
lf_sort(c(10, 9, 100), strict = FALSE)
```

[`lf_replacements()`](https://humanpred.github.io/localefree/reference/lf_replacements.md)
returns the `strict = FALSE` forms under base R’s names, to bind into an
environment where code is evaluated:

``` r

env <- list2env(lf_replacements(), parent = baseenv())
eval(quote(sort(c("b", "B", "a"))), env)  # "B" "a" "b"
```

## A character class

[`localefree()`](https://humanpred.github.io/localefree/reference/localefree.md)
makes a character vector whose
[`sort()`](https://rdrr.io/r/base/sort.html),
[`order()`](https://rdrr.io/r/base/order.html),
[`rank()`](https://rdrr.io/r/base/rank.html), comparisons,
[`min()`](https://rdrr.io/r/base/Extremes.html),
[`max()`](https://rdrr.io/r/base/Extremes.html),
[`range()`](https://rdrr.io/r/base/range.html) and
[`median()`](https://rdrr.io/r/stats/median.html) use the byte order,
also in data frames and in
[`dplyr::arrange()`](https://dplyr.tidyverse.org/reference/arrange.html).
Its methods are the strict forms; for base R’s behavior call
`lf_max(y, strict = FALSE)`. A class cannot change functions that do not
dispatch on it, such as
[`toupper()`](https://rdrr.io/r/base/chartr.html),
[`paste()`](https://rdrr.io/r/base/paste.html) or
[`ifelse()`](https://rdrr.io/r/base/ifelse.html);
[`localefree_limits()`](https://humanpred.github.io/localefree/reference/localefree_limits.md)
lists, as measured by the package’s tests, where the class is kept,
where it is dropped, and where it is ignored.

``` r

y <- localefree(c("b", "B", "a"))
sort(y)
y < "a"
```

## A source scanner

[`find_locale_calls()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md)
reports the calls in R files whose result depends on the locale, with
named excuses for the calls that do not. In a package’s tests it is one
line:

``` r

expect_locale_free(testthat::test_path("..", ".."))
```

By default it looks for the case functions only
([`toupper()`](https://rdrr.io/r/base/chartr.html),
[`tolower()`](https://rdrr.io/r/base/chartr.html),
[`casefold()`](https://rdrr.io/r/base/chartr.html) and stringi’s case
mappers without a fixed locale). Sorting,
[`factor()`](https://rdrr.io/r/base/factor.html), stringi’s collators
and vctrs’ orderings are groups to turn on by name, or all at once:

``` r

find_locale_calls("R", rules = "all")
```

## Installation

``` r

# install.packages("remotes")
remotes::install_github("humanpred/localefree")
```
