# Change the case of text, the same in every locale

`lf_toupper()` and `lf_tolower()` change the case of text that is stored
or shown, and `lf_casefold()` does either, as
[`casefold()`](https://rdrr.io/r/base/chartr.html) does. `lf_fold()`
gives the key under which two spellings that differ only in case are
equal, for matching (`lf_fold("STRASSE") == lf_fold("Stra\u00dfe")`);
base R has no case folding, so it has no base twin. Compare folded keys
rather than upper- or lower-cased text: case folding is defined for
matching, and case mapping is not (`lf_toupper("stra\u00dfe")` is
`"STRASSE"`, but `lf_tolower("STRASSE")` is `"strasse"`, not the word
with the sharp s).

## Usage

``` r
lf_toupper(x, ..., strict = TRUE)

lf_tolower(x, ..., strict = TRUE)

lf_casefold(x, upper = FALSE, ..., strict = TRUE)

lf_fold(x, ..., strict = TRUE)
```

## Arguments

- x:

  A character vector, a
  [`localefree()`](https://humanpred.github.io/localefree/reference/localefree.md)
  vector or a factor (anything
  [`as.character()`](https://rdrr.io/r/base/character.html) takes with
  `strict = FALSE`).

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

- upper:

  Whether to change to upper case.

## Value

`x` with its text in upper case, lower case or case folded.

## Details

Base R's [`toupper()`](https://rdrr.io/r/base/chartr.html) and
[`tolower()`](https://rdrr.io/r/base/chartr.html) follow the session's
locale: in a Turkish or Azeri locale `toupper("i")` is the dotted
capital I (U+0130) and `tolower("I")` the dotless i (U+0131). stringi's
[`stringi::stri_trans_toupper()`](https://rdrr.io/pkg/stringi/man/stri_trans_casemap.html)
and
[`stringi::stri_trans_tolower()`](https://rdrr.io/pkg/stringi/man/stri_trans_casemap.html)
follow stringi's default locale, which is set from the session's, and so
do the locale identifiers `"root"` and `"und"`, which stringi reads as
that default. Here the case is changed by Unicode's default full case
mapping (SpecialCasing.txt without its language-specific entries) for
the POSIX locale `"en_US_POSIX"`, whose language has no case rules of
its own, and folded by Unicode's default full case folding
(CaseFolding.txt, statuses C and F, without the Turkic entries), which
takes no locale at all
([`stringi::stri_trans_casefold()`](https://rdrr.io/pkg/stringi/man/stri_trans_casemap.html)).
`lf_toupper("i")` is always `"I"`, and `lf_tolower("I")` always `"i"`.

Beyond ASCII, full mapping can change the number of characters, in both
modes:

- the sharp s (U+00DF) upper-cases to `"SS"` and folds to `"ss"`, where
  base R leaves it;

- the dotted capital I (U+0130) lower-cases and folds to `"i"` followed
  by the combining dot above (U+0307); the dotless i (U+0131)
  upper-cases to `"I"` and folds to itself;

- a ligature such as U+FB01 upper-cases to its letters (`"FI"`);

- a capital sigma at the end of a word lower-cases to the final sigma
  (U+03C2), where base R gives the medial one.

## Strict mode (`strict = TRUE`, the default)

`x` must be text or a factor. Missing values stay missing, and the type,
length, names and other attributes of `x` are kept (a
[`localefree()`](https://humanpred.github.io/localefree/reference/localefree.md)
vector stays one). A factor gives a factor whose levels are mapped;
levels that map alike merge into the place of the first of them, an
ordered factor stays ordered, and an `NA` level (from
[`addNA()`](https://rdrr.io/r/base/factor.html)) stays a level. Anything
else, a number or a logical value included, is an error of class
`localefree_error_type`: it has no case. `lf_casefold()` takes `upper`
as `TRUE` or `FALSE` only.

## Base mode (`strict = FALSE`)

What base R's [`toupper()`](https://rdrr.io/r/base/chartr.html),
[`tolower()`](https://rdrr.io/r/base/chartr.html) and
[`casefold()`](https://rdrr.io/r/base/chartr.html) return, for every
input, with the case changed by the fixed mapping: anything that is not
character is turned into text with
[`as.character()`](https://rdrr.io/r/base/character.html) first (a
factor gives its labels, a number its digits, `NULL` an empty character
vector), and the attributes of character input are kept. `lf_fold()`
does the same with case folding.

In both modes text is read as the section "What text is" of
[`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md)
describes and returned as UTF-8; text that fails is an error of class
`localefree_error_invalid_text` (base R also gives an error).

## See also

Other locale-free functions:
[`lf_lt()`](https://humanpred.github.io/localefree/reference/lf_lt.md),
[`lf_min()`](https://humanpred.github.io/localefree/reference/lf_min.md),
[`lf_replacements()`](https://humanpred.github.io/localefree/reference/lf_replacements.md),
[`lf_sort()`](https://humanpred.github.io/localefree/reference/lf_sort.md)

## Examples

``` r
lf_toupper(c("i", "stra\u00dfe", NA))
#> [1] "I"       "STRASSE" NA       
lf_tolower(c("I", "\u0130", "\u03a3\u0391\u03a3"))
#> [1] "i"   "i̇"   "σας"
lf_fold(c("STRASSE", "Stra\u00dfe"))
#> [1] "strasse" "strasse"
lf_toupper(factor(c("iv", "IV", "po")))
#> [1] IV IV PO
#> Levels: IV PO
lf_casefold(1:3, upper = TRUE, strict = FALSE)
#> [1] "1" "2" "3"
```
