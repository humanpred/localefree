test_that("lf_replacements() names each replacement by the base R function it replaces", {
  all <- lf_replacements()
  expect_identical(
    names(all),
    c(
      "toupper", "tolower", "casefold", "sort", "order", "rank", "xtfrm", "<", "<=", ">", ">=",
      "min", "max", "range", "pmin", "pmax", "median"
    )
  )
  # Each is an ordinary function of the package, the base-mode form.
  expect_identical(all$sort, base_sort)
  expect_identical(all[["<"]], base_lt)
  expect_identical(all$median, base_median)
  for (name in names(all)) {
    expect_identical(environment(all[[name]]), asNamespace("localefree"), info = name)
  }
  # Every replacement takes the arguments of the function it replaces.
  for (name in setdiff(names(all), c("median", "sort", "range"))) {
    base_fun <- get(name, envir = baseenv())
    base_formals <- if (is.primitive(base_fun)) formals(args(base_fun)) else formals(base_fun)
    expect_identical(names(formals(all[[name]])), names(base_formals), info = name)
  }
  expect_identical(names(formals(all$median)), names(formals(stats::median)))
  expect_identical(names(formals(all$sort)), names(formals(sort)))
  expect_identical(names(formals(all$range)), names(formals(range.default)))
})

test_that("lf_replacements() returns the named subset", {
  expect_identical(lf_replacements(c("<", "max")), list(`<` = base_lt, max = base_max))
  expect_identical(lf_replacements(character()), structure(list(), names = character()))
  expect_identical(lf_replacements("toupper"), list(toupper = base_toupper))
})

test_that("lf_replacements() refuses names it does not replace", {
  err <- expect_error(lf_replacements(c("sort", "paste")), class = "localefree_error_argument")
  expect_identical(err$unknown, "paste")
  expect_error(lf_replacements(c("sort", "sort")), class = "localefree_error_argument")
  expect_error(lf_replacements(NA_character_), class = "localefree_error_argument")
  expect_error(lf_replacements(1), class = "localefree_error_argument")
})

test_that("code evaluated with the replacements bound does not follow the collation", {
  env <- list2env(lf_replacements(), parent = baseenv())
  code <- quote(c(sort(c("b", "B", "a"))[1L], max(c("b", "B")), toupper("i"), "B" < "a"))
  for (collation in available_collations()) {
    withr::with_collate(collation, {
      expect_identical(eval(code, env), c("B", "b", "I", "TRUE"), info = collation)
    })
  }
})
