# Find calls whose result depends on the locale

Scans R source files for calls that change case by the session's locale
or order text by the session's collation, and reports each with the
reason. It reads the files with base R's parser (the parse data, not
text matching), so a call in a comment, a roxygen `@examples` block or a
string is not reported, and a name is found whether it is called,
written in backticks or as a string (`"sort"(x)`), passed as a function
(`lapply(x, toupper)`), named in
[`do.call()`](https://rdrr.io/r/base/do.call.html), or named in a string
(see below). Member access such as `x$sort` is not a call. A call
qualified with another package's namespace (`mypkg::sort()`) is not
reported.

## Usage

``` r
find_locale_calls(path = ".", excuses = NULL, rules = "case")

expect_locale_free(path = ".", excuses = NULL, rules = "case")
```

## Arguments

- path:

  The files to scan: the root of a package (a directory with a
  `DESCRIPTION` file and an `R` directory), whose `R/*.R` files are
  scanned and reported as `"R/<file>"`; another directory, whose `*.R`
  files are scanned and reported by their names; or the paths of `.R`
  files, reported as given, with forward slashes and without `./` steps.

- excuses:

  `NULL`, or a data frame as
  [`locale_excuse()`](https://humanpred.github.io/localefree/reference/locale_excuse.md)
  makes one (the columns `file`, `fn`, `call` and `reason`, and `n`, 1
  where it is missing).

- rules:

  The rule groups to look for: `"case"` (the default), any of `"case"`,
  `"sort"`, `"factor"`, `"stringi"` and `"vctrs"`, or `"all"` (see the
  section Rule groups).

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
`localefree_error_no_files`, a file that is not an R file one of class
`localefree_error_file_type`, a file that is not UTF-8 one of class
`localefree_error_encoding`, a file R cannot parse one of class
`localefree_error_parse`, a malformed `excuses` one of class
`localefree_error_excuses`, and a bad `rules` one of class
`localefree_error_rules`.

## Rule groups

`rules` selects the groups to look for. By default only `"case"` is
looked for: calls that order text, make factors of it or collate it are
**not** reported unless their groups are named. `rules = "all"` looks
for every group, including any group a later version adds; a package can
also adopt the groups one at a time by naming them.

- `"case"` (the default):
  [`toupper()`](https://rdrr.io/r/base/chartr.html),
  [`tolower()`](https://rdrr.io/r/base/chartr.html) and
  [`casefold()`](https://rdrr.io/r/base/chartr.html), whose case follows
  the session's locale (`LC_CTYPE`), and stringi's case mappers
  (`stri_trans_toupper()`, `stri_trans_tolower()`,
  `stri_trans_totitle()`) unless the locale is a string that names one
  (`locale =`, or the second argument of `stri_trans_toupper()` and
  `stri_trans_tolower()`): stringi reads a missing locale, `""`,
  `"root"` and `"und"` as its default locale, which is set from the
  session's. A call of base R's case functions whose text is a literal
  of ASCII letters other than `i` and `I` (`toupper("abc")`) is not
  reported: those are the only ASCII letters a locale maps otherwise
  (Turkish and Azeri map `i` to the dotted capital I and `I` to the
  dotless i).

- `"sort"`: [`sort()`](https://rdrr.io/r/base/sort.html),
  [`order()`](https://rdrr.io/r/base/order.html),
  [`sort.int()`](https://rdrr.io/r/base/sort.html),
  [`sort.list()`](https://rdrr.io/r/base/order.html) and
  [`sort_by()`](https://rdrr.io/r/base/sort_by.html) (R 4.4 and later),
  unless the radix method is written in the call (`method = "radix"`, a
  prefix of it as [`match.arg()`](https://rdrr.io/r/base/match.arg.html)
  reads it, or `c("radix")`): the radix method sorts text by its bytes.
  [`rank()`](https://rdrr.io/r/base/rank.html) and
  [`xtfrm()`](https://rdrr.io/r/base/xtfrm.html) always: neither has a
  byte-order method.

- `"factor"`: [`factor()`](https://rdrr.io/r/base/factor.html) and
  [`ordered()`](https://rdrr.io/r/base/factor.html) unless `levels` is
  given (by name, or as the second argument), and
  [`as.factor()`](https://rdrr.io/r/base/factor.html) and
  [`as.ordered()`](https://rdrr.io/r/base/factor.html) always: the
  levels of text are sorted by the session's collation.

- `"stringi"`: stringi's collators (`stri_sort()`, `stri_order()`,
  `stri_rank()`, `stri_cmp()`, `stri_compare()`, `stri_cmp_lt()`,
  `stri_cmp_le()`, `stri_cmp_gt()`, `stri_cmp_ge()`) unless `locale =`
  is a string that names a locale, for the same reason. A named locale
  makes the result the same on every machine with the same ICU version.

- `"vctrs"`:
  [`vctrs::vec_sort()`](https://vctrs.r-lib.org/reference/vec_order.html)
  and
  [`vctrs::vec_order()`](https://vctrs.r-lib.org/reference/vec_order.html),
  which order text with base R's
  [`order()`](https://rdrr.io/r/base/order.html), by the session's
  collation.

A name passed as a function, or named in
[`do.call()`](https://rdrr.io/r/base/do.call.html), is reported whatever
its arguments, since they cannot be read. A string that is exactly one
of the names is reported anywhere for the case functions
(`match.fun("toupper")`) and, for the others, whose names are common
string values (`"sort"`, `"order"`), where it is an argument of a
function that takes a function (`lapply(x, "sort")`,
`match.fun("order")`, `get("rank")`).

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
`excuses`, made with
[`locale_excuse()`](https://humanpred.github.io/localefree/reference/locale_excuse.md):
the `file` as it is reported, the function `fn` that holds the call, the
`call` (the function's name), the `reason`, and `n`, how many calls of
that name the function holds. While the function holds exactly `n` of
them they are excused; when it holds more or fewer, every one is
reported again, so a call added to an excused function is seen. A row
that excuses nothing is reported as a stale excuse, so the list cannot
outlive the code; a row for a function that no selected group looks for
is ignored, and a row whose `call` is not a function the scanner looks
for in any group (a misspelling) is an error.

## Files

Files are read as UTF-8; a file that is not is an error. A directory is
not scanned recursively. Only `.R` and `.r` files are scanned; an R
Markdown or Quarto document given by name is an error, as is a file
holding a NUL byte. A file given more than once, under any spelling of
its path (`a.R`, `./a.R`, `sub/../a.R`, an absolute path), is scanned
once and reported under the spelling that comes first in the order
given: two paths are one file when
[`normalizePath()`](https://rdrr.io/r/base/normalizePath.html) returns
the same path for both. Letter case is not folded: where a platform's
[`normalizePath()`](https://rdrr.io/r/base/normalizePath.html) does not
return the case the file has on disk, two case spellings of one file
count as two files and its calls are reported twice, which is safer than
taking two files for one. A file is reported by its path as given, with
forward slashes and without `./` steps; `dir/../` is kept, since `dir`
may be a link.

An excuse names a file as the scan reports it, so it follows the
spelling: an excuse for `a.R` does not match the file given as
`sub/../a.R`, or given first by its absolute path. Scan a package the
same way each time (its root, or its `R` directory). The result is in
the byte order of the file names and then by line, whatever order the
files were given in.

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
#> 1 /tmp/RtmpZnaVU5/file18ac6d0530aa.R    1 label toupper
#>                              code
#> 1 label <- function(x) toupper(x)
#>                                               why
#> 1 changes case by the session's locale (LC_CTYPE)

# Excuse a call that orders numbers.
numeric <- locale_excuse(file, "ranks", "sort", "x is numeric")
find_locale_calls(file, excuses = numeric, rules = "all")
#>                                 file line    fn    call
#> 1 /tmp/RtmpZnaVU5/file18ac6d0530aa.R    1 label toupper
#>                              code
#> 1 label <- function(x) toupper(x)
#>                                               why
#> 1 changes case by the session's locale (LC_CTYPE)

# Every group, so the sort() calls too.
find_locale_calls(file, rules = "all")
#>                                 file line    fn    call
#> 1 /tmp/RtmpZnaVU5/file18ac6d0530aa.R    1 label toupper
#> 2 /tmp/RtmpZnaVU5/file18ac6d0530aa.R    2 ranks    sort
#>                              code
#> 1 label <- function(x) toupper(x)
#> 2    ranks <- function(x) sort(x)
#>                                                                why
#> 1                  changes case by the session's locale (LC_CTYPE)
#> 2 orders text by the session's collation unless `method = "radix"`

# In a package's tests:
# expect_locale_free(testthat::test_path("..", ".."))
# expect_locale_free(testthat::test_path("..", ".."), excuses, rules = "all")
```
