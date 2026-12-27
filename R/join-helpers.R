#' Convert join-key columns to character so joins match by value
#'
#' dplyr joins error on factors whose levels differ instead of matching by
#' value, and will not join mixed types such as integer and character.  When
#' `factors_only = TRUE`, only factor columns are coerced so numeric keys keep
#' exact double matching.  Only the matching uses the coerced copy, so the data
#' returned to the user keep their classes and levels.  Columns in `cols`
#' missing from `data` are left for the join to report.
#'
#' @param data A data.frame
#' @param cols Column names to coerce
#' @param factors_only Coerce only factor columns (`TRUE`), or all columns in
#'   `cols` (`FALSE`, the default)?
#' @returns `data` with the selected columns in `cols` converted to character
#' @noRd
coerce_keys_as_character <- function(data, cols, factors_only = FALSE) {
  for (nm in cols) {
    if (nm %in% names(data) && (!factors_only || is.factor(data[[nm]]))) {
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

#' Keyed join with unified factor keys and dplyr relationship checking
#'
#' Joins `x` and `y` strictly on `by` via `join_unify_factor_keys()` (or
#' `join_by_value()` when `match_as_character = TRUE`).  `dplyr`'s
#' `relationship` check stops a join in which a key matches more than one row,
#' so a left join returns exactly the rows of `x` in their order and an inner
#' join returns no more rows than `x`.  Duplicated keys that no row of the
#' other table matches are allowed.  Columns outside `by` are never used for
#' matching; overlapping non-key column names receive `suffix`.
#'
#' @param x,y Data.frames to join
#' @param by Character vector of join key column names present in both `x` and
#'   `y`
#' @param relationship Expected key cardinality passed to `dplyr`:
#'   `"many-to-one"` (each row of `x` matches at most one row of `y`) or
#'   `"one-to-one"` (each row of `x` matches at most one row of `y`, and each
#'   row of `y` matches at most one row of `x`)
#' @param type Join type: `"left"` (preserves `nrow(x)` and row order of `x`)
#'   or `"inner"` (keeps matching rows of `x` in their original order)
#' @param suffix Length-2 character vector of suffixes appended to overlapping
#'   non-key column names in `x` and `y`
#' @param match_as_character Logical flag (default `FALSE`).  When `FALSE`, keys
#'   are matched via `join_unify_factor_keys()` (unifying factor levels only).
#'   When `TRUE`, keys are matched via `join_by_value()`, coercing key columns
#'   on both sides to character for matching and `dplyr`'s `relationship` check,
#'   then restoring the key columns of `x` to their original types and factor
#'   levels on the returned rows.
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
  relationship <- match.arg(relationship)
  type <- match.arg(type)
  checkmate::assert_flag(match_as_character)
  join_fun <- if (type == "left") dplyr::left_join else dplyr::inner_join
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
}
