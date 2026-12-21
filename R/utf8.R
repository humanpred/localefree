# Text as UTF-8, and its byte order.
#
# Everything that orders, compares or cases text goes through utf8_text(),
# which is the one place that decides what text is: a string marked Latin-1 or
# in the native encoding is translated to UTF-8 (enc2utf8()), and a string
# marked as bytes, or whose bytes are not valid UTF-8, is refused, because it
# has no characters to order or to case.  The byte order is the order of
# order(method = "radix") on UTF-8 strings: R documents that the radix method
# sorts text "in C-locale order", comparing the bytes with strcmp(), which
# compares them as unsigned values, so the order is that of the code points.

# `x` (a character vector) as plain UTF-8 strings, without attributes; an error
# of class localefree_error_invalid_text when any string is not text.
utf8_text <- function(x, arg = "x", call = rlang::caller_env()) {
  x <- as.vector(x, "character")
  present <- !is.na(x)
  bytes <- present & Encoding(x) == "bytes"
  out <- x
  out[present & !bytes] <- enc2utf8(x[present & !bytes])
  bad <- which(bytes | (present & !validUTF8(out)))
  if (length(bad) > 0L) {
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
  out
}

# The distinct values of `x` (plain UTF-8 strings) other than NA, in byte order.
byte_levels <- function(x) {
  distinct <- unique(x[!is.na(x)])
  distinct[order(distinct, method = "radix")]
}

# The position of each value of `x` in `levels` (from byte_levels()): a dense
# rank in byte order, NA for NA.
byte_rank <- function(x, levels) {
  match(x, levels)
}

# Whether `x` is text for the explicit functions: a character vector, the
# localefree class included (it is one underneath).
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
  sprintf("a %s vector", typeof(x))
}
