# Text whose order does not depend on the locale

A `localefree` vector is a character vector that sorts, orders, ranks
and compares by its UTF-8 bytes wherever R dispatches on its class:
[`sort()`](https://rdrr.io/r/base/sort.html),
[`order()`](https://rdrr.io/r/base/order.html),
[`rank()`](https://rdrr.io/r/base/rank.html),
[`xtfrm()`](https://rdrr.io/r/base/xtfrm.html), `<`, `<=`, `>`, `>=`,
[`min()`](https://rdrr.io/r/base/Extremes.html),
[`max()`](https://rdrr.io/r/base/Extremes.html),
[`range()`](https://rdrr.io/r/base/range.html),
[`median()`](https://rdrr.io/r/stats/median.html),
[`pmin()`](https://rdrr.io/r/base/Extremes.html) and
[`pmax()`](https://rdrr.io/r/base/Extremes.html) (through `<`), and
[`dplyr::arrange()`](https://dplyr.tidyverse.org/reference/arrange.html)
and the other vctrs-based orderings. The methods call the package's
functions in their strict mode
([`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md),
[`lf_lt()`](https://humanpred.github.io/localefree/reference/lf_lt.md),
[`lf_max()`](https://humanpred.github.io/localefree/reference/lf_min.md),
[`lf_median()`](https://humanpred.github.io/localefree/reference/lf_min.md)
and so on), so the class and the functions cannot disagree, and they are
strict as those are: [`max()`](https://rdrr.io/r/base/Extremes.html) of
nothing and [`median()`](https://rdrr.io/r/stats/median.html) of an even
number of values are errors. For base R's behavior on a `localefree`
vector, call the function with `strict = FALSE`, as in
`lf_max(x, strict = FALSE)`. Its text is stored as UTF-8, checked when
the vector is made.

## Usage

``` r
localefree(x = character())

as_localefree(x)

is_localefree(x)
```

## Arguments

- x:

  For `localefree()`, a character vector. For `as_localefree()`, a
  character vector, a factor (its labels) or a `localefree` vector. For
  `is_localefree()`, anything.

## Value

`localefree()` and `as_localefree()`: a `localefree` vector, with the
names of `x`. Anything else is an error of class
`localefree_error_type`, and text that is not valid UTF-8, or is marked
as bytes, an error of class `localefree_error_invalid_text`.
`is_localefree()`: `TRUE` or `FALSE`.

## Details

The class is built with vctrs on a character vector, so
[`is.character()`](https://rdrr.io/r/base/character.html) is `TRUE` for
it and most functions for text accept it. It combines with plain
character vectors in either order into a `localefree` vector under
vctrs' rules
([`vctrs::vec_c()`](https://vctrs.r-lib.org/reference/vec_c.html),
[`dplyr::if_else()`](https://dplyr.tidyverse.org/reference/if_else.html),
[`dplyr::bind_rows()`](https://dplyr.tidyverse.org/reference/bind_rows.html),
and [`c()`](https://rdrr.io/r/base/c.html) when the `localefree` vector
comes first). Base R's [`c()`](https://rdrr.io/r/base/c.html) dispatches
on its first argument only, so `c("z", x)` is a plain character vector;
write `c(x, "z")` or `vctrs::vec_c("z", x)`. It does not combine with
numbers, logical values or factors (an error, as vctrs gives for
incompatible types); convert them to text first. Arithmetic is an error.

## Where the class cannot help

A class changes only what dispatches on it. The table below is measured
by the package's tests on the class itself, so it cannot drift from what
the class does. "keeps the byte order" means the result follows the byte
order (and is still a `localefree` vector where it is text); "drops the
class" means the result is a plain character vector (or a factor) whose
later sorting follows the session's collation again; "ignores the class"
means the function does not dispatch on class and follows the session's
locale. For these, use the package's functions
([`lf_toupper()`](https://humanpred.github.io/localefree/reference/lf_toupper.md),
[`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md)
and the rest).

|  |  |  |  |
|----|----|----|----|
| Call | Result | Still `localefree` | Note |
| `sort(x)` | keeps the byte order | yes |  |
| `order(x)` | keeps the byte order |  |  |
| `rank(x)` | keeps the byte order |  | base R's [`rank()`](https://rdrr.io/r/base/rank.html) compares an object with its `>` method |
| `xtfrm(x)` | keeps the byte order |  |  |
| `x < "a"` | keeps the byte order |  | also `<=`, `>`, `>=`; the other side must be text |
| `"a" > x` | keeps the byte order |  |  |
| `min(x)` | keeps the byte order | yes | also [`max()`](https://rdrr.io/r/base/Extremes.html); no value at all is an error |
| `range(x)` | keeps the byte order | yes |  |
| `median(x)` | keeps the byte order | yes | an even number of values is an error, see [`lf_median()`](https://humanpred.github.io/localefree/reference/lf_min.md) |
| `pmin(x, "a")` | keeps the byte order | yes | base R's loop for objects compares with `<` |
| `pmax("a", x)` | keeps the byte order | no | the result has the attributes of the first argument |
| `factor(x)` | keeps the byte order |  | a factor whose levels are in byte order |
| `names(table(x))` | keeps the byte order | no | the levels of the factor [`table()`](https://rdrr.io/r/base/table.html) makes |
| `names(split(seq_along(x), x))` | keeps the byte order | no |  |
| `data.frame(k = x)[order(data.frame(k = x)$k), "k"]` | keeps the byte order | yes |  |
| `vctrs::vec_sort(x)` | keeps the byte order | yes |  |
| `dplyr::arrange(data.frame(k = x), k)$k` | keeps the byte order | yes |  |
| `dplyr::arrange(data.frame(k = x), dplyr::desc(k))$k` | keeps the byte order | yes |  |
| `unique(x)` | no locale involved | yes |  |
| `x[2:3]` | no locale involved | yes | also [`rep()`](https://rdrr.io/r/base/rep.html), [`rev()`](https://rdrr.io/r/base/rev.html), [`head()`](https://rdrr.io/r/utils/head.html) |
| `c(x, "z")` | no locale involved | yes |  |
| `vctrs::vec_c("z", x)` | no locale involved | yes |  |
| `rbind(data.frame(k = x), data.frame(k = "z"))$k` | no locale involved | yes |  |
| `dplyr::if_else(c(TRUE, FALSE, TRUE), "z", x)` | no locale involved | yes |  |
| `dplyr::bind_rows(data.frame(k = "z"), data.frame(k = x))$k` | no locale involved | yes |  |
| `match("a", x)` | no locale involved |  | also `%in%` |
| `chartr("a", "A", x)` | no locale involved | yes |  |
| `c("z", x)` | drops the class | no | [`c()`](https://rdrr.io/r/base/c.html) dispatches on its first argument; write `c(x, "z")` |
| `paste0(x, "!")` | drops the class | no | also [`paste()`](https://rdrr.io/r/base/paste.html) |
| `sprintf("%s", x)` | drops the class | no |  |
| `format(x)` | drops the class | no |  |
| `as.character(x)` | drops the class | no |  |
| `ifelse(c(TRUE, FALSE, TRUE), x, "z")` | drops the class | no | [`dplyr::if_else()`](https://dplyr.tidyverse.org/reference/if_else.html) keeps it |
| `unlist(list(x))` | drops the class | no |  |
| `strsplit(x, "")[[1L]]` | drops the class | no |  |
| `sapply(x, identity)` | drops the class | no | also [`vapply()`](https://rdrr.io/r/base/lapply.html) and [`lapply()`](https://rdrr.io/r/base/lapply.html) |
| `names(stats::setNames(seq_along(x), x))` | drops the class | no |  |
| `rbind(data.frame(k = "z"), data.frame(k = x))$k` | drops the class | no | the column takes the type of the first data frame |
| `toupper(x)` | ignores the class | yes | also [`tolower()`](https://rdrr.io/r/base/chartr.html) and [`casefold()`](https://rdrr.io/r/base/chartr.html): case follows the session's locale; use [`lf_toupper()`](https://humanpred.github.io/localefree/reference/lf_toupper.md) |
| `sort.int(x)` | ignores the class | no | use [`sort()`](https://rdrr.io/r/base/sort.html) or [`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md) |
| `sort.list(x)` | ignores the class |  | use [`order()`](https://rdrr.io/r/base/order.html) or [`lf_order()`](https://humanpred.github.io/localefree/reference/lf_sort.md) |
| `is.unsorted(x)` | ignores the class |  | use `is.unsorted(lf_xtfrm(x))` |
| `merge(data.frame(k = x, v = seq_along(x)), data.frame(k = c("a", "B"), w = 1:2))$k` | ignores the class | yes | [`merge()`](https://rdrr.io/r/base/merge.html) orders its rows with [`sort.list()`](https://rdrr.io/r/base/order.html); order them afterwards |
| `grepl("A", x, ignore.case = TRUE)` | ignores the class |  | also [`sub()`](https://rdrr.io/r/base/grep.html) and [`gsub()`](https://rdrr.io/r/base/grep.html): matching without case follows the session's locale |

## See also

[`localefree_limits()`](https://humanpred.github.io/localefree/reference/localefree_limits.md)
for the table above as a data frame.

Other localefree class:
[`localefree_limits()`](https://humanpred.github.io/localefree/reference/localefree_limits.md)

## Examples

``` r
x <- localefree(c("b", "B", "a", "\u00e9", "z"))
x
#> <localefree[5]>
#> [1] b B a é z
sort(x)
#> <localefree[5]>
#> [1] B a b z é
x < "a"
#> [1] FALSE  TRUE FALSE FALSE FALSE
max(x)
#> <localefree[1]>
#> [1] é
order(x)
#> [1] 2 3 1 5 4

# Combining with plain text.
c(x, "Z")
#> <localefree[6]>
#> [1] b B a é z Z
vctrs::vec_c("Z", x)
#> <localefree[6]>
#> [1] Z b B a é z

# In a data frame.
d <- data.frame(id = 1:3, name = localefree(c("b", "B", "a")))
d[order(d$name), ]
#>   id name
#> 2  2    B
#> 3  3    a
#> 1  1    b
```
