# Sort, order and rank text by its bytes

Sort, order and rank text by its UTF-8 bytes, which is the order of its
Unicode code points and the same on every machine and in every locale:
`"B"` before `"a"`, `"10"` before `"9"`, and a letter with an accent
after `"z"`. Base R's [`sort()`](https://rdrr.io/r/base/sort.html),
[`order()`](https://rdrr.io/r/base/order.html),
[`rank()`](https://rdrr.io/r/base/rank.html) and
[`xtfrm()`](https://rdrr.io/r/base/xtfrm.html) put text in the order of
the session's collation instead, which differs between Windows, Linux,
macOS and a C locale. Ties keep their original order (the sort is
stable), also when `decreasing` is `TRUE`.

## Usage

``` r
lf_sort(x, decreasing = FALSE, ..., strict = TRUE)

lf_order(
  ...,
  na.last = TRUE,
  decreasing = FALSE,
  method = c("auto", "shell", "radix"),
  strict = TRUE
)

lf_rank(
  x,
  na.last = TRUE,
  ties.method = c("average", "first", "last", "random", "max", "min"),
  ...,
  strict = TRUE
)

lf_xtfrm(x, ..., strict = TRUE)
```

## Arguments

- x:

  A character vector (any vector with `strict = FALSE`).

- decreasing:

  Whether to put the largest first.

- ...:

  For `lf_sort()`, `na.last` (both modes) and, with `strict = FALSE`,
  the other arguments of [`sort()`](https://rdrr.io/r/base/sort.html).
  For `lf_order()`, the keys, of one length, the first ordering first.
  For `lf_rank()` and `lf_xtfrm()`, nothing: an argument here is an
  error, so that `strict` is given only by its full name.

- strict:

  `TRUE` (the default) for the strict mode, `FALSE` for base R's
  behavior. It comes after `...` in every function, so it is given only
  by its full name. A stray positional argument is never a change of
  mode: it is an error, but in `lf_order()`, where it is one more key,
  and in `lf_sort()`, where it is `na.last` as in base R. With
  `strict = FALSE` the result is identical to base R's for every call
  base R accepts; a call base R rejects (an argument it does not take,
  for one) is rejected too, sometimes with the package's classed error
  in place of base R's own.

- na.last:

  Where missing values go: `TRUE` last, `FALSE` first, `NA` removed; for
  `lf_rank()` also `"keep"`.

- method:

  For `lf_order()` with `strict = FALSE` only, as for
  [`order()`](https://rdrr.io/r/base/order.html).

- ties.method:

  How tied strings are ranked, as for
  [`rank()`](https://rdrr.io/r/base/rank.html).

## Value

As described for each mode. `strict` that is not `TRUE` or `FALSE` is an
error of class `localefree_error_argument`, as is an argument that only
the other mode takes.

## Strict mode (`strict = TRUE`, the default)

The functions take text (a character vector or a
[`localefree()`](https://humanpred.github.io/localefree/reference/localefree.md)
vector) and refuse anything else with an error of class
`localefree_error_type`; a bad argument is an error of class
`localefree_error_argument`.

- `lf_sort()` returns `x` sorted, with its names and its class; it takes
  `na.last` (by name, default `NA`: missing values removed). `partial`,
  `method` and `index.return` are refused.

- `lf_order()` takes one or more keys: text by its bytes, and a number,
  a logical value, a date or a factor's codes as base R orders them
  (none of which depends on the locale). `decreasing` may give one value
  for each key. `method` is refused. As in
  [`order()`](https://rdrr.io/r/base/order.html), every argument before
  `na.last` is a key: a logical vector is a key, and so is an argument
  with any other name, `stri = FALSE` included; `strict` is matched only
  by its full name.

- `lf_rank()` returns the ranks, as
  [`rank()`](https://rdrr.io/r/base/rank.html) does; `na.last` also
  takes `"keep"`.

- `lf_xtfrm()` returns the integer key
  [`xtfrm()`](https://rdrr.io/r/base/xtfrm.html) returns for text: the
  minimum rank of each string, `NA` for `NA`.

## Base mode (`strict = FALSE`)

The functions return what base R's function returns, for every input and
with every argument of base R's function (`partial`, `method`,
`index.return` and the rest), except that text is put in the order of
its bytes, as base R does with the collation `"C"`. Numbers, logical
values, dates, factors and every object with its own
[`sort()`](https://rdrr.io/r/base/sort.html),
[`xtfrm()`](https://rdrr.io/r/base/xtfrm.html) or comparison methods
take base R's own path at once; a character vector with a class that has
none of these methods is ordered as text. `partial` sorting of text is
base R's own partial sort, run on an integer key of the text, so its
result, its errors and its handling of missing values are those of the
running version of R; making the key ranks all of the text, so it costs
about what a full sort costs, more than base R's partial sort. So does
base-mode
[`lf_median()`](https://humanpred.github.io/localefree/reference/lf_min.md),
which sorts partially as
[`median()`](https://rdrr.io/r/stats/median.html) does. The differences
from base R that remain: `method` does not change the order of text, and
text that is not valid UTF-8, or is marked as bytes, is an error of
class `localefree_error_invalid_text`.
[`lf_replacements()`](https://humanpred.github.io/localefree/reference/lf_replacements.md)
returns these forms under base R's names.

## What text is

Every function of the package reads text the same way, in both modes.
Text marked UTF-8 must be valid UTF-8. Text marked Latin-1 is read as
the characters it holds. Unmarked text is in the session's native
encoding: in a UTF-8 session it must be valid UTF-8; in a C or POSIX
session, whose native encoding is ASCII, it must be ASCII (a byte above
0x7F has no meaning there, so it is refused rather than guessed at); in
any other session it must be valid in that encoding, and is translated
to UTF-8. Text marked as bytes is refused whatever it holds. Each check
is made on the text's own bytes before it is translated. Text that fails
is an error of class `localefree_error_invalid_text`, whose message
lists the first five positions that fail and whose `positions` field
holds all of them.

Under a native encoding other than UTF-8, what is valid is what the
platform's converter accepts: under Windows code page 1252 the byte 0x81
becomes U+0081 and is accepted, as
[`iconv()`](https://rdrr.io/r/base/iconv.html) translates it. Names are
not text here: they are carried as they are and not checked.

In strict mode a logical vector holding nothing but `NA` (R's untyped
missing value, as a bare `NA` is) is missing text wherever text is
taken, so `lf_min("a", NA)` is `NA`, and an empty logical vector
([`logical()`](https://rdrr.io/r/base/logical.html)) is empty text;
`NA_integer_`, `NA_real_` and a logical vector with a `TRUE` or `FALSE`
in it are still not text.

## See also

Other locale-free functions:
[`lf_lt()`](https://humanpred.github.io/localefree/reference/lf_lt.md),
[`lf_min()`](https://humanpred.github.io/localefree/reference/lf_min.md),
[`lf_replacements()`](https://humanpred.github.io/localefree/reference/lf_replacements.md),
[`lf_toupper()`](https://humanpred.github.io/localefree/reference/lf_toupper.md)

## Examples

``` r
x <- c("b", "B", "a", "10", "9", "\u00e9", "z", NA)
lf_sort(x)
#> [1] "10" "9"  "B"  "a"  "b"  "z"  "é" 
lf_sort(x, decreasing = TRUE, na.last = TRUE)
#> [1] "é"  "z"  "b"  "a"  "B"  "9"  "10" NA  
lf_order(c("b", "a", "b"), c(2, 1, 1))
#> [1] 2 3 1
lf_rank(c("b", "a", "b"))
#> [1] 2.5 1.0 2.5
lf_xtfrm(c("b", "a", "b", NA))
#> [1]  2  1  2 NA

# Base R's behavior, for any input.
lf_sort(c(10, 9, 100), strict = FALSE)
#> [1]   9  10 100
lf_sort(c(b = "b", a = "a"), index.return = TRUE, strict = FALSE)
#> $x
#>   a   b 
#> "a" "b" 
#> 
#> $ix
#> [1] 2 1
#> 
```
