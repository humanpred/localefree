# Where the localefree class helps, and where it cannot

The measured behavior of a
[`localefree()`](https://humanpred.github.io/localefree/reference/localefree.md)
vector `x` in common calls, as a data frame. The help page of
[`localefree()`](https://humanpred.github.io/localefree/reference/localefree.md)
shows the same table, and the package's tests evaluate every row against
the class, so the table and the class cannot disagree.

## Usage

``` r
localefree_limits()
```

## Value

A data frame with one row per call: `call` (the code, with `x` a
`localefree` vector), `result` (one of the four above), `class_kept`
(whether a text result is still a `localefree` vector; `NA` when the
result is not text), `needs` (a package the call needs, `NA` for none),
`note`, and two columns for the tests: `input`, the code of the
`localefree` vector `x` the row is measured on where the usual one,
`localefree(c("b", "B", "a"))`, cannot tell the byte order from the
session's, and `bytes`, the code of what the byte order gives, which the
result must equal ("keeps the byte order") or must not ("ignores the
class"); `NA` where not needed.

## Details

The `result` of a row is one of:

- `"keeps the byte order"`: the result is what the same call gives on
  plain text with the collation `"C"`, whatever the session's collation.

- `"no locale involved"`: the call does not order or case text, so no
  locale changes it.

- `"drops the class"`: the result is plain text; it holds the same text,
  but sorting it later follows the session's collation.

- `"ignores the class"`: the function does not dispatch on class, and
  gives what it gives for plain text: an order or a case that follows
  the session's locale or collation, or the function's own named locale.
  Use the package's functions instead.

## See also

Other localefree class:
[`localefree()`](https://humanpred.github.io/localefree/reference/localefree.md)

## Examples

``` r
limits <- localefree_limits()
limits[limits$result == "ignores the class", c("call", "note")]
#>                                                                                  call
#> 9                                                                         max("a", x)
#> 10                                                                        min("a", x)
#> 11                                                                      range("a", x)
#> 52                                                                         toupper(x)
#> 53                                                               stringr::str_sort(x)
#> 54                                               stringi::stri_sort(x, locale = "en")
#> 55                                                                        sort.int(x)
#> 56                                                                       sort.list(x)
#> 57                                                                     is.unsorted(x)
#> 58 merge(data.frame(k = x, v = seq_along(x)), data.frame(k = c("a", "B"), w = 1:2))$k
#> 59                                                  grepl("A", x, ignore.case = TRUE)
#>                                                                                                 note
#> 9  `min()`, `max()` and `range()` dispatch on their first argument; put `x` first, or use `lf_max()`
#> 10                                                                                                  
#> 11                                                                                                  
#> 52          also `tolower()` and `casefold()`: case follows the session's locale; use `lf_toupper()`
#> 53                          ICU's "en" order, the function's own locale; also `stringr::str_order()`
#> 54                                                                                  ICU's "en" order
#> 55                                                                       use `sort()` or `lf_sort()`
#> 56                                                                     use `order()` or `lf_order()`
#> 57                                                                    use `is.unsorted(lf_xtfrm(x))`
#> 58                               `merge()` orders its rows with `sort.list()`; order them afterwards
#> 59                     also `sub()` and `gsub()`: matching without case follows the session's locale
```
