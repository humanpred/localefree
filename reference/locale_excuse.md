# Excuse calls that find_locale_calls() reports

Makes the rows of the `excuses` argument of
[`find_locale_calls()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md)
and
[`expect_locale_free()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md).
A row excuses the calls of `call` in the function `fn` of `file` while
that function holds exactly `n` of them; when it holds more or fewer,
every one of them is reported again, so that a new call added to an
excused function is looked at. The arguments are recycled to a common
length; a length of zero gives no excuses.

## Usage

``` r
locale_excuse(file, fn, call, reason, n = 1L)
```

## Arguments

- file:

  The file, as
  [`find_locale_calls()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md)
  reports it (`./a.R` and `a.R` are the same file). The report follows
  the spelling of the path the scan was given, so an excuse matches only
  a scan given the file the same way (see the section Files of
  [`find_locale_calls()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md)).

- fn:

  The function that holds the call, as
  [`find_locale_calls()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md)
  reports it (see the section below).

- call:

  The name of the function called (`"sort"`, `"toupper"`).

- reason:

  Why the calls do not depend on the locale.

- n:

  How many calls of `call` the function holds, a whole number from 1 to
  the largest integer.

## Value

A data frame with the columns `file`, `fn`, `call`, `reason` and `n`. A
value that is not text (or for `n` a count), a missing or empty value
(but an empty `fn`), or lengths that do not recycle, are an error of
class `localefree_error_excuses`.

## Which function holds a call

`fn` is the target of the top-level assignment that holds the call: `f`
in `f <- function(x) ...`, and `lst$f` in `lst$f <- function(x) ...`. A
function defined as a named argument inside that assignment is added
after a `$`: the method `f` of
`X <- R6::R6Class("X", public = list(f = function() ...))` is `X$f`, and
so is `f` in `X <- list(f = function() ...)`. A call in `setMethod()`,
`setGeneric()`, `setReplaceMethod()` or `setValidity()` at the top level
is held by that call with its first two arguments as written, such as
`setMethod("show", "myclass")`. Anything else at the top level, in
[`local()`](https://rdrr.io/r/base/eval.html) among them, is `""`; give
such code a function of its own to excuse it precisely.

## See also

Other source scanner:
[`find_locale_calls()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md)

## Examples

``` r
rbind(
  locale_excuse("R/a.R", "positions", "order", "integers"),
  locale_excuse("R/b.R", "codes", c("sort", "rank"), "numbers", n = c(2, 1))
)
#>    file        fn  call   reason n
#> 1 R/a.R positions order integers 1
#> 2 R/b.R     codes  sort  numbers 2
#> 3 R/b.R     codes  rank  numbers 1
```
