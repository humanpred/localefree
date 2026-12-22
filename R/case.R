#' Change the case of text, the same in every locale
#'
#' `lf_toupper()` and `lf_tolower()` change the case of text that is stored or
#' shown, and `lf_casefold()` does either, as [casefold()] does.  `lf_fold()`
#' gives the key under which two spellings that differ only in case are equal,
#' for matching (`lf_fold("STRASSE") == lf_fold("Stra\u00dfe")`); base R has no
#' case folding, so it has no base twin.  Compare folded keys rather than upper-
#' or lower-cased text: case folding is defined for matching, and case mapping
#' is not (`lf_toupper("stra\u00dfe")` is `"STRASSE"`, but
#' `lf_tolower("STRASSE")` is `"strasse"`, not the word with the sharp s).
#'
#' Base R's [toupper()] and [tolower()] follow the session's locale: in a
#' Turkish or Azeri locale `toupper("i")` is the dotted capital I (U+0130) and
#' `tolower("I")` the dotless i (U+0131).  stringi's
#' [stringi::stri_trans_toupper()] and [stringi::stri_trans_tolower()] follow
#' stringi's default locale, which is set from the session's, and so do the
#' locale identifiers `"root"` and `"und"`, which stringi reads as that default.
#' Here the case is changed by Unicode's default full case mapping
#' (SpecialCasing.txt without its language-specific entries) for the POSIX
#' locale `"en_US_POSIX"`, whose language has no case rules of its own, and
#' folded by Unicode's default full case folding (CaseFolding.txt, statuses C
#' and F, without the Turkic entries), which takes no locale at all
#' ([stringi::stri_trans_casefold()]).  `lf_toupper("i")` is always `"I"`, and
#' `lf_tolower("I")` always `"i"`.
#'
#' Beyond ASCII, full mapping can change the number of characters, in both
#' modes:
#'
#' * the sharp s (U+00DF) upper-cases to `"SS"` and folds to `"ss"`, where base
#'   R leaves it;
#' * the dotted capital I (U+0130) lower-cases and folds to `"i"` followed by
#'   the combining dot above (U+0307); the dotless i (U+0131) upper-cases to
#'   `"I"` and folds to itself;
#' * a ligature such as U+FB01 upper-cases to its letters (`"FI"`);
#' * a capital sigma at the end of a word lower-cases to the final sigma
#'   (U+03C2), where base R gives the medial one.
#'
#' @section Strict mode (`strict = TRUE`, the default):
#' `x` must be text or a factor.  Missing values stay missing, and the type,
#' length, names and other attributes of `x` are kept (a [localefree()] vector
#' stays one).  A factor gives a factor whose levels are mapped; levels that
#' map alike merge into the place of the first of them, an ordered factor stays
#' ordered, and an `NA` level (from [addNA()]) stays a level.  Anything else,
#' a number or a logical value included, is an error of class
#' `localefree_error_type`: it has no case.  `lf_casefold()` takes `upper` as
#' `TRUE` or `FALSE` only.
#'
#' @section Base mode (`strict = FALSE`):
#' What base R's [toupper()], [tolower()] and [casefold()] return, for every
#' input, with the case changed by the fixed mapping: anything that is not
#' character is turned into text with [as.character()] first (a factor gives
#' its labels, a number its digits, `NULL` an empty character vector), and the
#' attributes of character input are kept.  `lf_fold()` does the same with
#' case folding.
#'
#' In both modes text is read as the section "What text is" of [lf_sort()]
#' describes and returned as UTF-8; text that fails is an error of class
#' `localefree_error_invalid_text` (base R also gives an error).
#'
#' @param x A character vector, a [localefree()] vector or a factor (anything
#'   [as.character()] takes with `strict = FALSE`).
#' @param upper Whether to change to upper case.
#' @param ... Nothing: an argument here is an error, so that `strict` is given
#'   only by its full name.
#' @inheritParams lf_sort
#' @returns `x` with its text in upper case, lower case or case folded.
#' @family locale-free functions
#' @export
#' @examples
#' lf_toupper(c("i", "stra\u00dfe", NA))
#' lf_tolower(c("I", "\u0130", "\u03a3\u0391\u03a3"))
#' lf_fold(c("STRASSE", "Stra\u00dfe"))
#' lf_toupper(factor(c("iv", "IV", "po")))
#' lf_casefold(1:3, upper = TRUE, strict = FALSE)
lf_toupper <- function(x, ..., strict = TRUE) {
  check_no_dots(list(...), "lf_toupper")
  case_apply(x, case_upper, strict)
}

#' @rdname lf_toupper
#' @export
lf_tolower <- function(x, ..., strict = TRUE) {
  check_no_dots(list(...), "lf_tolower")
  case_apply(x, case_lower, strict)
}

#' @rdname lf_toupper
#' @export
lf_casefold <- function(x, upper = FALSE, ..., strict = TRUE) {
  check_no_dots(list(...), "lf_casefold")
  check_flag(strict, "strict")
  if (strict) {
    check_flag(upper, "upper")
  }
  if (upper) lf_toupper(x, strict = strict) else lf_tolower(x, strict = strict)
}

#' @rdname lf_toupper
#' @export
lf_fold <- function(x, ..., strict = TRUE) {
  check_no_dots(list(...), "lf_fold")
  case_apply(x, case_fold, strict)
}

# The locale is named because stringi's default follows the session's, and
# "root" and "und" resolve to that default too; "en_US_POSIX" does not.
case_upper <- function(text) {
  stringi::stri_trans_toupper(text, locale = "en_US_POSIX")
}

case_lower <- function(text) {
  stringi::stri_trans_tolower(text, locale = "en_US_POSIX")
}

case_fold <- function(text) {
  stringi::stri_trans_casefold(text)
}

# `x` with `f()` applied to its text: in strict mode a factor's levels or a
# character vector's values; in base mode, as base R's toupper() does, the text
# of anything as.character() takes, keeping the attributes of character input.
case_apply <- function(x, f, strict, call = rlang::caller_env()) {
  check_flag(strict, "strict", call = call)
  if (strict) {
    x <- missing_as_text(x)
  }
  if (strict && is.factor(x)) {
    mapped <- case_map_text(levels(x), f, call)
    out <- factor(
      mapped[as.integer(x)],
      levels = unique(mapped),
      ordered = is.ordered(x),
      exclude = if (anyNA(levels(x))) NULL else NA
    )
    names(out) <- names(x)
    return(out)
  }
  if (strict && !is_text(x)) {
    abort_not_text(
      x, "x",
      call = call, extra = c(i = "A factor's levels are mapped; a number or a logical value has no case.")
    )
  }
  if (!is.character(x)) {
    x <- as.character(x)
  }
  out <- case_map_text(x, f, call)
  attributes(out) <- attributes(x)
  out
}

# `f()` of each distinct value of the character vector `x`, NA kept.  stringi's
# case mappers drop one leading U+FEFF, as a byte-order mark, so the run of
# U+FEFF a value starts with is taken off before mapping and put back after.
# U+FEFF is case-ignorable, so taking it off changes no other character's
# mapping.
case_map_text <- function(x, f, call) {
  text <- utf8_text(x, call = call)
  distinct <- unique(text[!is.na(text)])
  lead <- leading_feff(distinct)
  rest <- substring(distinct, lead + 1L)
  paste0(strrep("\ufeff", lead), f(rest))[match(text, distinct)]
}

# The number of U+FEFF each value of the UTF-8 character vector `x` starts with.
leading_feff <- function(x) {
  n <- integer(length(x))
  starts <- which(startsWith(x, "\ufeff"))
  for (i in starts) {
    code <- utf8ToInt(x[[i]])
    n[[i]] <- match(FALSE, code == 0xFEFFL, nomatch = length(code) + 1L) - 1L
  }
  n
}
