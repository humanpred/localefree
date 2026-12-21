# Text as UTF-8, and its byte order: the core every function of the package
# shares, in both modes.
#
# utf8_text() is the one place that decides what text is: a string marked
# Latin-1 or in the native encoding is translated to UTF-8 (enc2utf8()), and a
# string marked as bytes, or whose bytes are not valid UTF-8, is refused,
# because it has no characters to order or to case.  The byte order is the
# order of order(method = "radix") on UTF-8 strings: R documents that the radix
# method sorts text "in C-locale order", comparing the bytes with strcmp(),
# which compares them as unsigned values, so the order is that of the code
# points.

# `x` (a character vector, or anything as.vector() turns into one) as plain
# UTF-8 strings, without attributes; an error of class
# localefree_error_invalid_text when any string is not text.
utf8_text <- function(x, arg = "x", call = rlang::caller_env()) {
  x <- as.vector(x, "character")
  bytes <- Encoding(x) == "bytes"
  if (any(bytes)) {
    out <- x
    out[!bytes] <- enc2utf8(x[!bytes])
  } else {
    out <- enc2utf8(x)
  }
  # validUTF8() is TRUE for NA.
  bad <- bytes | !validUTF8(out)
  if (any(bad)) {
    abort_invalid_text(which(bad), arg, call)
  }
  out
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

# The distinct values of `x` (plain UTF-8 strings) other than NA, in byte order.
byte_levels <- function(x) {
  distinct <- unique(x[!is.na(x)])
  if (length(distinct) < 2L) {
    return(distinct)
  }
  distinct[order(distinct, method = "radix")]
}

# The position of each value of `x` in `levels` (from byte_levels()): a dense
# rank in byte order, NA for NA.
byte_rank <- function(x, levels) {
  match(x, levels)
}

# The integer key of the text `x` in byte order: a dense rank, NA for NA,
# without names.  Equal strings have equal keys, and keys compare as the text
# does by its bytes; the keys of two calls are not comparable.
byte_key <- function(x, arg = "x", call = rlang::caller_env()) {
  text <- utf8_text(x, arg = arg, call = call)
  byte_rank(text, byte_levels(text))
}

# The values of the vectors in `values` (text, or anything as.vector() turns
# into text) as their ranks in the byte order of all of them together, each an
# integer vector with the attributes of the vector it replaces (but its class,
# unless `keep_class` is TRUE): comparing the ranks is comparing the text.
# `levels` maps a rank back to its text.
joint_ranks <- function(values, args, keep_class = FALSE, call = rlang::caller_env()) {
  text <- lapply(seq_along(values), joint_text, values = values, args = args, call = call)
  levels <- byte_levels(unlist(text, use.names = FALSE))
  ranks <- lapply(
    seq_along(values), joint_rank_one,
    values = values, text = text, levels = levels, keep_class = keep_class
  )
  list(ranks = ranks, levels = levels)
}

joint_text <- function(i, values, args, call) {
  utf8_text(values[[i]], arg = args[[i]], call = call)
}

joint_rank_one <- function(i, values, text, levels, keep_class) {
  if (is.null(values[[i]])) {
    return(NULL)
  }
  rank <- byte_rank(text[[i]], levels)
  if (keep_class) {
    attributes(rank) <- attributes(values[[i]])
    return(rank)
  }
  carry_attributes(rank, values[[i]])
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
