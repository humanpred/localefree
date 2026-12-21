# Find calls whose result depends on the locale

Scans R source files for calls that change case by the session's locale
or order text by the session's collation, and reports each with the
reason. It reads the files with base R's parser (the parse data, not
text matching), so a call in a comment or a string is not reported, and
a name is found whether it is called, written in backticks, passed as a
function (`lapply(x, toupper)`), named in
[`do.call()`](https://rdrr.io/r/base/do.call.html), or, for the case
functions, named in a string (`match.fun("toupper")`). Member access
such as `x$sort` is not a call. A call qualified with another package's
namespace (`mypkg::sort()`) is not reported.

## Usage

``` r
find_locale_calls(path = ".", excuses = NULL)

expect_locale_free(path = ".", excuses = NULL)
```

## Arguments

- path:

  The files to scan: the root of a package (a directory with a
  `DESCRIPTION` file and an `R` directory), whose `R/*.R` files are
  scanned and reported as `"R/<file>"`; another directory, whose `*.R`
  files are scanned and reported by their names; or the paths of files,
  reported as given.

- excuses:

  `NULL`, or a data frame with the character columns `file`, `fn`,
  `call` and `reason` (see the section Excuses), as
  [`locale_excuse()`](https://humanpred.github.io/localefree/reference/locale_excuse.md)
  makes one.

## Value

`find_locale_calls()`: a data frame with one row for each reported call
and each stale excuse, in the order of the files and lines: `file`,
`line`, `fn`, `call`, `code` (the line of the source) and `why`. A stale
excuse has `line` and `code` `NA`. No rows means nothing was found.
`expect_locale_free()`: a testthat expectation that passes when
`find_locale_calls()` finds nothing, and fails listing what it found; it
returns the data frame invisibly.

A `path` that does not exist is an error of class
`localefree_error_path`, a directory without R files one of class
`localefree_error_no_files`, a file R cannot parse one of class
`localefree_error_parse`, and a malformed `excuses` one of class
`localefree_error_excuses`.

## What is reported

Reported always:

- [`toupper()`](https://rdrr.io/r/base/chartr.html),
  [`tolower()`](https://rdrr.io/r/base/chartr.html) and
  [`casefold()`](https://rdrr.io/r/base/chartr.html): case follows the
  session's locale (`LC_CTYPE`).

- [`rank()`](https://rdrr.io/r/base/rank.html) and
  [`xtfrm()`](https://rdrr.io/r/base/xtfrm.html): text is ranked by the
  session's collation, and neither has a byte-order option.

- [`as.factor()`](https://rdrr.io/r/base/factor.html) and
  [`as.ordered()`](https://rdrr.io/r/base/factor.html): the levels of
  text are sorted by the session's collation.

- [`vctrs::vec_sort()`](https://vctrs.r-lib.org/reference/vec_order.html)
  and
  [`vctrs::vec_order()`](https://vctrs.r-lib.org/reference/vec_order.html):
  vctrs orders text with base R's
  [`order()`](https://rdrr.io/r/base/order.html), by the session's
  collation.

Reported unless an argument makes the call locale-free:

- [`sort()`](https://rdrr.io/r/base/sort.html),
  [`order()`](https://rdrr.io/r/base/order.html),
  [`sort.int()`](https://rdrr.io/r/base/sort.html) and
  [`sort.list()`](https://rdrr.io/r/base/order.html), unless
  `method = "radix"` is written in the call (the radix method sorts text
  by its bytes).

- [`factor()`](https://rdrr.io/r/base/factor.html) and
  [`ordered()`](https://rdrr.io/r/base/factor.html), unless `levels` is
  given (by name, or as the second argument).

- stringi's case mappers (`stri_trans_toupper()`,
  `stri_trans_tolower()`, `stri_trans_totitle()`) and collators
  (`stri_sort()`, `stri_order()`, `stri_rank()`, `stri_cmp()`,
  `stri_compare()`, `stri_cmp_lt()`, `stri_cmp_le()`, `stri_cmp_gt()`,
  `stri_cmp_ge()`), unless `locale =` is a string that names a locale:
  stringi reads a missing locale, `""`, `"root"` and `"und"` as its
  default locale, which is set from the session's. A named locale makes
  the result the same on every machine with the same ICU version.

A name passed as a function, named in
[`do.call()`](https://rdrr.io/r/base/do.call.html) or named in a string
is reported in every case, since its arguments cannot be read.

## What cannot be judged from the source

Whether a value is text is not known before the code runs, so a call is
reported whatever it orders:
[`sort()`](https://rdrr.io/r/base/sort.html) of numbers is reported too,
and is excused with its reason. For the same reason these are not
reported, although they follow the session's collation when given text:
`<`, `<=`, `>`, `>=`, [`min()`](https://rdrr.io/r/base/Extremes.html),
[`max()`](https://rdrr.io/r/base/Extremes.html),
[`range()`](https://rdrr.io/r/base/range.html),
[`pmin()`](https://rdrr.io/r/base/Extremes.html),
[`pmax()`](https://rdrr.io/r/base/Extremes.html),
[`median()`](https://rdrr.io/r/stats/median.html),
[`quantile()`](https://rdrr.io/r/stats/quantile.html),
[`is.unsorted()`](https://rdrr.io/r/base/is.unsorted.html),
[`table()`](https://rdrr.io/r/base/table.html),
[`split()`](https://rdrr.io/r/base/split.html),
[`tapply()`](https://rdrr.io/r/base/tapply.html),
[`merge()`](https://rdrr.io/r/base/merge.html) (which sorts its rows by
the keys) and
[`interaction()`](https://rdrr.io/r/base/interaction.html). Nor is a
function named in a string built at run time, case-insensitive matching
in [`grepl()`](https://rdrr.io/r/base/grep.html),
[`sub()`](https://rdrr.io/r/base/grep.html) and
[`gsub()`](https://rdrr.io/r/base/grep.html), a locale set with
[`Sys.setlocale()`](https://rdrr.io/r/base/locales.html),
[`dplyr::arrange()`](https://dplyr.tidyverse.org/reference/arrange.html)
(which uses the C locale unless the option `dplyr.legacy_locale` is set)
or stringr's functions (which name the locale `"en"` by default).

## Excuses

A call that is reported but does not depend on the locale
([`sort()`](https://rdrr.io/r/base/sort.html) of numbers, or a call in
the definition of a locale-free helper) is excused by a row of
`excuses`: the `file` as it is reported, the function `fn` that holds
the call (the target of the top-level assignment that holds it, as `f`
in `f <- function(x) ...`; `""` for a call in no assignment), the `call`
(the function's name) and the `reason`. A row excuses every reported
call of that name in that function. A row that excuses nothing is
reported as a stale excuse, so the list cannot outlive the code.

## See also

Other source scanner:
[`locale_excuse()`](https://humanpred.github.io/localefree/reference/locale_excuse.md)

## Examples

``` r
file <- tempfile(fileext = ".R")
writeLines(c(
  "label <- function(x) toupper(x)",
  "ranks <- function(x) sort(x)",
  "bytes <- function(x) sort(x, method = 'radix')"
), file)
find_locale_calls(file)
#>                                 file line    fn    call
#> 1 /tmp/RtmpSRuAUG/file1a0248e9ae28.R    1 label toupper
#> 2 /tmp/RtmpSRuAUG/file1a0248e9ae28.R    2 ranks    sort
#>                              code
#> 1 label <- function(x) toupper(x)
#> 2    ranks <- function(x) sort(x)
#>                                                                why
#> 1                  changes case by the session's locale (LC_CTYPE)
#> 2 orders text by the session's collation unless `method = "radix"`

# Excuse a call that orders numbers.
find_locale_calls(file, excuses = locale_excuse(file, "ranks", "sort", "x is numeric"))
#>                                 file line    fn    call
#> 1 /tmp/RtmpSRuAUG/file1a0248e9ae28.R    1 label toupper
#>                              code
#> 1 label <- function(x) toupper(x)
#>                                               why
#> 1 changes case by the session's locale (LC_CTYPE)

# In a package's tests:
# expect_locale_free(testthat::test_path("..", ".."))
```
