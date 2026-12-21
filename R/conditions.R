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

# A flag argument (`decreasing`, `na.rm`): TRUE or FALSE, or an error naming it.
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
