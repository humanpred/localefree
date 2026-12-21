# Excuse a call that find_locale_calls() reports

Makes the rows of the `excuses` argument of
[`find_locale_calls()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md)
and
[`expect_locale_free()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md):
each excuses every reported call of `call` in the function `fn` of
`file`. The arguments are recycled to a common length.

## Usage

``` r
locale_excuse(file, fn, call, reason)
```

## Arguments

- file:

  The file, as
  [`find_locale_calls()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md)
  reports it.

- fn:

  The target of the top-level assignment that holds the call (`""` for a
  call in no assignment), as
  [`find_locale_calls()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md)
  reports it.

- call:

  The name of the function called (`"sort"`, `"toupper"`).

- reason:

  Why the call does not depend on the locale.

## Value

A data frame with the columns `file`, `fn`, `call` and `reason`. Missing
or empty values (but an empty `fn`) are an error of class
`localefree_error_excuses`.

## See also

Other source scanner:
[`find_locale_calls()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md)

## Examples

``` r
rbind(
  locale_excuse("R/a.R", "positions", "order", "integers"),
  locale_excuse("R/b.R", "codes", c("sort", "rank"), "numbers")
)
#>    file        fn  call   reason
#> 1 R/a.R positions order integers
#> 2 R/b.R     codes  sort  numbers
#> 3 R/b.R     codes  rank  numbers
```
