# localefree

<!-- badges: start -->
[![R-CMD-check](https://github.com/humanpred/localefree/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/humanpred/localefree/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

The same R code can give different results on different machines, because
base R's text functions follow the session's locale:

- `sort()`, `order()`, `rank()`, `<`, `min()`, `max()`, `pmin()`, `pmax()` and
  `median()` put text in the order of the session's collation. On Windows and
  in an English locale `sort(c("b", "B", "a"))` is `"a" "b" "B"`; with the
  collation `"C"` it is `"B" "a" "b"`.
- `toupper()` and `tolower()` follow the session's character type: in a
  Turkish locale `toupper("i")` is the dotted capital `"İ"`, not `"I"`.

`localefree` orders text by its UTF-8 bytes and changes its case by Unicode's
default mapping, so the result is the same everywhere:

```r
library(localefree)

x <- c("b", "B", "a", "é", "z")
sort(x)          # follows the session's collation
text_sort(x)     # "B" "a" "b" "z" "é", on every machine
text_upper("i")  # "I", in every locale
```

## Four layers

**Explicit functions** on character vectors: `text_sort()`, `text_order()`,
`text_rank()`, `text_key()`; `text_lt()`, `text_le()`, `text_gt()`,
`text_ge()`; `text_min()`, `text_max()`, `text_range()`, `text_pmin()`,
`text_pmax()`, `text_median()`; and `text_upper()`, `text_lower()` and
`text_fold()` (case folding, for matching).

**Replacements for base R**: `lf_toupper()`, `lf_tolower()`, `lf_casefold()`,
`lf_sort()`, `lf_order()`, `lf_rank()`, `lf_xtfrm()`, `lf_lt()`, `lf_le()`,
`lf_gt()`, `lf_ge()`, `lf_min()`, `lf_max()`, `lf_range()`, `lf_pmin()`,
`lf_pmax()` and `lf_median()` return what the base R function returns for
every input type (numbers, dates, factors and objects take base R's own path),
with only the dependence on the locale removed. `lf_replacements()` returns
them as a named list, to bind into an environment where code is evaluated:

```r
env <- list2env(lf_replacements(), parent = baseenv())
eval(quote(sort(c("b", "B", "a"))), env)  # "B" "a" "b"
```

**A character class**, `localefree()`, whose `sort()`, `order()`, `rank()`,
comparisons, `min()`, `max()`, `range()` and `median()` use the byte order,
also in data frames and in `dplyr::arrange()`. A class cannot change functions
that do not dispatch on it, such as `toupper()`, `paste()` or `ifelse()`;
`localefree_limits()` lists, as measured by the package's tests, where the
class is kept, where it is dropped, and where it is ignored.

```r
y <- localefree(c("b", "B", "a"))
sort(y)
y < "a"
```

**A source scanner**, `find_locale_calls()`, that reports the calls in R files
whose result depends on the locale, with named excuses for the calls that do
not. In a package's tests it is one line:

```r
expect_locale_free(testthat::test_path("..", ".."))
```

## Installation

```r
# install.packages("remotes")
remotes::install_github("humanpred/localefree")
```
