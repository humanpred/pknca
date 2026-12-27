
#' Normalize parameters in a PKNCAresults object or data.frame
#'
#' @param object A PKNCAresults object or result data.frame
#' @param norm_table data.frame with optional group columns matching group
#'   columns of `object`, a positive finite numeric `normalization` column, and
#'   (required when `object` has unit columns `PPORRESU` or `PPSTRESU`) a
#'   non-missing character `unit` column.  Each row's unit labels the results
#'   it normalizes, so the units of the results may differ by group.  A table
#'   with no group columns must have a single row, which is applied to all
#'   requested rows.
#' @param parameters character vector of parameter names to normalize
#' @param suffix character value to add for the normalized parameter names
#' @return For a data.frame, a data.frame with one row for each row of the
#'   requested `parameters`, with the normalized values and units and the
#'   parameter names (`PPTESTCD`) extended with `suffix`.  The original rows
#'   are not included.  A requested parameter that is not in the results, or a
#'   group of the requested rows that is not in `norm_table`, is an error;
#'   filter the results first to normalize only some groups.  For a
#'   PKNCAresults object, the
#'   PKNCAresults object with those rows added to its results (the original
#'   rows are kept).
#' @export
normalize <- function(object, norm_table, parameters, suffix) {
  UseMethod("normalize", object)
}

#' @export
normalize.PKNCAresults <- function(object, norm_table, parameters, suffix) {
  norm_parameters <- normalize(as.data.frame(object), norm_table, parameters, suffix)
  ret <- object
  ret$result <- rbind(object$result, norm_parameters)
  ret
}

#' Validate a normalization table against a results data.frame
#'
#' @param object Result data.frame
#' @param norm_table Normalization data.frame
#' @returns Character vector of group column names in `norm_table` (empty when
#'   `norm_table` has no group columns)
#' @keywords Internal
#' @noRd
validate_norm_table <- function(object, norm_table) {
  checkmate::assert_data_frame(object)
  checkmate::assert_names(
    names(object),
    must.include = c("PPTESTCD", "PPORRES")
  )
  checkmate::assert_data_frame(norm_table)

  has_units <- any(c("PPORRESU", "PPSTRESU") %in% names(object))
  required_cols <- c("normalization", if (has_units) "unit")
  missing_cols <- setdiff(required_cols, names(norm_table))
  if (length(missing_cols) > 0L) {
    rlang::abort(
      sprintf(
        "The normalization table is missing required column(s): %s",
        paste(missing_cols, collapse = ", ")
      ),
      class = "pknca_error_norm_table_columns"
    )
  }

  norm_group_cols <- setdiff(names(norm_table), c("normalization", "unit"))
  result_cols <- c(
    "PPTESTCD", "PPORRES", "PPORRESU", "PPSTRES", "PPSTRESU",
    "PPANMETH", "exclude", secondary_ref_group_col_names(object)
  )
  valid_group_cols <- setdiff(names(object), result_cols)
  unknown_groups <- setdiff(norm_group_cols, valid_group_cols)
  if (length(unknown_groups) > 0L) {
    rlang::abort(
      sprintf(
        "The normalization table contains unknown group column(s): %s",
        paste(unknown_groups, collapse = ", ")
      ),
      class = "pknca_error_norm_table_unknown_groups"
    )
  }

  norm_vals <- norm_table$normalization
  invalid_norm <-
    !is.numeric(norm_vals) ||
    any(!is.finite(norm_vals)) ||
    any(norm_vals <= 0)
  if (invalid_norm) {
    rlang::abort(
      "`norm_table$normalization` must contain finite positive numbers.",
      class = "pknca_error_norm_table_value"
    )
  }

  if ("unit" %in% names(norm_table)) {
    unit_vals <- norm_table$unit
    invalid_unit <-
      !is.character(unit_vals) ||
      anyNA(unit_vals) ||
      any(!nzchar(trimws(unit_vals)))
    if (invalid_unit) {
      rlang::abort(
        paste(
          "`norm_table$unit` must contain non-missing, non-empty character",
          "strings."
        ),
        class = "pknca_error_norm_table_value"
      )
    }
  }

  if (length(norm_group_cols) == 0L) {
    if (nrow(norm_table) != 1L) {
      rlang::abort(
        "Normalization table must be a single row for ungrouped data.",
        class = "pknca_error_norm_table_not_single_row"
      )
    }
  } else {
    if (any(duplicated(norm_table[, norm_group_cols, drop = FALSE]))) {
      rlang::abort(
        "The normalization table contains duplicate groups.",
        class = "pknca_error_norm_table_duplicate_groups"
      )
    }

    missing_groups <- anti_join_by_value(
      norm_table, object, by = norm_group_cols
    )
    if (nrow(missing_groups) > 0L) {
      rlang::abort(
        paste0(
          "The normalization table contains groups not present in the data:\n",
          format_group_rows(missing_groups)
        ),
        class = "pknca_error_norm_table_missing_groups"
      )
    }
  }

  norm_group_cols
}

# The rows of the data.frame `groups` as text:  a line of column names, then a
# line for each row, separated by tabs
format_group_rows <- function(groups) {
  paste(
    paste(names(groups), collapse = "\t"),
    paste(apply(groups, 1, paste, collapse = "\t"), collapse = "\n"),
    sep = "\n"
  )
}

#' @export
normalize.data.frame <- function(object, norm_table, parameters, suffix) {
  norm_group_cols <- validate_norm_table(
    object = object, norm_table = norm_table
  )
  checkmate::assert_character(parameters, any.missing = FALSE)
  checkmate::assert_string(suffix)

  missing_parameters <- setdiff(parameters, object$PPTESTCD)
  if (length(missing_parameters) > 0L) {
    rlang::abort(
      paste(
        "The parameters to normalize are not in the results:",
        paste(missing_parameters, collapse = ", ")
      ),
      class = "pknca_error_norm_parameters_not_found"
    )
  }
  df <- object[object$PPTESTCD %in% parameters, , drop = FALSE]
  if (length(norm_group_cols) > 0L) {
    uncovered <- unique(anti_join_by_value(
      df[, norm_group_cols, drop = FALSE], norm_table, by = norm_group_cols
    ))
    if (nrow(uncovered) > 0L) {
      rlang::abort(
        paste0(
          "The normalization table has no row for these groups of the ",
          "results:\n",
          format_group_rows(uncovered)
        ),
        class = "pknca_error_norm_table_uncovered_groups"
      )
    }
  }
  has_norm_unit <- "unit" %in% names(norm_table)

  if (length(norm_group_cols) > 0L) {
    extra_names <- make.unique(c(names(df), "normalization", "unit"))
    val_col <- extra_names[length(extra_names) - 1L]
    unit_col <- extra_names[length(extra_names)]
    norm_join <- norm_table[, norm_group_cols, drop = FALSE]
    norm_join[[val_col]] <- norm_table$normalization
    if (has_norm_unit) {
      norm_join[[unit_col]] <- norm_table$unit
    }
    df <- pknca_join_keyed(
      x = df,
      y = norm_join,
      by = norm_group_cols,
      relationship = "many-to-one",
      type = "inner"
    )
    norm_vals <- df[[val_col]]
    norm_units <- if (has_norm_unit) df[[unit_col]] else NULL
  } else {
    norm_vals <- rep(norm_table$normalization, nrow(df))
    norm_units <- if (has_norm_unit) rep(norm_table$unit, nrow(df)) else NULL
  }

  if (nrow(df) > 0L) {
    df$PPORRES <- df$PPORRES / norm_vals
    df$PPTESTCD <- paste0(df$PPTESTCD, suffix)

    if ("PPORRESU" %in% names(df)) {
      df$PPORRESU <- pknca_units_quotient(df$PPORRESU, norm_units)
    }

    if ("PPSTRES" %in% names(df)) {
      df$PPSTRES <- df$PPSTRES / norm_vals
    }

    if ("PPSTRESU" %in% names(df)) {
      df$PPSTRESU <- pknca_units_quotient(df$PPSTRESU, norm_units)
    }
  }

  df[, names(object), drop = FALSE]
}

#' Normalize PKNCA results by a column of the concentration data
#' @param object A PKNCAresults object
#' @param col The column name from PKNCAconc to use for the normalization groups
#' @param unit The unit of the previous column for normalization. Can be a
#'   column name in PKNCAconc (with a single non-missing unit across groups), a
#'   single character value, or `NULL` when `object` has no unit columns.
#' @param parameters Character vector of parameter names to normalize
#' @param suffix Suffix to add to the normalized parameter code names
#' @importFrom dplyr group_vars
#' @return The PKNCAresults object `object` with the normalized rows added to
#'   its results (see [normalize()]); the original rows are kept.
#' @export
normalize_by_col <- function(object, col, unit, parameters, suffix){
  assert_PKNCAresults(object)
  checkmate::assert_string(col)
  obj_conc_cols <- names(as.data.frame(as_PKNCAconc(object)))
  if (!col %in% obj_conc_cols) {
    rlang::abort(
      sprintf(
        "Column %s not found in the PKNCAconc of the PKNCAresults object",
        col
      ),
      class = "pknca_error_norm_col_not_found"
    )
  }
  conc <- as_PKNCAconc(object)
  conc_groups <- dplyr::group_vars(conc)
  if (is.null(unit)) {
    norm_table <- unique(as.data.frame(conc)[, c(conc_groups, col)])
    names(norm_table)[names(norm_table) == col] <- "normalization"
  } else {
    if (length(unit) != 1L || (!is.character(unit) && !is.na(unit))) {
      rlang::abort(
        "`unit` must be a single character string or `NULL`.",
        class = "pknca_error_norm_table_value"
      )
    }
    if (!is.na(unit) && unit %in% obj_conc_cols) {
      norm_table <- unique(as.data.frame(conc)[, c(conc_groups, col, unit)])
      names(norm_table)[names(norm_table) == col] <- "normalization"
      names(norm_table)[names(norm_table) == unit] <- "unit"
    } else {
      norm_table <- unique(as.data.frame(conc)[, c(conc_groups, col)])
      names(norm_table)[names(norm_table) == col] <- "normalization"
      norm_table$unit <- unit
    }
  }
  # Check there are no duplicate groups with different normalization values
  if (any(duplicated(norm_table[, conc_groups, drop = FALSE]))) {
    rlang::abort(
      "There is at least one concentration group with multiple normalization values",
      class = "pknca_error_norm_multiple_values"
    )
  }
  normalize(object, norm_table, parameters, suffix)
}
