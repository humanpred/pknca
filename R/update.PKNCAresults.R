#' Update existing PKNCAresults with new data
#'
#' The only thing that can change in the update is the concentration or dose
#' data. All other items (column definitions, etc) must remain the same. If
#' options are not set in `data`, then the default PKNCA options will be
#' considered identical.
#'
#' If more than the allowed settings change, then a full recalculation will
#' occur.  A full recalculation also occurs when the intervals request a
#' secondary parameter (see `vignette("v09-secondary-parameters")`), because
#' it reads results from another group:  a change to either group changes it.
#'
#' This function is typically used with Shiny apps which may repeat analyses
#' with small changes (e.g. point exclusion).
#'
#' @param object The PKNCAresults data
#' @param data The new PKNCAdata object
#' @param ... Ignored
#' @returns The PKNCAresults with updated new data
#' @export
update.PKNCAresults <- function(object, data, ...) {
  # Ensure that the right types of inputs are given
  assert_PKNCAresults(object)
  assert_PKNCAdata(data)
  if (length(data$options) == 0) {
    data$options <- PKNCA.options()
  }
  if (identical(as_PKNCAdata(object), data)) {
    rlang::inform("No changes detected in data", class = "pknca_message_no_changes")
    return(object)
  }
  if (!identical(strip_source_data(as_PKNCAdata(object)), strip_source_data(data))) {
    rlang::warn(
      "Full recalculation: changes detected in data other than source concentration or dose data",
      class = "pknca_warning_full_recalculation"
    )
    return(pk.nca(data))
  }
  if (length(interval_requested_secondary(data$intervals)) > 0) {
    rlang::inform(
      "Full recalculation: secondary parameters read results from other groups",
      class = "pknca_message_full_recalculation_secondary"
    )
    return(pk.nca(data))
  }
  # detect changed groups
  groups_changed <- find_changed_group(old = as_PKNCAdata(object), new = data)
  if ((nrow(groups_changed$conc) + nrow(groups_changed$dose)) == 0) {
    # The data differ (e.g. group order) but no group's data did.
    message("No changes detected within any group; keeping existing results")
    ret <- object
    ret$data <- data
    return(addProvenance(ret, replace = TRUE))
  }
  conc_changed <- filter_changed(as.data.frame(as_PKNCAconc(data)), changed = groups_changed)
  dose_changed <- filter_changed(as.data.frame(as_PKNCAdose(data)), changed = groups_changed)
  intervals_changed <- filter_changed(data$intervals, changed = groups_changed)
  # insert the changed data into the old data as new data!  Intervals are
  # filtered too, so unchanged groups are neither recalculated nor warned
  # about for their missing concentration data.
  data_new <- data
  data_new$conc$data <- conc_changed
  data_new$dose$data <- dose_changed
  data_new$intervals <- intervals_changed
  result_new <- pk.nca(data_new)
  result_new_df <- as.data.frame(result_new)
  result_old_df <- as.data.frame(object)
  drop_old_groups <- unique(getGroups(result_new))
  result_old_df_keep <-
    anti_join_by_value(result_old_df, drop_old_groups, by = names(drop_old_groups))
  ret <- object
  ret$data <- data
  ret$result <- rbind(result_old_df_keep, result_new_df)
  addProvenance(ret, replace = TRUE)
}

#' Convert factor join-key columns to character so joins match by value
#'
#' dplyr joins error on factors whose levels differ instead of matching by
#' value.  Only the matching uses the coerced copy, so the data returned to
#' the user keep their classes and levels.
#'
#' @param data A data.frame
#' @param cols Column names to coerce when they are factors
#' @returns `data` with any factor columns in `cols` converted to character
#' @noRd
coerce_factor_join_keys <- function(data, cols) {
  for (nm in cols) {
    if (is.factor(data[[nm]])) {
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

#' Rows of `x` kept by a `dplyr` filtering join, matching factor key columns by value
#'
#' @param x,y Data.frames to join
#' @param by Column names to join by
#' @param join_fun A filtering join, such as [dplyr::anti_join()] or
#'   [dplyr::semi_join()]
#' @returns The rows of `x` that `join_fun` keeps, unmodified and in their
#'   original order
#' @noRd
join_rows_by_value <- function(x, y, by, join_fun) {
  rowid_col <- paste0(max(names(x)), "X")
  tracking <- coerce_factor_join_keys(x, cols = by)
  tracking[[rowid_col]] <- seq_len(nrow(x))
  kept <- join_fun(tracking, coerce_factor_join_keys(y, cols = by), by = by)
  x[kept[[rowid_col]], , drop = FALSE]
}

#' `dplyr::anti_join()` matching factor key columns by value, not by levels
#'
#' @inheritParams join_rows_by_value
#' @returns The rows of `x`, unmodified and in their original order, with no
#'   match in `y`
#' @noRd
anti_join_by_value <- function(x, y, by) {
  join_rows_by_value(x, y, by = by, join_fun = dplyr::anti_join)
}

#' `dplyr::semi_join()` matching factor key columns by value, not by levels
#'
#' @inheritParams join_rows_by_value
#' @returns The rows of `x`, unmodified and in their original order, with a
#'   match in `y`
#' @noRd
semi_join_by_value <- function(x, y, by) {
  join_rows_by_value(x, y, by = by, join_fun = dplyr::semi_join)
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
#' @inheritParams join_rows_by_value
#' @returns The rows of `dplyr::left_join(x, y, by = by)`, with the key columns
#'   of `x` unchanged
#' @noRd
left_join_by_value <- function(x, y, by) {
  rowid_col <- paste0(max(c(names(x), names(y))), "X")
  tracking <- x
  y_text <- y
  for (nm in by) {
    tracking[[nm]] <- as.character(tracking[[nm]])
    y_text[[nm]] <- as.character(y_text[[nm]])
  }
  tracking[[rowid_col]] <- seq_len(nrow(x))
  ret <- dplyr::left_join(tracking, y_text, by = by)
  for (nm in by) {
    ret[[nm]] <- x[[nm]][ret[[rowid_col]]]
  }
  ret[[rowid_col]] <- NULL
  ret
}

# remove the original data.frames from the source data to enable comparison for
# updates
strip_source_data <- function(data) {
  assert_PKNCAdata(data)
  ret <- data
  # These are no longer valid PKNCAconc or PKNCAdose objects
  ret$conc$data <- NULL
  ret$dose$data <- NULL
  ret
}

#' Find subject identifiers that have changes
#' @param old,new Two PKNCAconc, PKNCAdose, or PKNCAdata objects (must be the
#'   same class)
#' @returns A data.frame of groups that have changed (PKNCAconc or PKNCAdose) or
#'   a list of data.frames (PKNCAdata)
#' @noRd
find_changed_group <- function(old, new) {
  if (!all(class(old) == class(new)))
    rlang::abort("old and new must be the same class", class = "pknca_error_find_changed_group_class_mismatch")
  if (inherits(old, "PKNCAdata")) {
    # Find subjects that changed (for PKNCAdata by going into conc and dose)
    list(
      conc = find_changed_group(old = as_PKNCAconc(old), new = as_PKNCAconc(new)),
      dose = find_changed_group(old = as_PKNCAdose(old), new = as_PKNCAdose(new))
    )
  } else {
    # Find subjects that changed (for PKNCAconc or PKNCAdose).  Group columns
    # match by value so differing factor levels do not prevent joining.
    group_col <- unlist(old$columns$groups, use.names = FALSE)
    d_nest_old <-
      tidyr::nest(
        coerce_factor_join_keys(old$data, cols = group_col),
        data_old = !tidyr::all_of(group_col)
      )
    d_nest_new <-
      tidyr::nest(
        coerce_factor_join_keys(new$data, cols = group_col),
        data_new = !tidyr::all_of(group_col)
      )
    d_nest_combo <- dplyr::full_join(d_nest_old, d_nest_new, by = group_col)
    mask_changed_id <-
      vapply(
        X = seq_len(nrow(d_nest_combo)),
        FUN = function(idx) !identical(d_nest_combo$data_old[[idx]], d_nest_combo$data_new[[idx]]),
        FUN.VALUE = TRUE
      )
    # Find the unique set of groups that changed
    unique(d_nest_combo[mask_changed_id, group_col, drop = FALSE])
  }
}

filter_changed <- function(data, changed) {
  rowid_col <- paste0(max(names(data)), "X")
  tracking <- data
  tracking[[rowid_col]] <- seq_len(nrow(data))
  # Find rows that are of interest from concentration or dose
  tracking_conc <- filter_changed_inner_join(tracking, changed$conc)
  tracking_dose <- filter_changed_inner_join(tracking, changed$dose)
  # filter to rows of interest
  ret <- tracking[tracking[[rowid_col]] %in% c(tracking_conc[[rowid_col]], tracking_dose[[rowid_col]]), ]
  ret[, names(data)]
}

filter_changed_inner_join <- function(data, changed) {
  by_cols <- intersect(names(data), names(changed))
  if (nrow(changed) == 0) {
    # Return a zero-row data.frame if nothing changed
    data[0,]
  } else if (length(by_cols) == 0) {
    # Return all the data if there is not an intersection in column names
    data
  } else {
    # Match by value so differing factor levels do not prevent joining; the
    # result is only used to select rows.
    dplyr::inner_join(
      coerce_factor_join_keys(data, cols = by_cols),
      coerce_factor_join_keys(changed, cols = by_cols),
      by = by_cols
    )
  }
}
