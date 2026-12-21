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
  strict = TRUE
)

lf_xtfrm(x, strict = TRUE)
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

- strict:

  `TRUE` (the default) for the strict mode, `FALSE` for base R's
  behavior. Give it by name.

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
  for each key. `method` is refused.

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
none of these methods is ordered as text. The differences from base R
that remain: `method` does not change the order of text; `partial`
sorting of text sorts it fully (which puts the elements at those
positions in their place, as `partial` promises, and may place the
others differently from base R); and text that is not valid UTF-8, or is
marked as bytes, is an error of class `localefree_error_invalid_text`.
[`lf_replacements()`](https://humanpred.github.io/localefree/reference/lf_replacements.md)
returns these forms under base R's names.

In both modes text marked Latin-1, or in the native encoding, is read as
the characters it holds, and text that is not valid UTF-8, or is marked
as bytes, is refused with an error of class
`localefree_error_invalid_text`.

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
