# The smallest, largest, middle and range of text by its bytes

[`min()`](https://rdrr.io/r/base/Extremes.html),
[`max()`](https://rdrr.io/r/base/Extremes.html),
[`range()`](https://rdrr.io/r/base/range.html),
[`pmin()`](https://rdrr.io/r/base/Extremes.html),
[`pmax()`](https://rdrr.io/r/base/Extremes.html) and
[`median()`](https://rdrr.io/r/stats/median.html) for text, by the order
of its UTF-8 bytes, which is the same on every machine.

## Usage

``` r
lf_min(..., na.rm = FALSE, strict = TRUE)

lf_max(..., na.rm = FALSE, strict = TRUE)

lf_range(..., na.rm = FALSE, finite = FALSE, strict = TRUE)

lf_pmin(..., na.rm = FALSE, strict = TRUE)

lf_pmax(..., na.rm = FALSE, strict = TRUE)

lf_median(
  x,
  na.rm = FALSE,
  ...,
  even = c("error", "lower", "upper"),
  strict = TRUE
)
```

## Arguments

- ...:

  Character vectors (any vectors with `strict = FALSE`). For
  `lf_median()` with `strict = FALSE`, the further arguments of
  [`median()`](https://rdrr.io/r/stats/median.html).

- na.rm:

  Whether to drop missing values.

- strict:

  `TRUE` (the default) for the strict mode, `FALSE` for base R's
  behavior. It comes after `...` in every function, so it is given only
  by its full name. A stray positional argument is never a change of
  mode: it is an error, but in
  [`lf_order()`](https://humanpred.github.io/localefree/reference/lf_sort.md),
  where it is one more key, and in
  [`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md),
  where it is `na.last` as in base R. With `strict = FALSE` the result
  is identical to base R's for every call base R accepts; a call base R
  rejects (an argument it does not take, for one) is rejected too,
  sometimes with the package's classed error in place of base R's own.

- finite:

  For `lf_range()` with `strict = FALSE` only, as for
  [`range()`](https://rdrr.io/r/base/range.html).

- x:

  A character vector (any vector with `strict = FALSE`).

- even:

  For `lf_median()` with `strict = TRUE` only: for an even number of
  values, `"error"`, the `"lower"` middle value or the `"upper"` one.

## Value

Text, or with `strict = FALSE` what base R returns.

## Strict mode (`strict = TRUE`, the default)

Every argument must be text (character vectors or
[`localefree()`](https://humanpred.github.io/localefree/reference/localefree.md)
vectors); anything else is an error of class `localefree_error_type`.

- `lf_min()`, `lf_max()` and `lf_range()` return the smallest, the
  largest, or both, without names. A missing value gives `NA` unless
  `na.rm` is `TRUE`. There is no value of nothing: no value left is an
  error of class `localefree_error_empty`, where base R warns and
  returns `NA`. `lf_range()` refuses `finite`.

- `lf_pmin()` and `lf_pmax()` work element by element, recycling as
  [`pmin()`](https://rdrr.io/r/base/Extremes.html) does, and keep the
  attributes of the first argument.

- `lf_median()` returns the middle value of the sorted text. When the
  number of values is even there are two middle values and no text
  between them, so `even` says which to return; by default it is an
  error of class `localefree_error_even` (base R returns `NA` with a
  warning). No value left is an error of class `localefree_error_empty`.
  It takes no other argument.

The result is a
[`localefree()`](https://humanpred.github.io/localefree/reference/localefree.md)
vector when an argument is one (for `lf_pmin()` and `lf_pmax()`, the
first).

## Base mode (`strict = FALSE`)

What base R's function returns, for every input, with the same
recycling, names, dimensions, warnings and errors, except that text is
ordered by its bytes, as base R orders it with the collation `"C"`. When
an argument is text, base R turns the others into text: `lf_min()` and
`lf_max()` reduce each argument that is not text to its own extreme
first and turn that into text (a logical value through its integer, so
`TRUE` is `"1"`), and `lf_pmin()` and `lf_pmax()` turn every element
into text. As in base R,
[`min()`](https://rdrr.io/r/base/Extremes.html),
[`max()`](https://rdrr.io/r/base/Extremes.html) and
[`range()`](https://rdrr.io/r/base/range.html) dispatch on their first
argument only and read the others by their type (a factor as its codes,
a date as its number). Everything else takes base R's own path at once:
numbers, logical values, dates, factors, and every object with its own
methods for the function (`Summary` or the function;
[`median()`](https://rdrr.io/r/stats/median.html) for `lf_median()`);
the `Summary` method of a date or a date-time hands text on to base R's
internal function, so [`max()`](https://rdrr.io/r/base/Extremes.html) of
a date and text still follows the collation. For objects, `lf_pmin()`
and `lf_pmax()` run base R's own loop with the comparison made
locale-free. `even` is refused.

In both modes text is read as the section "What text is" of
[`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md)
describes; text that fails is an error of class
`localefree_error_invalid_text`.

## See also

Other locale-free functions:
[`lf_lt()`](https://humanpred.github.io/localefree/reference/lf_lt.md),
[`lf_replacements()`](https://humanpred.github.io/localefree/reference/lf_replacements.md),
[`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md),
[`lf_toupper()`](https://humanpred.github.io/localefree/reference/lf_toupper.md)

## Examples

``` r
lf_min(c("b", "B", "a"))
#> [1] "B"
lf_max(c("b", "B", "a"), "\u00e9")
#> [1] "é"
lf_range(c("b", NA, "a"), na.rm = TRUE)
#> [1] "a" "b"
lf_pmax(c(x = "a", y = "z"), c("b", "B"))
#>   x   y 
#> "b" "z" 
lf_median(c("c", "a", "b"))
#> [1] "b"
lf_median(c("d", "c", "a", "b"), even = "lower")
#> [1] "b"

# Base R's behavior, for any input.
lf_max(character(), strict = FALSE)
#> Warning: no non-missing arguments, returning NA
#> [1] NA
lf_max("5", c(10, 9), strict = FALSE)
#> [1] "5"
```
