# Compare text by its bytes

`<`, `<=`, `>` and `>=` for text, by the order of its UTF-8 bytes, which
is the same on every machine: `lf_lt("B", "a")` is `TRUE` everywhere,
where `"B" < "a"` follows the session's collation. Both modes replace
each side by the rank of its text in the byte order of both sides
together, keeping its attributes, and call base R's own operator on the
ranks, so recycling (with its warning when the longer length is not a
multiple of the shorter), names, dimensions and dimension names are base
R's. A missing value compares as `NA`.

## Usage

``` r
lf_lt(e1, e2, ..., strict = TRUE)

lf_le(e1, e2, ..., strict = TRUE)

lf_gt(e1, e2, ..., strict = TRUE)

lf_ge(e1, e2, ..., strict = TRUE)
```

## Arguments

- e1, e2:

  Character vectors (any vectors with `strict = FALSE`).

- ...:

  Nothing: an argument here is an error, so that `strict` is given only
  by its full name.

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

## Value

A logical vector, with the attributes base R gives it.

## Strict mode (`strict = TRUE`, the default)

Both arguments must be text (character vectors or
[`localefree()`](https://humanpred.github.io/localefree/reference/localefree.md)
vectors); a logical vector of nothing but `NA` (such as a bare `NA`) is
read as missing text, as `==` reads it. Anything else is an error of
class `localefree_error_type`, and a missing second argument one of
class `localefree_error_argument`.

## Base mode (`strict = FALSE`)

What base R's operator returns, for every input, except that text is
compared by its bytes, as base R compares it with the collation `"C"`.
As in base R, a number, a logical, complex or raw value on the other
side of text is turned into text first (`lf_lt(10, "9", strict = FALSE)`
is `TRUE`, as `10 < "9"` is), and so is a list, element by element as
[`as.character()`](https://rdrr.io/r/base/character.html) turns it.
Numbers, factors, dates and every object with its own `Ops` or operator
method take base R's own path at once; a character vector with a class
that has no such method is compared as text. A data frame's own `Ops`
method compares each column with base R's operator, so a data frame
compared with text still follows the collation.

In both modes text is read as the section "What text is" of
[`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md)
describes; text that fails is an error of class
`localefree_error_invalid_text`.

## See also

Other locale-free functions:
[`lf_min()`](https://humanpred.github.io/localefree/reference/lf_min.md),
[`lf_replacements()`](https://humanpred.github.io/localefree/reference/lf_replacements.md),
[`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md),
[`lf_toupper()`](https://humanpred.github.io/localefree/reference/lf_toupper.md)

## Examples

``` r
lf_lt("B", "a")
#> [1] TRUE
lf_gt(c(a = "\u00e9", b = "e"), "z")
#>     a     b 
#>  TRUE FALSE 
lf_le(c("a", "b", NA), "b")
#> [1] TRUE TRUE   NA
lf_lt(10, "9", strict = FALSE)
#> [1] TRUE
```
