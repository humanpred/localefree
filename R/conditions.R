# Every error the package raises has the classes `localefree_error_<what>` and
# `localefree_error`, and every warning `localefree_warning_<what>` and
# `localefree_warning`, so that a caller can catch one kind or all of them.

lf_abort <- function(message, class, ..., call = rlang::caller_env()) {
  rlang::abort(
    message,
    class = c(paste0("localefree_error_", class), "localefree_error"),
    ...,
    call = call
  )
}

lf_warn <- function(message, class, ...) {
  rlang::warn(
    message,
    class = c(paste0("localefree_warning_", class), "localefree_warning"),
    ...
  )
}

# A flag argument (`decreasing`, `na.rm`, `strict`): TRUE or FALSE, or an error
# naming it.
check_flag <- function(x, arg, call = rlang::caller_env()) {
  if (!is.logical(x) || length(x) != 1L || is.na(x)) {
    lf_abort(
      sprintf("`%s` must be TRUE or FALSE.", arg),
      class = "argument",
      argument = arg,
      call = call
    )
  }
  invisible(x)
}

# `na.last`: TRUE, FALSE or NA (or "keep" where `keep` is TRUE).
check_na_last <- function(x, keep = FALSE, call = rlang::caller_env()) {
  ok <- (is.logical(x) && length(x) == 1L) || (keep && identical(x, "keep"))
  if (!ok) {
    lf_abort(
      sprintf("`na.last` must be TRUE, FALSE or NA%s.", if (keep) ', or "keep"' else ""),
      class = "argument",
      argument = "na.last",
      call = call
    )
  }
  invisible(x)
}

# One of `choices`, the first when `x` is the whole vector of them (the
# default), or an error naming the argument and the choices.
check_choice <- function(x, choices, arg, call = rlang::caller_env()) {
  if (identical(x, choices)) {
    return(choices[1L])
  }
  if (!is.character(x) || length(x) != 1L || is.na(x) || !(x %in% choices)) {
    lf_abort(
      sprintf("`%s` must be one of %s.", arg, paste0('"', choices, '"', collapse = ", ")),
      class = "argument",
      argument = arg,
      call = call
    )
  }
  x
}

# An error for arguments that only the other mode takes; `args` are labels from
# unexpected_dots(), or names in backticks.
abort_mode_arguments <- function(args, strict, call = rlang::caller_env()) {
  lf_abort(
    c(
      sprintf(
        "%s %s only with `strict = %s`.",
        paste(args, collapse = ", "), if (length(args) == 1L) "is taken" else "are taken",
        if (strict) "FALSE" else "TRUE"
      ),
      i = if (strict) {
        "With `strict = TRUE` (the default) a function takes the arguments its help page lists for that mode."
      } else {
        "With `strict = FALSE` a function takes the arguments of the base R function it replaces."
      }
    ),
    class = "argument",
    argument = args,
    call = call
  )
}

# Labels for the arguments in `dots` (from list(...)) that are not `allowed`:
# a named one by its name in backticks, an unnamed one by its position among
# the arguments `...` took ("unnamed argument 2 of `...`").
unexpected_dots <- function(dots, allowed) {
  names <- names(dots)
  if (is.null(names)) {
    names <- rep("", length(dots))
  }
  labels <- sprintf("unnamed argument %d of `...`", seq_along(dots))
  labels[nzchar(names)] <- paste0("`", names[nzchar(names)], "`")
  unique(labels[!nzchar(names) | !(names %in% allowed)])
}

# An error for arguments a function takes in neither mode.  The functions put
# `...` before `strict` so that `strict` is reached only by its full name, and
# refuse whatever lands in `...`.
check_no_dots <- function(dots, fn, call = rlang::caller_env()) {
  extra <- unexpected_dots(dots, character())
  if (length(extra) > 0L) {
    lf_abort(
      c(
        sprintf("`%s()` takes no further arguments: %s.", fn, paste(extra, collapse = ", ")),
        i = "Give `strict` by its full name, as `strict = FALSE`."
      ),
      class = "argument",
      argument = extra,
      call = call
    )
  }
  invisible(NULL)
}
