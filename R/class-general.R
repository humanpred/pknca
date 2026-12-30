#' @importFrom nlme getGroups
#' @export
nlme::getGroups

#' Get the dependent variable (left hand side of the formula) from a
#' PKNCA object.
#'
#' @param x The object to extract the formula from
#' @param \dots Unused
#' @returns The vector of the dependent variable from the object.
#' @family PKNCA object extractors
#' @export
getDepVar <- function(x, ...) {
  UseMethod("getDepVar", x)
}

#' Get the independent variable (right hand side of the formula) from
#' a PKNCA object.
#'
#' @param x The object to extract the formula from
#' @param \dots Unused
#' @returns The vector of the independent variable from the object.
#' @family PKNCA object extractors
#' @export
getIndepVar <- function(x, ...) {
  UseMethod("getIndepVar", x)
}

#' Get the value from a column in a data frame if the value is a column
#' there, otherwise, the value should be a scalar or the length of the
#' data.
#'
#' @param data A data.frame or similar object
#' @param value A character string giving the name of a column in the `data`, a
#'   scalar, or a vector the same length as the `data`
#' @param prefix The prefix to use if a column must be added (it will be used as
#'   the full column name if it is not already in the dataset, or made unique
#'   against existing column names if it is.)
#' @returns A list with elements named "data", "name" giving the `data` with a
#'   column named "name" with the value in that column.
getColumnValueOrNot <- function(data, value, prefix="X") {
  if (is.character(value) && length(value) == 1 && (value %in% names(data))) {
    # It was a column from the data.frame
    ret <- list(data=data, name=value)
  } else if (length(value) %in% c(1, nrow(data))) {
    col.name <- pknca_unique_names(names(data), prefix)[[1L]]
    data[[col.name]] <- value
    ret <- list(data=data, name=col.name)
  } else {
    rlang::abort(
      "value was not a column name nor was it a scalar or a vector matching the length of the data.",
      class = "pknca_error_invalid_column_value"
    )
  }
  ret
}

#' Get the name of the element containing the data for the current
#' object.
#'
#' @param object The object to get the data name from.
#' @family PKNCA object extractors
#' @return A character scalar with the name of the data object (or `NULL` if the
#'   method does not apply).
#' @keywords Internal
getDataName <- function(object) {
  UseMethod("getDataName")
}

#' @describeIn getDataName If no data name exists, returns NULL.
#' @export
getDataName.default <- function(object) {
  NULL
}

#' Add an attribute to an object where the attribute is added as a name
#' to the names of the object.
#'
#' @param object The object to set the attribute column on.
#' @param attr_name The attribute name to set
#' @param col_or_value If this exists as a column in the data, it is used as the
#'   `col_name`.  If not, it is written to the column named `attr_name`
#'   (replacing any existing column of that name).
#' @param col_name The name of the column within the dataset to use (if missing,
#'   uses `attr_name`)
#' @param default_value The value to fill in the column if the column does not
#'   exist (the column is filled with `NA` if it does not exist and no value is
#'   provided).
#' @param stop_if_default,warn_if_default,message_if_default A character string
#'   to provide as an error, a warning, or a message to the user if the
#'   `default_value` is used.  They are tested in order (if stop, the code
#'   stops; if warning, the message is ignored; and message last).
#' @returns The object with the attribute column added to the data.
#' @seealso [getAttributeColumn()]
setAttributeColumn <- function(object, attr_name, col_or_value, col_name, default_value,
                               stop_if_default, warn_if_default, message_if_default) {
  dataname <- getDataName(object)
  # Check inputs
  if (!is.character(attr_name) || (length(attr_name) != 1)) {
    rlang::abort("attr_name must be a character scalar.", class = "pknca_error_invalid_attr_name")
  }
  if (!missing(col_or_value) &&
      any(!c(missing(col_name), missing(default_value)))) {
    rlang::abort(
      "Cannot provide col_or_value and col_name or default_value",
      class = "pknca_error_conflicting_column_args"
    )
  }
  # Apply col_or_value to col_name or as an explicit value that replaces any
  # existing column named attr_name.
  explicit_value <- FALSE
  if (!missing(col_or_value)) {
    if ((is.character(col_or_value) || is.factor(col_or_value)) &&
        length(col_or_value) > 0 &&
        all(col_or_value %in% names(object[[dataname]]))) {
      col_name <- as.character(col_or_value)
    } else {
      explicit_value <- TRUE
      default_value <- col_or_value
    }
  }
  # Set the column name
  if (missing(col_name)) {
    col_name <- attr_name
    if (!explicit_value && (attr_name %in% names(object[[dataname]]))) {
      rlang::inform(
        sprintf("Found column named %s, using it for the attribute of the same name.", attr_name),
        class = paste0("pknca_message_foundcolumn_", attr_name)
      )
    }
  } else if (!is.character(col_name) || (length(col_name) != 1)) {
    rlang::abort("col_name must be a character scalar.", class = "pknca_error_invalid_col_name")
  }
  # Write default_value only when the column does not exist, or when an explicit
  # value was supplied via col_or_value.
  col_exists <- col_name %in% names(object[[dataname]])
  if (explicit_value || !col_exists) {
    if (missing(default_value)) {
      default_value <- NA
    }
    if (!explicit_value) {
      # React to using the default value, if requested
      if (!missing(stop_if_default)) {
        rlang::abort(stop_if_default, class = "pknca_error_used_default_value")
      } else if (!missing(warn_if_default)) {
        rlang::warn(warn_if_default, class = "pknca_warning_used_default_value")
      } else if (!missing(message_if_default)) {
        rlang::inform(message_if_default, class = "pknca_message_used_default_value")
      }
    }
    # Check that the default_value can work
    if (!(length(default_value) %in% c(1, nrow(object[[dataname]])))) {
      rlang::abort(
        paste0(
          "default_value must be a scalar or the same length as the rows ",
          "in the data."
        ),
        class = "pknca_error_invalid_default_value"
      )
    }
    object[[dataname]][[col_name]] <- default_value
  }
  # Inform the object that the column exists
  if (!("columns" %in% names(object))) {
    object$columns <- list()
  }
  object$columns[[attr_name]] <- col_name
  object
}

#' Retrieve the value of an attribute column.
#'
#' @param object The object to extract the attribute value from.
#' @param attr_name The name of the attribute to extract
#' @param warn_missing Give a warning if the "attr"ibute or "column" is missing.
#'   Character vector with zero, one, or both of "attr" and "column".
#' @returns The value of the attribute (or `NULL` if the attribute is not set or
#'   the column does not exist)
getAttributeColumn <- function(object, attr_name, warn_missing=c("attr", "column")) {
  if (length(setdiff(warn_missing, c("attr", "column")))) {
    rlang::abort("warn_missing must have a valid value or be empty", class = "pknca_error_invalid_warn_missing")
  }
  warn_missing <- warn_missing[warn_missing %in% c("attr", "column")]
  columns <- object$columns[[attr_name]]
  dataname <- getDataName(object)
  if (is.null(columns)) {
    if ("attr" %in% warn_missing)
      rlang::warn(sprintf("%s is not set.", attr_name), class = "pknca_warning_attr_not_set")
    NULL
  } else if (length(missing_cols <- setdiff(columns, names(object[[dataname]])))) {
    if ("column" %in% warn_missing)
      rlang::warn(
        sprintf("Columns %s are not present.", paste(missing_cols, collapse = ", ")),
        class = "pknca_warning_cols_not_present"
      )
    NULL
  } else {
    object[[dataname]][, columns, drop=FALSE]
  }
}

#' Check for duplicate values in a dataset
#'
#' @param object A PKNCAconc or PKNCAdose object to check for duplicates
#' @param data_type The name of the type of data for error reporting
#' @returns `object` unmodified, or an error
#'
#' @keywords Internal
#' @noRd
duplicate_check <- function(object, data_type) {
  # Sparse concentration data are stored in `data_sparse` (named exactly rather
  # than relying on `$` partially matching `data`)
  dataname <- getDataName(object)
  current_data <- object[[dataname]]
  mask_excluded <- !is.na(current_data[[object$columns$exclude]])
  mask_dup <- rep(FALSE, nrow(current_data))
  # For sparse data, the subject need not be a group, and each subject has one
  # measurement per time within the groups.
  key_cols <-
    unique(c(
      object$columns$time,
      unlist(object$columns$groups),
      if (identical(dataname, "data_sparse")) object$columns$subject
    ))
  if (length(key_cols) == 0) {
    # If there are no key columns, then there can only be one data row that is
    # not excluded.
    mask_dup[!mask_excluded] <- duplicated(mask_dup[!mask_excluded])
  } else {
    # In case an excluded row is the first row of the duplicated set, do not
    # report duplication.
    mask_dup[!mask_excluded] <- duplicated(current_data[!mask_excluded, key_cols, drop = FALSE])
  }
  abort_duplicate_rows(mask_dup = mask_dup, key_cols = key_cols, data_type = data_type)
  object
}

#' Stop when any rows are duplicated
#'
#' @param mask_dup A logical vector, `TRUE` for each row that repeats an
#'   earlier one
#' @param key_cols The names of the columns that identify a row
#' @param data_type The name of the type of data for error reporting
#' @param class Classes of the error in addition to
#'   `"pknca_error_duplicate_rows"` (which is always the last one)
#' @returns `NULL` invisibly, or an error with the row numbers in its `rows`
#'   field
#' @keywords Internal
#' @noRd
abort_duplicate_rows <- function(mask_dup, key_cols, data_type, class = character()) {
  if (any(mask_dup)) {
    rlang::abort(
      sprintf(
        "Rows that are not unique per group and time (column names: %s) found within %s data.  Row numbers: %s",
        paste(key_cols, collapse = ", "),
        data_type,
        paste(which(mask_dup), collapse = ", ")
      ),
      class = c(class, "pknca_error_duplicate_rows"),
      rows = which(mask_dup)
    )
  }
  invisible(NULL)
}

#' Set units for a PKNCAconc or PKNCAdose object
#'
#' @param object a PKNCAconc or PKNCAdose object
#' @param units_orig unit specification that may be columns or values
#' @param units_pref unit specification that must be values
#' @returns The object with the units columns definitions optionally added an a
#'   "units" value list added.
#' @noRd
pknca_set_units <- function(object, units_orig = list(), units_pref = list()) {
  all_units <-
    list(
      orig = lapply(X = units_orig, FUN = assert_unit, data = as.data.frame(object)),
      pref = lapply(X = units_pref, FUN = assert_unit_value)
    )

  object$units <- list()
  for (col_units in names(all_units$orig)) {
    current_unit_type <- attr(all_units$orig[[col_units]], "unit_type")
    if (is.null(current_unit_type)) {
      # do nothing
    } else if (current_unit_type %in% "column") {
      object <-
        setAttributeColumn(
          object = object,
          attr_name = col_units,
          col_name = all_units$orig[[col_units]]
        )
    } else if (current_unit_type %in% "value") {
      object$units[[col_units]] <- all_units$orig[[col_units]]
    } else {
      rlang::abort(sprintf("Please report a bug. Unit setting for %s", col_units), class = "pknca_error_internal_unit_setting_bug")  # nocov
    }
  }
  for (pref_units in names(all_units$pref)) {
    current_unit_type <- attr(all_units$pref[[pref_units]], "unit_type")
    if (is.null(current_unit_type)) {
      # do nothing
    } else if (current_unit_type %in% "value") {
      # you can only set preferred units if you set original units, except for
      # preferred volume units, which have none:  they set the volume part of
      # the automatic volume and clearance units (see `pknca_units_table()`)
      original_unit_col <- gsub(x = pref_units, pattern = "_pref", replacement = "")
      if (pref_units != "volumeu_pref" &&
          !(original_unit_col %in% c(names(object$columns), names(object$units)))) {
        rlang::abort(
          sprintf("Preferred units may not be set unless original units are set: %s", pref_units),
          class = "pknca_error_pref_units_without_orig"
        )
      }
      object$units[[pref_units]] <- all_units$pref[[pref_units]]
    } else {
      rlang::abort(sprintf("Please report a bug. Preferred unit setting for %s", pref_units), class = "pknca_error_internal_pref_unit_setting_bug")  # nocov
    }
  }

  object
}

#' Select group column names by `level`
#'
#' Resolves the optional `level` argument for [nlme::getGroups()] methods on
#' PKNCA objects.  Character or factor `level` selects named columns (erroring
#' if any are absent); a positive numeric scalar selects `1:level`; any other
#' numeric `level` (zero, negative scalar, or vector) subsets `grpnames`
#' directly.
#'
#' @param grpnames Character vector of available group column names (or `NULL`,
#'   treated as empty)
#' @param level Optional group level specification (character, factor, or
#'   numeric)
#' @param error_class Condition class for missing character/factor levels
#' @param call Calling environment for error reporting
#' @returns Character vector of selected group column names
#' @keywords Internal
#' @noRd
select_group_levels <- function(grpnames,
                                level,
                                error_class,
                                call = rlang::caller_env()) {
  if (is.null(grpnames)) {
    grpnames <- character(0)
  }
  checkmate::assert_character(grpnames, any.missing = FALSE)
  checkmate::assert_string(error_class)
  if (missing(level)) {
    return(grpnames)
  }
  if (is.factor(level) || is.character(level)) {
    level <- as.character(level)
    if (any(!(level %in% grpnames))) {
      rlang::abort(
        sprintf(
          paste0(
            "Not all levels are listed in the group names. ",
            "Missing levels are: %s"
          ),
          paste(setdiff(level, grpnames), collapse = ", ")
        ),
        class = error_class,
        call = call
      )
    }
    grpnames <- level
  } else if (is.numeric(level)) {
    if (length(level) == 1 && !is.na(level) && level > 0) {
      grpnames <- grpnames[1:level]
    } else {
      grpnames <- grpnames[level]
    }
  }
  grpnames
}

#' Print the leading rows of a PKNCA object's data frame
#'
#' @param data A data frame to print
#' @param n Number of rows to show (see [utils::head()]).  Zero prints nothing;
#'   a negative value drops the last `abs(n)` rows, clamped at zero.
#' @param label Data description used in the header (e.g. `"concentration"`,
#'   `"dosing"`)
#' @param ... Additional arguments passed to [print.data.frame()]
#' @returns `NULL`, invisibly
#' @keywords Internal
#' @noRd
print_pknca_head <- function(data, n, label, ...) {
  checkmate::assert_data_frame(data)
  checkmate::assert_number(n, na.ok = FALSE)
  checkmate::assert_string(label)
  if (n != 0) {
    head_data <- utils::head(data, n = n)
    if (n >= nrow(data)) {
      cat(sprintf("\nData for %s:\n", label))
    } else {
      cat(sprintf("\nFirst %d rows of %s data:\n", nrow(head_data), label))
    }
    print.data.frame(head_data, ..., row.names = FALSE)
  }
  invisible(NULL)
}

#' Check whether an argument looks like an unrecognized column name
#'
#' Returns `TRUE` when `x` is a single non-`NA` character or factor string that
#' is not present in `col_names`.
#'
#' @param x Candidate column name or literal value.
#' @param col_names Character vector of column names in the input data.
#' @returns Logical scalar.
#' @keywords Internal
#' @noRd
is_missing_col_name <- function(x, col_names) {
  (is.character(x) || is.factor(x)) &&
    length(x) == 1L &&
    !is.na(x) &&
    !(as.character(x) %in% col_names)
}

#' Assert that `time.nominal` names a column in `data`
#'
#' @param time.nominal Candidate nominal time column name.
#' @param data The input data frame.
#' @param call Calling environment passed to [rlang::abort()].
#' @returns `time.nominal`, invisibly, or aborts with
#'   `pknca_error_timenominal_not_in_data`.
#' @keywords Internal
#' @noRd
assert_time_nominal_col <- function(time.nominal,
                                    data,
                                    call = rlang::caller_env()) {
  abort_check(
    checkmate::check_string(time.nominal, na.ok = FALSE),
    .var.name = "time.nominal",
    class = "pknca_error_timenominal_not_in_data",
    call = call
  )
  if (!(time.nominal %in% names(data))) {
    rlang::abort(
      sprintf(
        paste0(
          "time.nominal, if given, must be a column name in the input data ",
          "(not found: '%s')."
        ),
        time.nominal
      ),
      class = "pknca_error_timenominal_not_in_data",
      call = call
    )
  }
  invisible(time.nominal)
}

#' Print the nested group summary for a PKNCAconc or PKNCAdose object
#'
#' @param x A `PKNCAconc` or `PKNCAdose` object
#' @returns `x`, invisibly
#' @keywords Internal
#' @noRd
print_group_summary <- function(x) {
  cat("\n")
  grp <- getGroups(x)
  if (ncol(grp) > 0) {
    tmp_summary <- data.frame(
      Group.Name = names(grp),
      Count = 0
    )
    for (i in seq_len(ncol(grp))) {
      tmp_summary$Count[i] <- nrow(unique(grp[, 1:i, drop = FALSE]))
    }
    cat("Group summary:\n")
    names(tmp_summary) <- gsub("\\.", " ", names(tmp_summary))
    print.data.frame(tmp_summary, row.names = FALSE)
  } else {
    cat("No groups.\n")
  }
  invisible(x)
}
