test_that("pknca_rd_exclude_rule writes the registered descriptions as roxygen2 tags", {
  expect_equal(
    pknca_rd_exclude_rule("exclude_nca_span.ratio"),
    c(
      paste(
        "@describeIn exclude_nca Exclude based on the half-life span ratio. ",
        "Requires `span.ratio` in the results; [exclude()] warns",
        "(`pknca_warning_exclude_parameter_missing`) when it is absent."
      ),
      paste(
        "@param min.span.ratio The minimum acceptable span ratio; if not",
        'provided, uses the "min.span.ratio" option recorded by pk.nca(), or',
        'PKNCA.options("min.span.ratio") when the rule is created.'
      )
    )
  )
  # A rule without arguments has only its description
  expect_equal(
    pknca_rd_exclude_rule("exclude_nca_tmax_0"),
    paste(
      "@describeIn exclude_nca Exclude based on a Tmax of 0 or less (unlike",
      "exclude_nca_tmax_early() with its default of 0, which excludes only a",
      "Tmax below 0).  Requires `tmax` in the results; [exclude()] warns",
      "(`pknca_warning_exclude_parameter_missing`) when it is absent."
    )
  )
  # A multi-parameter rule lists all of its parameters
  expect_equal(
    pknca_rd_exclude_rule("exclude_nca_max.aucinf.pext")[1],
    paste(
      "@describeIn exclude_nca Exclude based on the percent of AUC",
      "extrapolated to infinity (observed and predicted, plain and IV bolus). ",
      "Requires `aucpext.inf.obs`, `aucpext.inf.pred`, `aucivpext.inf.obs`, or",
      "`aucivpext.inf.pred` in the results; [exclude()] warns",
      "(`pknca_warning_exclude_parameter_missing`) when the matching parameter",
      "is absent."
    )
  )
  # Two-parameter phrasing uses "or" without an Oxford comma
  expect_equal(
    pknca_rd_exclude_rule_param_sentence(c("a", "b")),
    paste(
      "Requires `a` or `b` in the results; [exclude()] warns",
      "(`pknca_warning_exclude_parameter_missing`) when the matching parameter",
      "is absent."
    )
  )
  # A rule with its own page has its description as the title and details tag
  by_param <- pknca_rd_exclude_rule("exclude_nca_by_param", describe_in = NULL)
  expect_equal(by_param[1], "@title Exclude based on NCA parameter thresholds")
  expect_equal(
    by_param[2],
    paste(
      "@details Requires `parameter` in the results; [exclude()] warns",
      "(`pknca_warning_exclude_parameter_missing`) when it is absent."
    )
  )
  expect_equal(
    by_param[-c(1, 2)],
    paste("@param", c("parameter", "min_thr", "max_thr", "affected_parameters"), pknca_exclude_rules()$arguments[[1]]$description)
  )
  expect_error(pknca_rd_exclude_rule("exclude_nca_not_a_rule"), class = "pknca_error_rule_not_registered")
})

test_that("pknca_rd_impute_method writes the registered description and details", {
  # A method without details has only its description
  expect_equal(
    pknca_rd_impute_method("PKNCA_impute_method_end_conc_drop"),
    paste(
      "@describeIn PKNCA_impute_method",
      "Drop a concentration measured exactly at the end of the interval, if one is present (usually used with multiple-dose data when a point at the interval boundary belongs to the next dose, e.g. an imputed C0)"
    )
  )
  expect_equal(
    pknca_rd_impute_method("PKNCA_impute_method_start_cmin"),
    paste(
      "@describeIn PKNCA_impute_method",
      "Add a new concentration of the minimum during the interval at the start time (usually used with multiple-dose data).",
      "In `pk.nca()` with the `conc.na` option `\"drop\"` (the default), a row at the start time with a missing concentration is not a measurement:  it is dropped, with its other per-observation values, before this method runs, so the result is the one for the data without that row.  In a profile of urine or feces collections (one with any volume that is not missing; one row is enough), the row stays:  the amount in that collection is unknown, not absent.  This is decided for each profile, so a profile whose volumes are all missing follows the first rule.  With a numeric `conc.na`, that number is the missing concentration and the row stays.  A direct call of this method sees the row as it is given."
    )
  )
  expect_equal(
    pknca_rd_impute_method("PKNCA_impute_method_start_predose"),
    paste(
      "@describeIn PKNCA_impute_method",
      "Shift a predose concentration to become the time zero concentration (only if a time zero concentration does not exist).",
      "The most recent predose sample with a measured concentration is shifted; samples with a missing concentration are skipped.",
      "In `pk.nca()` with the `conc.na` option `\"drop\"` (the default), a row at the start time with a missing concentration is not a measurement:  it is dropped, with its other per-observation values, before this method runs, so the result is the one for the data without that row.  In a profile of urine or feces collections (one with any volume that is not missing; one row is enough), the row stays:  the amount in that collection is unknown, not absent.  This is decided for each profile, so a profile whose volumes are all missing follows the first rule.  With a numeric `conc.na`, that number is the missing concentration and the row stays.  A direct call of this method sees the row as it is given."
    )
  )
  expect_error(
    pknca_rd_impute_method("PKNCA_impute_method_not_a_method"),
    class = "pknca_error_impute_method_not_registered"
  )
})

test_that("the registry tables are markdown tables with one row per entry", {
  expect_equal(
    pknca_rd_table_section(title = "Things", data = data.frame(A = c("a1", "a2"), B = c("b1", "b2"))),
    c("@section Things:", "", "| A | B |", "| --- | --- |", "| a1 | b1 |", "| a2 | b2 |")
  )
  rules_table <- pknca_rd_exclude_rules_table()
  rules <- pknca_exclude_rules()
  expect_equal(rules_table[1:4], c("@section Rules:", "", "| Rule | Description | PKNCA.options() used |", "| --- | --- | --- |"))
  expect_length(rules_table, 4 + nrow(rules))
  expect_equal(
    rules_table[startsWith(rules_table, "| [exclude_nca_span.ratio()]")],
    "| [exclude_nca_span.ratio()] | Exclude based on the half-life span ratio | `min.span.ratio` |"
  )
  # A rule with no options used, and a rule that needs its arguments
  expect_true("| [exclude_nca_tmax_0()] | Exclude based on a Tmax of 0 or less (unlike exclude_nca_tmax_early() with its default of 0, which excludes only a Tmax below 0) | (none) |" %in% rules_table)
  expect_true(any(startsWith(rules_table, "| [exclude_nca_by_param()] | Exclude based on NCA parameter thresholds | (set by its arguments) |")))
  methods_table <- pknca_rd_impute_methods_table()
  expect_equal(methods_table[1:4], c("@section Methods:", "", "| Method | Description |", "| --- | --- |"))
  expect_length(methods_table, 4 + nrow(pknca_impute_methods()))
  expect_true(
    paste(
      '| `"start_cmin"` |',
      "Add a new concentration of the minimum during the interval at the start time (usually used with multiple-dose data). |"
    ) %in% methods_table
  )
})

# The roxygen2 documentation of each registered exclusion rule and imputation
# method is generated from its registration by an `@eval` line in the
# function's own documentation block.  The test runs when the package source
# is available, either from a source-tree test run (as with devtools) or via
# PKNCA_SOURCE_DIR (as in the coverage workflow), and skips otherwise.
test_that("every registered rule and method is documented by an @eval line in its own block", {
  r_dir <- file.path(skip_if_no_package_source(), "R")
  expect_true(file.exists(file.path(r_dir, "registry_docs.R")))
  documented <- character()
  for (current_file in list.files(r_dir, pattern = "\\.R$", full.names = TRUE)) {
    current_lines <- readLines(current_file, warn = FALSE)
    eval_lines <- grep(pattern = "^#' @eval pknca_rd_(exclude_rule|impute_method)\\(\"", x = current_lines)
    for (idx in eval_lines) {
      current_name <- sub(pattern = "^[^\"]*\"([^\"]+)\".*$", replacement = "\\1", x = current_lines[idx])
      # The first line after the documentation block defines the function
      after_block <- current_lines[-seq_len(idx)]
      definition <- after_block[!startsWith(after_block, "#'") & nzchar(trimws(after_block))][1]
      expect_true(startsWith(definition, paste(current_name, "<- function(")), info = current_name)
      documented <- c(documented, current_name)
    }
  }
  expect_equal(
    sort(documented[startsWith(documented, "exclude_nca_")]),
    sort(pknca_exclude_rules()$rule)
  )
  expect_equal(
    sort(documented[startsWith(documented, "PKNCA_impute_method_")]),
    sort(pknca_impute_methods()$fun)
  )
  # Each is documented once
  expect_false(anyDuplicated(documented) > 0)
})

# Reading the installed help, which devtools::load_all() does not provide, so
# the test below runs under R CMD check.

# The text of an Rd element, without its markup and with white space collapsed
rd_text <- function(x) {
  raw <-
    if (identical(attr(x, "Rd_tag"), "COMMENT")) {
      ""
    } else if (is.list(x)) {
      paste(vapply(X = x, FUN = rd_text, FUN.VALUE = ""), collapse = "")
    } else {
      paste(x, collapse = "")
    }
  normalize_space(raw)
}

normalize_space <- function(x) {
  trimws(gsub(pattern = "\\s+", replacement = " ", x = x))
}

rd_tagged <- function(x, tag) {
  x[vapply(X = x, FUN = function(el) identical(attr(el, "Rd_tag"), tag), FUN.VALUE = TRUE)]
}

# The section of an Rd page with the given title
rd_section <- function(page, title) {
  for (section in rd_tagged(page, "\\section")) {
    if (identical(rd_text(section[[1]]), title)) {
      return(section[[2]])
    }
  }
  NULL
}

# The "Functions" section items of an Rd page (from @describeIn), named by
# function
rd_function_descriptions <- function(page) {
  ret <- character()
  for (itemize in rd_tagged(rd_section(page, "Functions"), "\\itemize")) {
    is_item <- vapply(X = itemize, FUN = function(el) identical(attr(el, "Rd_tag"), "\\item"), FUN.VALUE = TRUE)
    item_id <- cumsum(is_item)
    for (current_id in unique(item_id[item_id > 0])) {
      item_text <- rd_text(itemize[item_id == current_id & !is_item])
      ret[sub("\\(\\):.*$", "", item_text)] <- sub("^[^:]*:\\s*", "", item_text)
    }
  }
  ret
}

# The arguments of an Rd page, named by argument
rd_arguments <- function(page) {
  ret <- character()
  for (arguments in rd_tagged(page, "\\arguments")) {
    for (item in rd_tagged(arguments, "\\item")) {
      ret[rd_text(item[[1]])] <- rd_text(item[[2]])
    }
  }
  ret
}

pknca_rd_exclude_rule_first_tag <- function(rule) {
  pknca_rd_exclude_rule(rule)[1]
}

test_that("the installed help has the registered descriptions as they are written", {
  skip_if(
    dir.exists(file.path(getNamespaceInfo("PKNCA", "path"), "man")),
    "The installed help is needed (run under R CMD check, not devtools::load_all())"
  )
  rd <- tools::Rd_db(package = "PKNCA", lib.loc = dirname(getNamespaceInfo("PKNCA", "path")))

  # Exclusion rules:  the descriptions (with the parameter requirement
  # sentence), the argument descriptions, and the table
  rules <- pknca_exclude_rules()
  exclude_nca_rules <- setdiff(rules$rule, "exclude_nca_by_param")
  expected_rule_desc <-
    gsub(
      pattern = "[][`[:space:]]", replacement = "",
      x = sub(
        pattern = "^@describeIn exclude_nca ", replacement = "",
        x = vapply(
          X = exclude_nca_rules,
          FUN = pknca_rd_exclude_rule_first_tag,
          FUN.VALUE = ""
        )
      )
    )
  documented_nca <- rd_function_descriptions(rd[["exclude_nca.Rd"]])
  expect_equal(
    gsub(pattern = "[[:space:]]", replacement = "", x = documented_nca[exclude_nca_rules]),
    stats::setNames(expected_rule_desc, exclude_nca_rules)
  )
  expect_equal(
    rd_text(rd_tagged(rd[["exclude_nca_by_param.Rd"]], "\\title")),
    rules$description[rules$rule == "exclude_nca_by_param"]
  )
  expect_equal(
    gsub(
      pattern = "[[:space:]]", replacement = "",
      x = rd_text(rd_tagged(rd[["exclude_nca_by_param.Rd"]], "\\details"))
    ),
    gsub(
      pattern = "[][`[:space:]]", replacement = "",
      x = sub(
        pattern = "^@details ", replacement = "",
        x = pknca_rd_exclude_rule("exclude_nca_by_param", describe_in = NULL)[2]
      )
    )
  )
  documented_arguments <- c(rd_arguments(rd[["exclude_nca.Rd"]]), rd_arguments(rd[["exclude_nca_by_param.Rd"]]))
  registered_arguments <- do.call(rbind, rules$arguments)
  expect_equal(
    documented_arguments[registered_arguments$argument],
    stats::setNames(registered_arguments$description, registered_arguments$argument)
  )
  rules_section <- rd_text(rd_section(rd[["pknca_exclude_rules.Rd"]], "Rules"))
  for (current_description in rules$description) {
    expect_true(grepl(pattern = current_description, x = rules_section, fixed = TRUE), info = current_description)
  }

  # Imputation methods:  the text the registration generates (description,
  # details, and any sentence from the registration's flags), and the table.
  # The details' only markup is code, which the installed Rd keeps without the
  # spaces around it, so these are compared without markup or white space.
  methods <- pknca_impute_methods()
  expected_methods <-
    gsub(
      pattern = "[`[:space:]]", replacement = "",
      x = sub(
        pattern = "^@describeIn PKNCA_impute_method ", replacement = "",
        x = vapply(X = methods$fun, FUN = pknca_rd_impute_method, FUN.VALUE = "")
      )
    )
  documented_methods <- rd_function_descriptions(rd[["PKNCA_impute_method.Rd"]])
  expect_equal(
    gsub(pattern = "[[:space:]]", replacement = "", x = documented_methods[methods$fun]),
    expected_methods
  )
  methods_section <- rd_text(rd_section(rd[["pknca_impute_methods.Rd"]], "Methods"))
  for (current_description in methods$description) {
    expect_true(grepl(pattern = current_description, x = methods_section, fixed = TRUE), info = current_description)
  }
})
