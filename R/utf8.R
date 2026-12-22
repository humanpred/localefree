# Text as UTF-8, and its byte order: the core every function of the package
# shares, in both modes.
#
# utf8_text() is the one place that decides what text is (see the section
# "What text is" of ?lf_sort).  The byte order is the order vctrs::vec_rank()
# gives UTF-8 strings, which vctrs documents as the C-locale order (comparing
# the bytes as unsigned values, so the order of the code points), and the
# order base R's order(method = "radix") gives them.

# `x` (a character vector, or anything as.vector() turns into one) as plain
# UTF-8 strings, without attributes; an error of class
# localefree_error_invalid_text when any string is not text.
#
# Every string is judged by its own bytes before it is translated: enc2utf8()
# turns bytes that are not valid in the native encoding into escapes such as
# "<81>", which are valid UTF-8, so a check after translating alone would
# pass them.  validUTF8() is TRUE for NA.
utf8_text <- function(x, arg = "x", call = rlang::caller_env()) {
  x <- as.vector(x, "character")
  encoding <- Encoding(x)
  # The common case, all text UTF-8 already, costs one validUTF8() pass.
  if (isTRUE(l10n_info()[["UTF-8"]]) && all(encoding == "unknown" | encoding == "UTF-8")) {
    valid <- validUTF8(x)
    if (!all(valid)) {
      abort_invalid_text(which(!valid), arg, call)
    }
    return(x)
  }
  out <- x
  bad <- encoding == "bytes"
  unmarked <- encoding == "unknown" & !is.na(x)
  # UTF-8 already: marked so, or unmarked in a UTF-8 session.
  as_is <- encoding == "UTF-8" | (unmarked & isTRUE(l10n_info()[["UTF-8"]]))
  bad[as_is] <- !validUTF8(x[as_is])
  # Latin-1: every byte is a character, so the translation cannot fail.
  latin1 <- encoding == "latin1"
  out[latin1] <- enc2utf8(x[latin1])
  # Unmarked in a session whose native encoding is not UTF-8: in a C or POSIX
  # session the native encoding is ASCII, so any other byte is refused; in any
  # other, the text must be valid in it, as iconv() judges it.
  native <- unmarked & !as_is
  if (Sys.getlocale("LC_CTYPE") %in% c("C", "POSIX")) {
    # The ASCII test comes first: some iconv() builds stop with an error on a
    # lone byte above 0x7F instead of returning NA.
    bad[native] <- grepl("[\\x80-\\xff]", x[native], perl = TRUE, useBytes = TRUE)
    native <- native & !bad
  }
  if (any(native)) {
    converted <- native_to_utf8(x[native])
    bad[native] <- is.na(converted) | !validUTF8(converted)
    out[native] <- converted
  }
  if (any(bad)) {
    abort_invalid_text(which(bad), arg, call)
  }
  out
}

# Unmarked strings in the native encoding translated to UTF-8 by iconv(), NA
# for a string iconv() cannot translate, also where it stops with an error.
native_to_utf8 <- function(x) {
  converted <- try(iconv(x, "", "UTF-8"), silent = TRUE)
  if (inherits(converted, "try-error")) {
    converted <- vapply(x, native_to_utf8_one, character(1L), USE.NAMES = FALSE)
  }
  converted
}

native_to_utf8_one <- function(string) {
  tryCatch(iconv(string, "", "UTF-8"), error = na_text)
}

na_text <- function(error) {
  NA_character_
}

abort_invalid_text <- function(bad, arg, call) {
  shown <- paste(utils::head(bad, 5L), collapse = ", ")
  lf_abort(
    c(
      sprintf("`%s` holds strings that are not valid UTF-8, or are marked as bytes.", arg),
      i = sprintf(
        "At %s %s%s.", if (length(bad) == 1L) "position" else "positions", shown,
        if (length(bad) > 5L) " and more" else ""
      ),
      i = "Text has an order and a case only as characters; convert it with `iconv()` first."
    ),
    class = "invalid_text",
    argument = arg,
    positions = bad,
    call = call
  )
}

# The dense rank of each string of `x` (plain UTF-8 strings) in byte order, NA
# for NA.
byte_rank <- function(x) {
  vctrs::vec_rank(x, ties = "dense", incomplete = "na")
}

# The distinct strings of `x` other than NA in byte order, from their ranks.
byte_levels <- function(x, ranks = byte_rank(x)) {
  present <- !is.na(ranks)
  levels <- character(if (any(present)) max(ranks[present]) else 0L)
  levels[ranks[present]] <- x[present]
  levels
}

# The integer key of the text `x` in byte order: a dense rank, NA for NA,
# without names.  Equal strings have equal keys, and keys compare as the text
# does by its bytes; the keys of two calls are not comparable.
byte_key <- function(x, arg = "x", call = rlang::caller_env()) {
  byte_rank(utf8_text(x, arg = arg, call = call))
}

# The values of the vectors in `values` (text, or anything as.vector() turns
# into text) as their ranks in the byte order of all of them together, each an
# integer vector with the attributes of the vector it replaces (but its class,
# unless `keep_class` is TRUE): comparing the ranks is comparing the text.
# With `levels`, also the text of each rank, to map ranks back to text.  The
# loops are plain loops because this runs for every comparison, however short.
joint_ranks <- function(values, args, keep_class = FALSE, levels = FALSE, call = rlang::caller_env()) {
  n <- length(values)
  text <- vector("list", n)
  for (i in seq_len(n)) {
    text[[i]] <- utf8_text(values[[i]], arg = args[[i]], call = call)
  }
  all <- as.character(unlist(text, use.names = FALSE))
  ranks <- byte_rank(all)
  pieces <- vector("list", n)
  start <- 0L
  for (i in seq_len(n)) {
    size <- length(text[[i]])
    if (!is.null(values[[i]])) {
      piece <- ranks[start + seq_len(size)]
      if (keep_class) {
        attributes(piece) <- attributes(values[[i]])
      } else {
        piece <- carry_attributes(piece, values[[i]])
      }
      pieces[[i]] <- piece
    }
    start <- start + size
  }
  list(ranks = pieces, levels = if (levels) byte_levels(all, ranks))
}

# `value` with the attributes of `from`, but its class.
carry_attributes <- function(value, from) {
  kept <- attributes(from)
  if (is.null(kept)) {
    return(value)
  }
  kept$class <- NULL
  attributes(value) <- kept
  value
}

# The text of the ranks `ranks` (from joint_ranks()), with their attributes.
text_from_ranks <- function(ranks, levels) {
  text <- levels[as.vector(ranks)]
  attributes(text) <- attributes(ranks)
  text
}

# A logical vector of nothing but NA (a bare `NA` most often, R's untyped
# missing value) as missing text with the same attributes, as `==` on text
# already reads it; anything else as it is.  Every strict entry that takes
# text passes its text through this.
missing_as_text <- function(x) {
  if (!is.logical(x) || is.object(x) || !all(is.na(x))) {
    return(x)
  }
  out <- rep(NA_character_, length(x))
  attributes(out) <- attributes(x)
  out
}

# Whether `x` is text for the strict mode: a character vector, the localefree
# class included (it is one underneath).
is_text <- function(x) {
  is.character(x)
}

# An error for an argument that should be text and is not.
abort_not_text <- function(x, arg, call = rlang::caller_env(), extra = character()) {
  lf_abort(
    c(sprintf("`%s` must be a character vector, not %s.", arg, describe_type(x)), extra),
    class = "type",
    argument = arg,
    call = call
  )
}

describe_type <- function(x) {
  if (is.null(x)) {
    return("NULL")
  }
  if (is.object(x)) {
    return(sprintf("an object of class <%s>", paste(class(x), collapse = "/")))
  }
  type <- typeof(x)
  if (type == "list") {
    return("a list")
  }
  sprintf("%s %s vector", if (grepl("^[aeiou]", type)) "an" else "a", type)
}

# Whether `x` is an object with an S3 method for any of `generics`, or an S4
# object, whose own methods base R would call.
has_method <- function(x, generics) {
  if (!is.object(x)) {
    return(FALSE)
  }
  if (isS4(x)) {
    return(TRUE)
  }
  for (generic in generics) {
    for (cls in class(x)) {
      if (!is.null(utils::getS3method(generic, cls, optional = TRUE, envir = globalenv()))) {
        return(TRUE)
      }
    }
  }
  FALSE
}
