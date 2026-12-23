# The base R replacements as a named list

Returns the base-mode (`strict = FALSE`) forms of the package's
functions, named by the base R function each replaces, so that code
evaluated in an environment or a data mask built from the list calls
them in place of base R's and gets what base R returns, with only the
dependence on the locale removed: `sort` is `lf_sort(strict = FALSE)`,
`<` is `lf_lt(strict = FALSE)`, `toupper` is
`lf_toupper(strict = FALSE)`, and so on. Each takes exactly the
arguments of the base R function it replaces. Code that names a function
by its namespace ([`base::sort()`](https://rdrr.io/r/base/sort.html))
still reaches base R's.

## Usage

``` r
lf_replacements(names = NULL)
```

## Arguments

- names:

  `NULL` for all the replacements, or the names of base R functions to
  return the replacements of, without repeats.

## Value

A named list of functions. A name that is not one of the replaced
functions is an error of class `localefree_error_argument`.

## Details

The replaced functions are `toupper`, `tolower`, `casefold`, `sort`,
`order`, `rank`, `xtfrm`, `<`, `<=`, `>`, `>=`, `min`, `max`, `range`,
`pmin`, `pmax` and `median`. Equality (`==`, `!=`),
[`match()`](https://rdrr.io/r/base/match.html), `%in%`,
[`unique()`](https://rdrr.io/r/base/unique.html) and
[`duplicated()`](https://rdrr.io/r/base/duplicated.html) do not depend
on the locale, and are not replaced.

## See also

Other locale-free functions:
[`lf_lt()`](https://humanpred.github.io/localefree/reference/lf_lt.md),
[`lf_min()`](https://humanpred.github.io/localefree/reference/lf_min.md),
[`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md),
[`lf_toupper()`](https://humanpred.github.io/localefree/reference/lf_toupper.md)

## Examples

``` r
env <- list2env(lf_replacements(), parent = baseenv())
eval(quote(sort(c("b", "B", "a"))), env)
#> [1] "B" "a" "b"
eval(quote(toupper("i")), env)
#> [1] "I"
eval(quote(max("5", c(10, 9))), env)
#> [1] "5"

names(lf_replacements())
#>  [1] "toupper"  "tolower"  "casefold" "sort"     "order"    "rank"    
#>  [7] "xtfrm"    "<"        "<="       ">"        ">="       "min"     
#> [13] "max"      "range"    "pmin"     "pmax"     "median"  
lf_replacements(c("<", "max"))
#> $`<`
#> function (e1, e2) 
#> {
#>     lf_lt(e1, e2, strict = FALSE)
#> }
#> <bytecode: 0x55d79836b418>
#> <environment: namespace:localefree>
#> 
#> $max
#> function (..., na.rm = FALSE) 
#> {
#>     lf_max(..., na.rm = na.rm, strict = FALSE)
#> }
#> <bytecode: 0x55d798377af0>
#> <environment: namespace:localefree>
#> 
```
