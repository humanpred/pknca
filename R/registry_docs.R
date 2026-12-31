#' Documentation for an exclusion rule, from its registration
#'
#' Used with roxygen2's `@eval` in the rule's documentation block, so that the
#' registration (see `pknca_register_exclude_rule()`) is the only place the
#' description and the argument descriptions are written.
#'
#' @param rule The rule (factory) name
#' @param describe_in The documentation page that the rule is described in
#'   (with `@describeIn`), or `NULL` when the rule has its own page (and the
#'   description is the title)
#' @returns A character vector of roxygen2 tags
#' @keywords Internal
#' @noRd
# One-sentence note on the parameter(s) an exclusion rule reads from results
pknca_rd_exclude_rule_param_sentence <- function(parameters) {
  if (length(parameters) == 0L) {
    paste(
      "Requires `parameter` in the results; [exclude()] warns",
      "(`pknca_warning_exclude_parameter_missing`) when it was not calculated."
    )
  } else if (length(parameters) == 1L) {
    sprintf(
      paste(
        "Requires `%s` in the results; [exclude()] warns",
        "(`pknca_warning_exclude_parameter_missing`) when it was not",
        "calculated."
      ),
      parameters
    )
  } else {
    n <- length(parameters)
    listed <- paste0("`", parameters, "`")
    joined <-
      if (n == 2L) {
        paste(listed, collapse = " or ")
      } else {
        paste0(paste(listed[-n], collapse = ", "), ", or ", listed[n])
      }
    sprintf(
      paste(
        "Requires %s in the results; [exclude()] warns",
        "(`pknca_warning_exclude_parameter_missing`) when the matching",
        "parameter was not calculated."
      ),
      joined
    )
  }
}

pknca_rd_exclude_rule <- function(rule, describe_in = "exclude_nca") {
  registered <- get("exclude_rules", envir = .PKNCAEnv)[[rule]]
  if (is.null(registered)) {
    rlang::abort(
      paste("The exclusion rule is not registered:", rule),
      class = "pknca_error_rule_not_registered"
    )
  }
  param_sentence <- pknca_rd_exclude_rule_param_sentence(registered$parameters)
  param_tags <- paste(
    "@param",
    names(registered$arguments),
    registered$arguments,
    recycle0 = TRUE
  )
  if (is.null(describe_in)) {
    c(
      paste("@title", registered$description),
      paste("@details", param_sentence),
      param_tags
    )
  } else {
    c(
      paste0(
        "@describeIn ",
        describe_in,
        " ",
        registered$description,
        ".  ",
        param_sentence
      ),
      param_tags
    )
  }
}

#' Documentation for an imputation method, from its registration
#'
#' Used with roxygen2's `@eval` in the method's documentation block, so that
#' the registration (see `pknca_register_impute_method()`) is the only place
#' the description is written.
#'
#' @param fun The method function name
#' @returns A roxygen2 `@describeIn` tag for the `PKNCA_impute_method` page
#' @keywords Internal
#' @noRd
pknca_rd_impute_method <- function(fun) {
  registered <- get("impute_methods", envir = .PKNCAEnv)[[fun]]
  if (is.null(registered)) {
    rlang::abort(paste("The imputation method is not registered:", fun), class = "pknca_error_impute_method_not_registered")
  }
  drop_missing_start_text <-
    if (isTRUE(registered$drop_missing_start)) {
      paste(
        'In `pk.nca()` with the `conc.na` option `"drop"` (the default), a row',
        "at the start time with a missing concentration is not a measurement:",
        " it is dropped, with its other per-observation values, before this",
        "method runs, so the result is the one for the data without that row.",
        " In a profile of urine or feces collections (one with any volume that",
        "is not missing; one row is enough), the row stays:  the amount in that",
        "collection is",
        "unknown, not absent.  This is decided for each profile, so a profile",
        "whose volumes are all missing follows the first rule.  With a numeric",
        "`conc.na`, that number is the missing concentration and the row stays.",
        " A direct call of this method sees the row as it is given."
      )
    }
  paste(
    c("@describeIn PKNCA_impute_method", registered$description, registered$details, drop_missing_start_text),
    collapse = " "
  )
}

#' A documentation section with a markdown table
#'
#' @param title The section title
#' @param data A data.frame of character columns, one row per table row
#' @returns A character vector of roxygen2 lines
#' @keywords Internal
#' @noRd
pknca_rd_table_section <- function(title, data) {
  rows <- apply(X = as.matrix(data), MARGIN = 1, FUN = paste, collapse = " | ")
  c(
    paste0("@section ", title, ":"),
    "",
    paste0("| ", paste(names(data), collapse = " | "), " |"),
    paste0("|", paste(rep(" --- |", ncol(data)), collapse = "")),
    paste0("| ", rows, " |")
  )
}

#' The table of exclusion rules for the `pknca_exclude_rules()` documentation
#'
#' @returns A character vector of roxygen2 lines
#' @keywords Internal
#' @noRd
pknca_rd_exclude_rules_table <- function() {
  rules <- pknca_exclude_rules()
  options_used <-
    vapply(
      X = rules$options,
      FUN = function(x) {
        if (is.null(x)) {
          "(set by its arguments)"
        } else if (length(x) == 0) {
          "(none)"
        } else {
          paste0("`", x, "`", collapse = ", ")
        }
      },
      FUN.VALUE = ""
    )
  pknca_rd_table_section(
    title = "Rules",
    data =
      data.frame(
        Rule = sprintf("[%s()]", rules$rule),
        Description = rules$description,
        `PKNCA.options() used` = options_used,
        check.names = FALSE
      )
  )
}

#' The table of imputation methods for the `pknca_impute_methods()`
#' documentation
#'
#' @returns A character vector of roxygen2 lines
#' @keywords Internal
#' @noRd
pknca_rd_impute_methods_table <- function() {
  methods <- pknca_impute_methods()
  pknca_rd_table_section(
    title = "Methods",
    data =
      data.frame(
        Method = sprintf('`"%s"`', methods$method),
        Description = methods$description
      )
  )
}
