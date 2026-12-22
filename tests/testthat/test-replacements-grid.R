# The base-mode contract quantifies over every input type, so it is tested by
# enumeration: every replacement in lf_replacements(), over a table of inputs
# and arguments, against base R under the collation "C", whose order is the
# byte order.  Value, warnings and error message must be identical.  The
# replacements run under a collation that orders text otherwise, where this
# session has one, so that a call that reached the session's collation would
# show.  The intended differences are listed in grid_intended().

grid_inputs <- function() {
  latin1 <- "caf\xe9"
  Encoding(latin1) <- "latin1"
  list(
    chr = c("b", "A", "a"), chrn = c(x = "b", y = "A", z = "a"), chrna = c("b", NA, "a"), emp = c("b", "", "a"),
    chr0 = character(), chrdim = matrix(c("b", "a", "d", "c"), 2L), chrcls = structure(c("b", "a"), class = "foo"),
    chrattr = structure(c("b", "a"), foo = "bar"), mixed = c("z", "\u00e9", "B", "a"), latin1 = c(latin1, "cafe"),
    sharp = c("stra\u00dfe", "STRASSE"),
    fac = factor(c("b", "a", "c")), ord = factor(c("b", "a", "c"), ordered = TRUE), facna = factor(c("b", NA, "a")),
    facun = factor(c("b", "a"), levels = c("a", "b", "z")),
    int = c(3L, 1L, 2L), dbl = c(3, 1, NaN, Inf, NA), lgl = c(TRUE, FALSE, NA), cplx = c(1 + 2i, 3i),
    raw = as.raw(c(3, 1, 2)), nul = NULL, date = as.Date(c("2020-01-02", "2020-01-01")),
    ct = as.POSIXct(c("2020-01-02", "2020-01-01"), tz = "UTC"), dt = as.difftime(c(3, 1), units = "mins"),
    lst = list("b", "a"), df = data.frame(a = c("b", "a")), asis = I("x"), asis2 = I(c("b", "a")),
    nv = numeric_version(c("1.10", "1.2")), one_num = 1.5, inf = c(Inf, -Inf), long = c("b", "a", "c", "d", "e"),
    one = "q", num2 = c(10, 9)
  )
}

# The cases, each a list of the replacement's name, its arguments and a label.
grid_cases <- function() {
  inputs <- grid_inputs()
  one_arg <- c(
    "toupper", "tolower", "casefold", "sort", "rank", "xtfrm", "order", "median", "min", "max", "range", "pmin", "pmax"
  )
  cases <- list()
  for (nm in names(inputs)) {
    x <- unname(inputs[nm])
    for (fun in one_arg) {
      cases[[length(cases) + 1L]] <- list(fun = fun, args = x, label = sprintf("%s(%s)", fun, nm))
    }
    cases[[length(cases) + 1L]] <- list(
      fun = "casefold", args = c(x, upper = TRUE), label = paste0("casefold upper ", nm)
    )
    for (fun in c("median", "min", "max", "range", "pmin", "pmax")) {
      cases[[length(cases) + 1L]] <- list(
        fun = fun, args = c(x, na.rm = TRUE), label = sprintf("%s(%s, na.rm)", fun, nm)
      )
    }
    cases[[length(cases) + 1L]] <- list(fun = "range", args = c(x, finite = TRUE), label = paste0("range finite ", nm))
    for (decreasing in c(TRUE, FALSE)) {
      for (na_last in list(NA, TRUE, FALSE)) {
        args <- c(x, decreasing = decreasing, na.last = na_last)
        label <- sprintf("(%s, decreasing = %s, na.last = %s)", nm, decreasing, na_last)
        cases[[length(cases) + 1L]] <- list(fun = "sort", args = args, label = paste0("sort", label))
        cases[[length(cases) + 1L]] <- list(fun = "order", args = args, label = paste0("order", label))
      }
    }
    for (na_last in list(NA, TRUE, FALSE, "keep")) {
      for (ties in c("average", "first", "last", "random", "max", "min")) {
        cases[[length(cases) + 1L]] <- list(
          fun = "rank", args = c(x, na.last = na_last, ties.method = ties),
          label = sprintf("rank(%s, na.last = %s, ties.method = %s)", nm, na_last, ties)
        )
      }
    }
    for (method in c("auto", "shell", "quick", "radix")) {
      cases[[length(cases) + 1L]] <- list(fun = "sort", args = c(x, method = method), label = paste("sort", nm, method))
    }
    for (method in c("auto", "shell", "radix")) {
      cases[[length(cases) + 1L]] <- list(
        fun = "order", args = c(x, method = method), label = paste("order", nm, method)
      )
    }
    for (extra in list(list(index.return = TRUE), list(index.return = TRUE, method = "radix"), list(partial = 2L),
                       list(decreasing = c(TRUE, FALSE)), list(decreasing = NA), list(na.last = "keep"),
                       list(method = "zz"))) {
      cases[[length(cases) + 1L]] <- list(
        fun = "sort", args = c(x, extra), label = paste("sort", nm, paste(names(extra), extra, collapse = " "))
      )
    }
    for (extra in list(list(na.last = "keep"), list(na.last = c(TRUE, FALSE)), list(decreasing = NA),
                       list(decreasing = c(TRUE, FALSE), method = "radix"), list(decreasing = c(TRUE, FALSE)))) {
      cases[[length(cases) + 1L]] <- list(
        fun = "order", args = c(x, extra), label = paste("order", nm, paste(names(extra), extra, collapse = " "))
      )
    }
  }
  # Sorting text with every combination of its arguments.
  sorts <- list(
    named = c(d = "b", e = "a", f = NA, g = "B", h = "a"), plain = c("b", "a", "B", "a"), na = c("b", NA),
    classed = structure(c("b", "a"), class = "foo", names = c("p", "q"))
  )
  for (nm in names(sorts)) {
    for (decreasing in c(TRUE, FALSE)) {
      for (partial in list(NULL, 2L, c(1L, 2L), 0L, 10L, NA_integer_, 2.7)) {
        for (na_last in list(NA, TRUE, FALSE)) {
          for (method in c("auto", "shell", "quick", "radix")) {
            args <- list(sorts[[nm]], decreasing = decreasing, partial = partial, na.last = na_last, method = method)
            label <- sprintf(
              "sort(%s, decreasing = %s, partial = %s, na.last = %s, method = %s)",
              nm, decreasing, deparse(partial), na_last, method
            )
            cases[[length(cases) + 1L]] <- list(fun = "sort", args = args, label = label)
          }
        }
      }
      for (index in c(TRUE, FALSE)) {
        for (na_last in list(NA, TRUE, FALSE)) {
          args <- list(sorts[[nm]], decreasing = decreasing, index.return = index, na.last = na_last)
          label <- sprintf("sort(%s, decreasing = %s, index.return = %s, na.last = %s)", nm, decreasing, index, na_last)
          cases[[length(cases) + 1L]] <- list(fun = "sort", args = args, label = label)
        }
      }
    }
  }
  # Several keys of order().
  keys <- inputs[c("chr", "chrna", "int", "dbl", "fac", "date", "lgl", "chrn", "long", "num2")]
  for (a in names(keys)) {
    for (b in names(keys)) {
      for (decreasing in list(FALSE, TRUE, c(TRUE, FALSE))) {
        for (method in c("auto", "shell", "radix")) {
          cases[[length(cases) + 1L]] <- list(
            fun = "order", args = list(keys[[a]], keys[[b]], decreasing = decreasing, method = method),
            label = sprintf(
              "order(%s, %s, decreasing = %s, method = %s)", a, b, paste(decreasing, collapse = "/"), method
            )
          )
        }
      }
    }
  }
  # Two arguments.
  pairs <- c(
    "chr", "chrn", "chrna", "emp", "chr0", "chrdim", "chrcls", "mixed", "fac", "ord", "int", "dbl", "lgl", "cplx",
    "raw", "nul", "date", "ct", "dt", "lst", "df", "asis", "nv", "one", "long", "num2", "inf"
  )
  for (a in pairs) {
    for (b in pairs) {
      args <- list(inputs[[a]], inputs[[b]])
      for (fun in c("<", "<=", ">", ">=", "min", "max", "range", "pmin", "pmax")) {
        cases[[length(cases) + 1L]] <- list(fun = fun, args = args, label = sprintf("%s(%s, %s)", fun, a, b))
      }
      for (fun in c("min", "pmax")) {
        cases[[length(cases) + 1L]] <- list(
          fun = fun, args = c(args, na.rm = TRUE), label = sprintf("%s(%s, %s, na.rm)", fun, a, b)
        )
      }
    }
  }
  # Odd arguments.
  odd <- list(
    list("<", list("a")), list(">=", list("a")), list("min", list()), list("range", list()), list("pmin", list()),
    list("pmax", list(na.rm = TRUE)), list("min", list(c("a", NA), na.rm = "yes")),
    list("min", list(c("a", NA), na.rm = NA)), list("min", list(c("a", NA), na.rm = c(TRUE, FALSE))),
    list("min", list(c("b", "B"), na.rm = 1)), list("pmin", list(c("a", NA), c("b", "c"), na.rm = NA)),
    list("order", list()), list("order", list(c("a", "b"), 1:3)), list("order", list(c("b", "a"), method = "quick")),
    list("rank", list(c("b", "a"), ties.method = "zz")), list("rank", list(c("b", "a"), na.last = "zz")),
    list("median", list(c("a", "b", "c", "d"))), list("median", list(c(TRUE, FALSE, TRUE))),
    list("min", list("5", c(10, 9))), list("max", list("5", c(10, 9))), list("max", list(character(), c(10, 9))),
    list("max", list(c(1, NaN), "a")), list("min", list(c(NA, NaN), "a")),
    list("max", list(c(TRUE, NA), "S", na.rm = TRUE)),
    # An argument sort() does not know is base R's unclassed "unused argument".
    list("sort", list(c("b", "a"), foo = 1)), list("sort", list(c(b = "b", a = "a"), foo = 1))
  )
  # Every replacement with its arguments given by position, in base R's order:
  # base R binds them, so the replacement must bind them alike.
  for (nm in c("chr", "chrn", "chrna", "sharp", "num2", "fac", "long")) {
    x <- inputs[[nm]]
    y <- rev(x)
    positional <- list(
      list("toupper", list(x)), list("tolower", list(x)), list("casefold", list(x, TRUE)),
      list("sort", list(x, TRUE)), list("sort", list(x, FALSE, TRUE)), list("sort", list(x, TRUE, FALSE)),
      list("sort", list(x, FALSE, NA, 2L)), list("sort", list(x, FALSE, TRUE, 1L)),
      list("order", list(x, y)), list("rank", list(x, FALSE, "min")), list("rank", list(x, "keep", "first")),
      list("xtfrm", list(x)), list("<", list(x, y)), list(">=", list(y, x)), list("min", list(x, y)),
      list("max", list(x, y)), list("range", list(x, y)), list("pmin", list(x, y)), list("pmax", list(y, x)),
      list("median", list(x, TRUE))
    )
    for (o in positional) {
      label <- sprintf("positional %s(%s, ...%d)", o[[1L]], nm, length(o[[2L]]))
      cases[[length(cases) + 1L]] <- list(fun = o[[1L]], args = o[[2L]], label = label)
    }
  }
  for (o in odd) {
    label <- paste(o[[1L]], paste(deparse(o[[2L]]), collapse = ""))
    cases[[length(cases) + 1L]] <- list(fun = o[[1L]], args = o[[2L]], label = label)
  }
  cases
}

# The base R function a replacement replaces.
grid_base <- function(fun) {
  if (fun == "median") stats::median else get(fun, envir = baseenv())
}

grid_run_base <- function(case) {
  withr::with_seed(1L, outcome(do.call(grid_base(case$fun), case$args)))
}

grid_run_replacement <- function(case, replacements) {
  withr::with_seed(1L, outcome(do.call(replacements[[case$fun]], case$args)))
}

grid_same <- function(i, got, base) {
  identical(got[[i]], base[[i]])
}

grid_intended_at <- function(i, cases, got, base) {
  grid_intended(cases[[i]], got[[i]], base[[i]])
}

grid_show <- function(i, cases, got, base) {
  paste0(
    cases[[i]]$label,
    "\n    got:  ", paste(utils::capture.output(utils::str(got[[i]])), collapse = " "),
    "\n    base: ", paste(utils::capture.output(utils::str(base[[i]])), collapse = " ")
  )
}

# The differences from base R that the package intends or documents:
# * Unicode's full case mapping (base R keeps the sharp s);
# * an object whose own method compares or reduces text with base R's
#   internal function, which follows the collation: a data frame's Ops method
#   and a date's Summary method.
grid_intended <- function(case, got, base) {
  has_text <- any(vapply(case$args, is.character, logical(1L)))
  data_frame <- any(vapply(case$args, is.data.frame, logical(1L)))
  dated_first <- length(case$args) > 0L && inherits(case$args[[1L]], c("Date", "POSIXct"))
  own_method <- (case$fun %in% c("<", "<=", ">", ">=") && data_frame) ||
    (case$fun %in% c("min", "max", "range") && dated_first && has_text)
  if (own_method) {
    return(TRUE)
  }
  upper <- case$fun == "toupper" ||
    (case$fun == "casefold" && (isTRUE(case$args$upper) || isTRUE(unname(case$args)[2L][[1L]])))
  if (upper && grepl("sharp", case$label, fixed = TRUE)) {
    return(identical(got$value, c("STRASSE", "STRASSE")) && identical(base$value[2L], "STRASSE"))
  }
  FALSE
}

# A collation that orders text otherwise than by bytes, or the session's.
grid_collation <- function() {
  for (collation in available_collations()) {
    if (withr::with_collate(collation, !identical(sort(c("b", "B", "a")), c("B", "a", "b")))) {
      return(collation)
    }
  }
  Sys.getlocale("LC_COLLATE")
}

test_that("every replacement returns what base R returns, over a grid of every input type", {
  cases <- grid_cases()
  base <- withr::with_collate("C", lapply(cases, grid_run_base))
  got <- withr::with_collate(grid_collation(), lapply(cases, grid_run_replacement, replacements = lf_replacements()))
  same <- vapply(seq_along(cases), grid_same, logical(1L), got = got, base = base)
  intended <- vapply(which(!same), grid_intended_at, logical(1L), cases = cases, got = got, base = base)
  differ <- which(!same)[!intended]
  shown <- vapply(utils::head(differ, 20L), grid_show, character(1L), cases = cases, got = got, base = base)
  expect(
    length(differ) == 0L,
    paste(c(sprintf("%d of %d cases differ from base R:", length(differ), length(cases)), shown), collapse = "\n")
  )
  # The grid is as large as it is meant to be.  Of the intended differences,
  # the case mapping shows on every machine; the others only where the
  # session has a collation that differs from the byte order (38 in all on
  # Windows).
  expect_identical(length(cases), 12389L)
  labels <- vapply(cases[which(!same)[intended]], getElement, character(1L), name = "label")
  expect_true(all(c(
    "toupper(sharp)", "casefold upper sharp", "positional toupper(sharp, ...1)", "positional casefold(sharp, ...2)"
  ) %in% labels))
  expect_lte(length(labels), 38L)
})
