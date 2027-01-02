#' Expected formula structure description for error messages
#'
#' @returns A single character string describing the supported formula
#'   structure.
#' @keywords Internal
#' @noRd
formula_expected_structure <- function() {
  paste0(
    "Expected a formula of the form ",
    "`dep ~ indep | group1 + group2 / group3` ",
    "(where `dep` may be omitted or `.`, `indep` may be `.`, ",
    "groups after `|` are column names joined with `+` and at most one `/`, ",
    "each column name appears at most once, ",
    "and parentheses, function calls, numbers, and other operators are not ",
    "supported)."
  )
}

#' Abort when a formula does not match the supported structure
#'
#' @param part The expression that does not fit the supported structure.
#' @param detail Short description of the violated rule.
#' @keywords Internal
#' @noRd
abort_formula_structure <- function(part, detail) {
  rlang::abort(
    sprintf(
      "Unsupported formula structure (%s): '%s'. %s",
      detail,
      deparse1(part),
      formula_expected_structure()
    ),
    class = "pknca_error_formula_structure"
  )
}

#' Check whether an AST node is a valid column name symbol
#'
#' @param expr An AST node from a formula.
#' @param allow_dot Logical; if `TRUE`, `.` is also accepted.
#' @returns A single logical value.
#' @keywords Internal
#' @noRd
is_formula_symbol <- function(expr, allow_dot = FALSE) {
  if (!is.symbol(expr)) {
    return(FALSE)
  }
  nm <- as.character(expr)
  if (!nzchar(nm)) {
    return(FALSE)
  }
  allow_dot || !identical(nm, ".")
}

#' Parse a formula slot that accepts a single column name or `.`
#'
#' @param expr An AST node for the left-hand or right-hand slot.
#' @param detail Error detail when `expr` is not a valid single column name or
#'   `.`.
#' @returns A character vector of length 0 (for `.`) or 1 (the column name).
#' @keywords Internal
#' @noRd
parse_formula_single_col <- function(expr, detail) {
  if (!is_formula_symbol(expr, allow_dot = TRUE)) {
    abort_formula_structure(expr, detail)
  }
  nm <- as.character(expr)
  if (identical(nm, ".")) {
    character()
  } else {
    nm
  }
}

#' Split binary `+` expressions left-to-right without descending into calls
#'
#' @param expr An AST node from the grouping side of a formula.
#' @returns A list of additive term expressions in left-to-right order.
#' @keywords Internal
#' @noRd
formula_split_plus <- function(expr) {
  if (
    is.call(expr) &&
      identical(expr[[1L]], quote(`+`)) &&
      length(expr) == 3L
  ) {
    c(formula_split_plus(expr[[2L]]), formula_split_plus(expr[[3L]]))
  } else {
    list(expr)
  }
}

#' Parse the grouping expression after `|`
#'
#' @param expr An AST node representing the grouping part of a formula.
#' @returns A list with `groups`, `groups_left_of_slash`, and
#'   `groups_right_of_slash`.
#' @keywords Internal
#' @noRd
parse_formula_groups <- function(expr) {
  terms <- formula_split_plus(expr)
  group_detail <- paste0(
    "groups after '|' must be column names joined with '+' ",
    "and at most one '/'"
  )
  slash_detail <- "groups after '|' may contain at most one '/'"
  slash_idx <- NA_integer_
  slash_left <- character()
  slash_right <- character()
  plain_names <- character(length(terms))

  for (i in seq_along(terms)) {
    term <- terms[[i]]
    if (is_formula_symbol(term, allow_dot = FALSE)) {
      plain_names[i] <- as.character(term)
    } else if (
      is.call(term) &&
        identical(term[[1L]], quote(`/`)) &&
        length(term) == 3L
    ) {
      if (!is.na(slash_idx)) {
        abort_formula_structure(expr, slash_detail)
      }
      left_node <- term[[2L]]
      right_node <- term[[3L]]
      has_nested_slash <-
        (is.call(left_node) && identical(left_node[[1L]], quote(`/`))) ||
        (is.call(right_node) && identical(right_node[[1L]], quote(`/`)))
      if (has_nested_slash) {
        abort_formula_structure(term, slash_detail)
      }
      if (!is_formula_symbol(left_node, allow_dot = FALSE)) {
        abort_formula_structure(left_node, group_detail)
      }
      if (!is_formula_symbol(right_node, allow_dot = FALSE)) {
        abort_formula_structure(right_node, group_detail)
      }
      slash_idx <- i
      slash_left <- as.character(left_node)
      slash_right <- as.character(right_node)
    } else {
      abort_formula_structure(term, group_detail)
    }
  }

  if (is.na(slash_idx)) {
    list(
      groups = plain_names,
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  } else {
    before <- if (slash_idx > 1L) {
      plain_names[seq_len(slash_idx - 1L)]
    } else {
      character()
    }
    after <- if (slash_idx < length(terms)) {
      plain_names[seq.int(slash_idx + 1L, length(terms))]
    } else {
      character()
    }
    list(
      groups = character(),
      groups_left_of_slash = c(before, slash_left),
      groups_right_of_slash = c(slash_right, after)
    )
  }
}

#' Assert that no column name is repeated across formula slots
#'
#' @param form The formula being parsed, shown in the error message.
#' @param cols Character vector of all column names extracted from `form`.
#' @returns `invisible(NULL)` when all column names are unique.
#' @keywords Internal
#' @noRd
assert_formula_unique_cols <- function(form, cols) {
  repeated <- unique(cols[duplicated(cols)])
  if (length(repeated) > 0L) {
    label <- if (length(repeated) == 1L) {
      "repeated column name"
    } else {
      "repeated column names"
    }
    abort_formula_structure(
      form,
      sprintf(
        "%s: %s",
        label,
        paste(sprintf("'%s'", repeated), collapse = ", ")
      )
    )
  }
  invisible(NULL)
}

#' Convert a formula representation to the columns for input data
#'
#' @param form the formula (or something coercible into a formula) to extract
#'   into its parts
#' @returns A list of column names for various formula parts
#' @keywords Internal
parse_formula_to_cols <- function(form) {
  if (!inherits(form, "formula")) {
    if (is.character(form) && length(form) != 1L) {
      rlang::abort(
        "form must be a formula or coercible into one",
        class = "pknca_error_form_not_formula"
      )
    }
    form <- try(stats::as.formula(form), silent = TRUE)
  }
  valid_tilde <-
    inherits(form, "formula") &&
    is.call(form) &&
    identical(form[[1L]], quote(`~`)) &&
    length(form) %in% c(2L, 3L)
  if (!valid_tilde) {
    rlang::abort(
      "form must be a formula or coercible into one",
      class = "pknca_error_form_not_formula"
    )
  }

  if (length(form) == 2L) {
    lhs <- character()
    rhs_full <- form[[2L]]
  } else {
    lhs <- parse_formula_single_col(
      form[[2L]],
      "left of '~' must be a single column name, '.', or omitted"
    )
    rhs_full <- form[[3L]]
  }

  if (is.call(rhs_full) && identical(rhs_full[[1L]], quote(`|`))) {
    if (length(rhs_full) != 3L) {
      abort_formula_structure(rhs_full, "invalid '|' expression")
    }
    rhs_expr <- rhs_full[[2L]]
    groups_expr <- rhs_full[[3L]]
    if (is.call(rhs_expr) && identical(rhs_expr[[1L]], quote(`|`))) {
      abort_formula_structure(rhs_full, "formula may contain at most one '|'")
    }
  } else {
    rhs_expr <- rhs_full
    groups_expr <- NULL
  }

  rhs <- parse_formula_single_col(
    rhs_expr,
    "right of '~' before '|' must be a single column name or '.'"
  )

  if (is.null(groups_expr)) {
    group_parts <- list(
      groups = character(),
      groups_left_of_slash = character(),
      groups_right_of_slash = character()
    )
  } else {
    group_parts <- parse_formula_groups(groups_expr)
  }

  assert_formula_unique_cols(
    form = form,
    cols = c(
      lhs,
      rhs,
      group_parts$groups,
      group_parts$groups_left_of_slash,
      group_parts$groups_right_of_slash
    )
  )

  list(
    lhs = lhs,
    rhs = rhs,
    groups = group_parts$groups,
    groups_left_of_slash = group_parts$groups_left_of_slash,
    groups_right_of_slash = group_parts$groups_right_of_slash
  )
}
