#' Convert join-key columns to character so joins match by value
#'
#' dplyr joins error on factors whose levels differ instead of matching by
#' value, and will not join mixed types such as integer and character.  When
#' `factors_only = TRUE`, only factor columns are coerced so numeric keys keep
#' exact double matching.  Only the matching uses the coerced copy, so the data
#' returned to the user keep their classes and levels.
#'
#' @param data A data.frame
#' @param cols Column names to coerce
#' @param factors_only Coerce only factor columns (`TRUE`), or all columns in
#'   `cols` (`FALSE`, the default)?
#' @returns `data` with the selected columns in `cols` converted to character
#' @noRd
coerce_keys_as_character <- function(data, cols, factors_only = FALSE) {
  for (nm in cols) {
    if (!factors_only || is.factor(data[[nm]])) {
      data[[nm]] <- as.character(data[[nm]])
    }
  }
  data
}

#' Give the factor join-key columns of two data.frames the same levels
#'
#' dplyr joins combine two unordered factors with different levels into a
#' factor with the union of their levels, but they error on two ordered
#' factors (or an ordered and an unordered factor) whose levels differ, as when
#' one data.frame dropped the levels it does not use.  Re-leveling both sides
#' to one set of levels lets such pairs join by value while the joined column
#' stays a factor.  When the levels of one side are all among the levels of
#' the other, the larger set is used in its own order; otherwise the levels of
#' `x` come first.  The joined column is ordered when the column of `x` is.
#'
#' @param x,y Data.frames to join
#' @param by Column names to join by
#' @returns A list with elements `x` and `y`, the inputs with each column in
#'   `by` that is a factor in both re-leveled to the same levels
#' @noRd
unify_factor_join_keys <- function(x, y, by) {
  for (nm in by) {
    x_col <- x[[nm]]
    y_col <- y[[nm]]
    same_type <-
      identical(levels(x_col), levels(y_col)) &&
      identical(is.ordered(x_col), is.ordered(y_col))
    if (is.factor(x_col) && is.factor(y_col) && !same_type) {
      new_levels <-
        if (all(levels(x_col) %in% levels(y_col))) {
          levels(y_col)
        } else {
          union(levels(x_col), levels(y_col))
        }
      x[[nm]] <- factor(as.character(x_col), levels = new_levels, ordered = is.ordered(x_col))
      y[[nm]] <- factor(as.character(y_col), levels = new_levels, ordered = is.ordered(x_col))
    }
  }
  list(x = x, y = y)
}

#' A `dplyr` join whose factor key columns are first given the same levels
#'
#' @inheritParams unify_factor_join_keys
#' @param join_fun A `dplyr` join, such as [dplyr::full_join()]
#' @param ... Passed to `join_fun`
#' @returns The result of `join_fun`
#' @noRd
join_unify_factor_keys <- function(x, y, by, join_fun, ...) {
  unified <- unify_factor_join_keys(x, y, by = by)
  join_fun(unified$x, unified$y, by = by, ...)
}

#' Join `x` and `y` with a unique row-index column tracking rows of `x`
#'
#' @param x,y Data.frames to join
#' @param by Column names to join by
#' @param join_fun A `dplyr` join function
#' @param factors_only Passed to `coerce_keys_as_character()`
#' @param ... Passed to `join_fun`
#' @returns A list with `result` (the joined data.frame) and `rowid_col` (the
#'   name of the temporary row-index column in `result`)
#' @noRd
join_with_rowid <- function(x, y, by, join_fun, factors_only = TRUE, ...) {
  rowid_col <-
    pknca_unique_names(
      existing_names = c(names(x), names(y)),
      new_names = ".pknca_rowid"
    )[[1L]]
  tracking <- coerce_keys_as_character(
    x,
    cols = by,
    factors_only = factors_only
  )
  y_coerced <- coerce_keys_as_character(
    y,
    cols = by,
    factors_only = factors_only
  )
  tracking[[rowid_col]] <- seq_len(nrow(x))
  list(
    result = join_fun(tracking, y_coerced, by = by, ...),
    rowid_col = rowid_col
  )
}

#' Row indices of `x` matched by a `dplyr` join, matching factor keys by value
#'
#' @param x,y Data.frames to join
#' @param by Column names to join by
#' @param join_fun A `dplyr` join, such as [dplyr::semi_join()] or
#'   [dplyr::anti_join()]
#' @returns Integer vector of matched row indices of `x`
#' @noRd
join_row_index <- function(x, y, by, join_fun) {
  joined <-
    join_with_rowid(
      x = x[, by, drop = FALSE],
      y = y[, by, drop = FALSE],
      by = by,
      join_fun = join_fun,
      factors_only = TRUE
    )
  joined$result[[joined$rowid_col]]
}

#' `dplyr::anti_join()` matching factor key columns by value, not by levels
#'
#' @inheritParams join_row_index
#' @returns The rows of `x`, unmodified and in their original order, with no
#'   match in `y`
#' @noRd
anti_join_by_value <- function(x, y, by) {
  idx <- join_row_index(x, y, by = by, join_fun = dplyr::anti_join)
  x[idx, , drop = FALSE]
}

#' `dplyr::semi_join()` matching factor key columns by value, not by levels
#'
#' @inheritParams join_row_index
#' @returns The rows of `x`, unmodified and in their original order, with a
#'   match in `y`
#' @noRd
semi_join_by_value <- function(x, y, by) {
  idx <- join_row_index(x, y, by = by, join_fun = dplyr::semi_join)
  x[idx, , drop = FALSE]
}

#' A `dplyr` join matching key columns by their values as text
#'
#' Coerces every key column in `by` to character on both sides before calling
#' `join_fun`, then restores the key columns of `x` (types, classes, and factor
#' levels) on the returned rows.
#'
#' @inheritParams unify_factor_join_keys
#' @param join_fun A `dplyr` join, such as [dplyr::left_join()] or
#'   [dplyr::inner_join()]
#' @param ... Passed to `join_fun`
#' @returns The result of `join_fun` with the key columns of `x` unchanged
#' @noRd
join_by_value <- function(x, y, by, join_fun, ...) {
  joined <-
    join_with_rowid(
      x = x,
      y = y,
      by = by,
      join_fun = join_fun,
      factors_only = FALSE,
      ...
    )
  ret <- joined$result
  rowid_col <- joined$rowid_col
  for (nm in by) {
    ret[[nm]] <- x[[nm]][ret[[rowid_col]]]
  }
  ret[[rowid_col]] <- NULL
  ret
}

#' `dplyr::left_join()` matching key columns by their values as text
#'
#' The units table that `PKNCAdata()` builds holds group values as character,
#' while the results keep the types of the source data.  dplyr will not join an
#' integer, numeric, or date column to a character one, and joining a factor to
#' a character column makes the joined column character.  The keys are matched
#' as character, and the returned rows keep the key columns of `x` as they
#' were.
#'
#' @inheritParams join_row_index
#' @returns The rows of `dplyr::left_join(x, y, by = by)`, with the key columns
#'   of `x` unchanged
#' @noRd
left_join_by_value <- function(x, y, by) {
  join_by_value(x = x, y = y, by = by, join_fun = dplyr::left_join)
}

#' Assert that join key columns exist in both tables
#'
#' @param x,y Data.frames to join
#' @param by Character vector of join key column names
#' @returns `NULL`, invisibly, or aborts with `pknca_error_join_keys_missing`
#' @keywords Internal
#' @noRd
assert_join_keys_exist <- function(x, y, by) {
  if (length(by) == 0L) {
    rlang::abort(
      "`by` must specify at least one join key column.",
      class = "pknca_error_join_keys_missing"
    )
  }
  missing_x <- setdiff(by, names(x))
  missing_y <- setdiff(by, names(y))
  if (length(missing_x) > 0L || length(missing_y) > 0L) {
    parts <- c(
      if (length(missing_x) > 0L) {
        sprintf("`x` (%s)", paste(missing_x, collapse = ", "))
      },
      if (length(missing_y) > 0L) {
        sprintf("`y` (%s)", paste(missing_y, collapse = ", "))
      }
    )
    rlang::abort(
      sprintf(
        "Join key column(s) missing from %s.",
        paste(parts, collapse = " and ")
      ),
      class = "pknca_error_join_keys_missing"
    )
  }
  invisible(NULL)
}

#' Assert that join key combinations are unique in a table
#'
#' @param data A data.frame
#' @param by Non-empty character vector of join key column names in `data`
#' @param table_name Label for `data` in the error message (e.g. `"x"`, `"y"`)
#' @returns `NULL`, invisibly, or aborts with `pknca_error_join_keys_not_unique`
#' @keywords Internal
#' @noRd
assert_join_keys_unique <- function(data, by, table_name) {
  keys <- as.data.frame(data[, by, drop = FALSE])
  dup_idx <- which(duplicated(keys))
  if (length(dup_idx) > 0L) {
    first_key <- name_value_text(keys[dup_idx[1L], , drop = FALSE])
    rlang::abort(
      sprintf(
        "Join keys are not unique in `%s`; first duplicate key: %s",
        table_name,
        first_key
      ),
      class = "pknca_error_join_keys_not_unique"
    )
  }
  invisible(NULL)
}

#' Assert that a keyed join did not violate the expected row-count invariant
#'
#' A left join must return the exact row count of `x`, and an inner join must
#' not return more rows than `x`.
#'
#' @param result The data.frame returned by the join
#' @param expected_nrow Non-negative integer row count of `x`
#' @param type Join type, `"left"` or `"inner"`
#' @returns `NULL`, invisibly, or aborts with `pknca_error_join_row_count`
#' @keywords Internal
#' @noRd
assert_join_row_count <- function(
  result,
  expected_nrow,
  type = c("left", "inner")
) {
  checkmate::assert_data_frame(result)
  checkmate::assert_count(expected_nrow)
  type <- match.arg(type)
  if (type == "left" && nrow(result) != expected_nrow) {
    rlang::abort(
      sprintf(
        "Left join changed row count from %d to %d.",
        expected_nrow,
        nrow(result)
      ),
      class = "pknca_error_join_row_count"
    )
  }
  if (type == "inner" && nrow(result) > expected_nrow) {
    rlang::abort(
      sprintf(
        "Inner join increased row count from %d to %d.",
        expected_nrow,
        nrow(result)
      ),
      class = "pknca_error_join_row_count"
    )
  }
  invisible(NULL)
}

#' Keyed join that validates keys and cannot multiply rows
#'
#' Joins `x` and `y` strictly on `by`, ensuring that every key column exists in
#' both tables, that keys satisfy the declared `relationship`, and that the join
#' cannot increase the row count of `x`.  Columns outside `by` are never used
#' for matching; overlapping non-key column names receive `suffix`.
#'
#' @param x,y Data.frames to join
#' @param by Non-empty unnamed character vector of join key column names
#'   present in both `x` and `y`
#' @param relationship Expected key cardinality: `"many-to-one"` (requires `y`
#'   unique on `by`) or `"one-to-one"` (requires both `x` and `y` unique on
#'   `by`)
#' @param type Join type: `"left"` (preserves `nrow(x)` and row order of `x`)
#'   or `"inner"` (keeps matching rows of `x` in their original order)
#' @param suffix Length-2 character vector of distinct suffixes appended to
#'   overlapping non-key column names in `x` and `y`
#' @param match_as_character Logical flag (default `FALSE`).  When `FALSE`, keys
#'   are matched with `join_unify_factor_keys()` (unifying factor levels only).
#'   When `TRUE`, key columns on both sides are coerced to character for
#'   matching and uniqueness checks, and the key columns of `x` are restored to
#'   their original types and factor levels on the returned rows.
#' @returns A data.frame with the joined columns and row order of `x`
#' @keywords Internal
#' @noRd
pknca_join_keyed <- function(
  x,
  y,
  by,
  relationship = c("many-to-one", "one-to-one"),
  type = c("left", "inner"),
  suffix = c(".x", ".y"),
  match_as_character = FALSE
) {
  checkmate::assert_data_frame(x)
  checkmate::assert_data_frame(y)
  if (is.null(by)) {
    rlang::abort(
      "`by` must specify at least one join key column.",
      class = "pknca_error_join_keys_missing"
    )
  }
  by_valid <-
    checkmate::test_character(
      by,
      any.missing = FALSE,
      min.chars = 1L,
      unique = TRUE,
      names = "unnamed"
    )
  if (!by_valid) {
    rlang::abort(
      paste(
        "`by` must name each join key column once, as an unnamed character",
        "vector with no missing or empty values."
      ),
      class = "pknca_error_join_keys_invalid"
    )
  }
  relationship <- match.arg(relationship)
  type <- match.arg(type)
  checkmate::assert_character(
    suffix,
    len = 2L,
    any.missing = FALSE,
    unique = TRUE
  )
  checkmate::assert_flag(match_as_character)

  assert_join_keys_exist(x = x, y = y, by = by)
  if (match_as_character) {
    y_check <- coerce_keys_as_character(y[, by, drop = FALSE], cols = by)
    assert_join_keys_unique(data = y_check, by = by, table_name = "y")
    if (relationship == "one-to-one") {
      x_check <- coerce_keys_as_character(x[, by, drop = FALSE], cols = by)
      assert_join_keys_unique(data = x_check, by = by, table_name = "x")
    }
  } else {
    assert_join_keys_unique(data = y, by = by, table_name = "y")
    if (relationship == "one-to-one") {
      assert_join_keys_unique(data = x, by = by, table_name = "x")
    }
  }

  join_fun <- if (type == "left") dplyr::left_join else dplyr::inner_join
  ret <-
    if (match_as_character) {
      join_by_value(
        x = x,
        y = y,
        by = by,
        join_fun = join_fun,
        relationship = relationship,
        suffix = suffix
      )
    } else {
      join_unify_factor_keys(
        x = x,
        y = y,
        by = by,
        join_fun = join_fun,
        relationship = relationship,
        suffix = suffix
      )
    }
  assert_join_row_count(result = ret, expected_nrow = nrow(x), type = type)
  ret
}
