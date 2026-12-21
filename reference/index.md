# Package index

## Locale-free functions

Sort, order, rank, compare and change the case of text, the same on
every machine: strict by default, base R’s behavior with
`strict = FALSE`, and those forms as a list for binding into an
evaluation environment.

- [`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md)
  [`lf_order()`](https://humanpred.github.io/localefree/reference/lf_sort.md)
  [`lf_rank()`](https://humanpred.github.io/localefree/reference/lf_sort.md)
  [`lf_xtfrm()`](https://humanpred.github.io/localefree/reference/lf_sort.md)
  : Sort, order and rank text by its bytes
- [`lf_lt()`](https://humanpred.github.io/localefree/reference/lf_lt.md)
  [`lf_le()`](https://humanpred.github.io/localefree/reference/lf_lt.md)
  [`lf_gt()`](https://humanpred.github.io/localefree/reference/lf_lt.md)
  [`lf_ge()`](https://humanpred.github.io/localefree/reference/lf_lt.md)
  : Compare text by its bytes
- [`lf_min()`](https://humanpred.github.io/localefree/reference/lf_min.md)
  [`lf_max()`](https://humanpred.github.io/localefree/reference/lf_min.md)
  [`lf_range()`](https://humanpred.github.io/localefree/reference/lf_min.md)
  [`lf_pmin()`](https://humanpred.github.io/localefree/reference/lf_min.md)
  [`lf_pmax()`](https://humanpred.github.io/localefree/reference/lf_min.md)
  [`lf_median()`](https://humanpred.github.io/localefree/reference/lf_min.md)
  : The smallest, largest, middle and range of text by its bytes
- [`lf_toupper()`](https://humanpred.github.io/localefree/reference/lf_toupper.md)
  [`lf_tolower()`](https://humanpred.github.io/localefree/reference/lf_toupper.md)
  [`lf_casefold()`](https://humanpred.github.io/localefree/reference/lf_toupper.md)
  [`lf_fold()`](https://humanpred.github.io/localefree/reference/lf_toupper.md)
  : Change the case of text, the same in every locale
- [`lf_replacements()`](https://humanpred.github.io/localefree/reference/lf_replacements.md)
  : The base R replacements as a named list

## The localefree class

A character vector whose ordering and comparison follow the bytes, and
where it cannot help.

- [`localefree()`](https://humanpred.github.io/localefree/reference/localefree.md)
  [`as_localefree()`](https://humanpred.github.io/localefree/reference/localefree.md)
  [`is_localefree()`](https://humanpred.github.io/localefree/reference/localefree.md)
  : Text whose order does not depend on the locale
- [`localefree_limits()`](https://humanpred.github.io/localefree/reference/localefree_limits.md)
  : Where the localefree class helps, and where it cannot

## Finding locale-dependent code

- [`find_locale_calls()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md)
  [`expect_locale_free()`](https://humanpred.github.io/localefree/reference/find_locale_calls.md)
  : Find calls whose result depends on the locale
- [`locale_excuse()`](https://humanpred.github.io/localefree/reference/locale_excuse.md)
  : Excuse a call that find_locale_calls() reports

## The package

- [`localefree-package`](https://humanpred.github.io/localefree/reference/localefree-package.md)
  : localefree: text ordering and case mapping that do not depend on the
  locale
