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
result is not text), `needs` (a package the call needs, `NA` for none)
and `note`.

## Details

The `result` of a row is one of:

- `"keeps the byte order"`: the result is what the same call gives on
  plain text with the collation `"C"`, whatever the session's collation.

- `"no locale involved"`: the call does not order or case text, so no
  locale changes it.

- `"drops the class"`: the result is plain text; it holds the same text,
  but sorting it later follows the session's collation.

- `"ignores the class"`: the function does not dispatch on class, and
  its result follows the session's locale or collation as it does for
  plain text. Use the explicit functions or the replacements instead.

## See also

Other localefree class:
[`localefree()`](https://humanpred.github.io/localefree/reference/localefree.md)

## Examples

``` r
limits <- localefree_limits()
limits[limits$result == "ignores the class", c("call", "note")]
#>                                                                                  call
#> 39                                                                         toupper(x)
#> 40                                                                        sort.int(x)
#> 41                                                                       sort.list(x)
#> 42                                                                     is.unsorted(x)
#> 43 merge(data.frame(k = x, v = seq_along(x)), data.frame(k = c("a", "B"), w = 1:2))$k
#> 44                                                  grepl("A", x, ignore.case = TRUE)
#>                                                                                        note
#> 39 also `tolower()` and `casefold()`: case follows the session's locale; use `lf_toupper()`
#> 40                                                              use `sort()` or `lf_sort()`
#> 41                                                            use `order()` or `lf_order()`
#> 42                                                           use `is.unsorted(lf_xtfrm(x))`
#> 43                      `merge()` orders its rows with `sort.list()`; order them afterwards
#> 44            also `sub()` and `gsub()`: matching without case follows the session's locale
```
