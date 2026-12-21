#' Change the case of text, the same in every locale
#'
#' `text_upper()` and `text_lower()` change the case of text that is stored or
#' shown; `text_fold()` gives the key under which two spellings that differ
#' only in case are equal, for matching (`text_fold("STRASSE") ==
#' text_fold("Stra\u00dfe")`).  Compare folded keys rather than upper- or
#' lower-cased text: case folding is defined for matching, and case mapping
#' is not (`text_upper("stra\u00dfe")` is `"STRASSE"`, but
#' `text_lower("STRASSE")` is `"strasse"`, not the word with the sharp s).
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
#' ([stringi::stri_trans_casefold()]).  `text_upper("i")` is always `"I"`, and
#' `text_lower("I")` always `"i"`.
#'
#' Beyond ASCII, full mapping can change the number of characters:
#'
#' * the sharp s (U+00DF) upper-cases to `"SS"` and folds to `"ss"`;
#' * the dotted capital I (U+0130) lower-cases and folds to `"i"` followed by
#'   the combining dot above (U+0307); the dotless i (U+0131) upper-cases to
#'   `"I"` and folds to itself;
#' * a ligature such as U+FB01 upper-cases to its letters (`"FI"`);
#' * a capital sigma at the end of a word lower-cases to the final sigma
#'   (U+03C2), where base R gives the medial one.
#'
#' Missing values stay missing, and the type, length, names and other
#' attributes of `x` are kept (a [localefree()] vector stays one).  A factor
#' gives a factor whose levels are mapped; levels that map alike merge into
#' the place of the first of them, an ordered factor stays ordered, and an
#' `NA` level (from [addNA()]) stays a level.  Anything else, a number or a
#' logical value included, is an error of class `localefree_error_type`: it has
#' no case (use [lf_toupper()] for base R's conversion to text first).  Text
#' marked Latin-1, or in the native encoding, is read as the characters it
#' holds and returned as UTF-8; text that is not valid UTF-8, or is marked as
#' bytes, is an error of class `localefree_error_invalid_text`.
#'
#' @param x A character vector, a [localefree()] vector or a factor.
#' @returns `x` with its text in upper case, lower case or case folded.
#' @family explicit functions
#' @export
#' @examples
#' text_upper(c("i", "stra\u00dfe", NA))
#' text_lower(c("I", "\u0130", "\u03a3\u0391\u03a3"))
#' text_fold(c("STRASSE", "Stra\u00dfe"))
#' text_upper(factor(c("iv", "IV", "po")))
text_upper <- function(x) {
  case_map(x, case_upper)
}

#' @rdname text_upper
#' @export
text_lower <- function(x) {
  case_map(x, case_lower)
}

#' @rdname text_upper
#' @export
text_fold <- function(x) {
  case_map(x, case_fold)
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

# `x` with `f()` applied to its text: a factor's levels, merging the levels
# that map alike into the first, or a character vector's values, keeping its
# attributes.
case_map <- function(x, f, call = rlang::caller_env()) {
  if (is.factor(x)) {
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
  if (!is_text(x)) {
    abort_not_text(
      x, "x",
      call = call, extra = c(i = "A factor's levels are mapped; a number or a logical value has no case.")
    )
  }
  out <- case_map_text(x, f, call)
  attributes(out) <- attributes(x)
  out
}

# `f()` of each distinct value of the character vector `x`, NA kept.
case_map_text <- function(x, f, call) {
  text <- utf8_text(x, call = call)
  distinct <- unique(text[!is.na(text)])
  f(distinct)[match(text, distinct)]
}
