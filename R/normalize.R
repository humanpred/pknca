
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
#' @param parameters character vector of parameter names to normalize. An empty
#'   vector returns no rows (data.frame method) or the results unchanged
#'   (PKNCAresults method).
#' @param suffix character value to add for the normalized parameter names
#' @return For a data.frame, a data.frame with one row for each row of the
#'   requested `parameters`, with the normalized values and units and the
#'   parameter names (`PPTESTCD`) extended with `suffix`.  The original rows
#'   are not included.  A requested parameter that is not in the results, or a
#'   group of the requested rows that is not in `norm_table`, is an error;
#'   filter the results first to normalize only some groups.  A normalized name
#'   (`parameters` with `suffix`) that is already in the results, is a
#'   registered parameter, or matches a column of the results, intervals, or
#'   groups is an error.  For a PKNCAresults object, the
#'   PKNCAresults object with those rows added to its results (the original
#'   rows are kept), and each normalized parameter recorded with its base
#'   parameter in its `normalized_parameters` element; the normalized
#'   parameters are kept by `as.data.frame(..., filter_requested = TRUE)`,
#'   summarized by `summary()` using their base parameter's summary
#'   instructions, and converted by [pknca_unit_conversion()] using the units
#'   and conversion factor of the nearest parameter in the normalization chain
#'   that has a row in `units`, divided by the recorded normalization unit(s)
#'   of any remaining step(s).  A normalization table without a `unit` column
#'   gives no unit for the normalized parameter, so [pknca_unit_conversion()]
#'   stops with `pknca_error_units_partial_missing` unless missing units are
#'   allowed (or `units` provides a row for the normalized parameter or a
#'   later parameter in the chain).  For sparse PK, the standard errors and
#'   degrees of freedom (`*_se`, `*_df`) are not normalized with their
#'   parameters, so a normalized sparse parameter is summarized without its
#'   standard error.  In the CDISC output
#'   (`as.data.frame(out_format = "cdisc")`), a normalized parameter has its
#'   PKNCA name as `PPTESTCD` and no `PPTEST`.
#' @export
normalize <- function(object, norm_table, parameters, suffix) {
  UseMethod("normalize", object)
}

#' @export
normalize.PKNCAresults <- function(object, norm_table, parameters, suffix) {
  data_obj <- as_PKNCAdata(object)
  dose <- as_PKNCAdose(object)
  extra_cols <- c(
    names(data_obj$intervals),
    dplyr::group_vars(object),
    dplyr::group_vars(as_PKNCAconc(object)),
    if (inherits(dose, "PKNCAdose")) dplyr::group_vars(dose)
  )
  norm_parameters <- normalize_results_df(
    object = as.data.frame(object),
    norm_table = norm_table,
    parameters = parameters,
    suffix = suffix,
    extra_taken = extra_cols
  )
  ret <- object
  ret$result <- rbind(object$result, norm_parameters)
  produced <- unique(norm_parameters$PPTESTCD)
  ret$normalized_parameters <- record_normalized_parameters(
    existing = object$normalized_parameters,
    parameters = parameters,
    suffix = suffix,
    produced = produced
  )
  ret$normalization_units <- record_normalization_units(
    existing = object$normalization_units,
    parameters = parameters,
    suffix = suffix,
    produced = produced,
    norm_table = norm_table
  )
  ret
}

# `object` without the rows that normalize() added and its record of them
drop_normalized_parameters <- function(object) {
  normalized <- object$result$PPTESTCD %in% names(object$normalized_parameters)
  object$result <- object$result[!normalized, , drop = FALSE]
  object$normalized_parameters <- NULL
  object$normalization_units <- NULL
  object
}

# Resolve a normalized parameter name back to its root base parameter
resolve_normalized_base <- function(parameter, normalized_parameters) {
  if (!is.null(normalized_parameters) &&
      parameter %in% names(normalized_parameters)) {
    unname(normalized_parameters[[parameter]])
  } else {
    parameter
  }
}

# Pairs of (base parameter, produced normalized parameter) that were added
matched_normalized_pairs <- function(parameters, suffix, produced) {
  if (length(produced) == 0L) {
    return(list(base = character(0), name = character(0)))
  }
  base_params <- unique(parameters)
  new_names <- paste0(base_params, suffix)
  keep <- new_names %in% produced
  list(base = base_params[keep], name = new_names[keep])
}

# Record the mapping from each produced normalized parameter name to its root
# base parameter name on a PKNCAresults object
record_normalized_parameters <- function(existing,
                                         parameters,
                                         suffix,
                                         produced) {
  pairs <- matched_normalized_pairs(
    parameters = parameters,
    suffix = suffix,
    produced = produced
  )
  if (length(pairs$name) == 0L) {
    return(existing)
  }
  roots <- vapply(
    X = pairs$base,
    FUN = resolve_normalized_base,
    FUN.VALUE = character(1),
    normalized_parameters = existing
  )
  new_map <- stats::setNames(unname(roots), pairs$name)
  if (is.null(existing)) {
    return(new_map)
  }
  c(existing[setdiff(names(existing), names(new_map))], new_map)
}

# Record the sequence of normalizer unit tables (one per chained normalization
# step, named by the parameter that step normalized, or NULL when no unit
# column was supplied) for each produced normalized parameter on a PKNCAresults
# object
record_normalization_units <- function(existing,
                                       parameters,
                                       suffix,
                                       produced,
                                       norm_table) {
  pairs <- matched_normalized_pairs(
    parameters = parameters,
    suffix = suffix,
    produced = produced
  )
  if (length(pairs$name) == 0L) {
    return(existing)
  }
  step_units <- if ("unit" %in% names(norm_table)) {
    group_cols <- setdiff(names(norm_table), c("normalization", "unit"))
    out <- norm_table[, c(group_cols, "unit"), drop = FALSE]
    row.names(out) <- NULL
    out
  } else {
    NULL
  }
  new_entries <- vector("list", length(pairs$name))
  names(new_entries) <- pairs$name
  for (i in seq_along(pairs$name)) {
    parent <- pairs$base[[i]]
    parent_steps <- if (!is.null(existing) && parent %in% names(existing)) {
      existing[[parent]]
    } else {
      list()
    }
    new_step <- stats::setNames(list(step_units), parent)
    new_entries[[i]] <- c(parent_steps, new_step)
  }
  if (is.null(existing)) {
    return(new_entries)
  }
  c(existing[setdiff(names(existing), names(new_entries))], new_entries)
}

# For each derived normalized parameter (one without its own row in `units`),
# find the nearest parameter in its normalization chain that has a row in
# `units` and the remaining normalizer unit steps after it.  Falls back to
# the root base parameter and full step list when no ancestor has a row.
resolve_normalization_unit_plan <- function(derived_params,
                                            normalized_parameters,
                                            normalization_units,
                                            units_params) {
  base_map <- stats::setNames(
    character(length(derived_params)),
    derived_params
  )
  step_map <- stats::setNames(
    vector("list", length(derived_params)),
    derived_params
  )
  for (param in derived_params) {
    all_steps <- if (!is.null(normalization_units)) {
      normalization_units[[param]]
    } else {
      NULL
    }
    ancestors <- names(all_steps)
    hits <- if (length(all_steps) > 0L && !is.null(ancestors)) {
      which(ancestors %in% units_params)
    } else {
      integer(0)
    }
    if (length(hits) > 0L) {
      idx <- max(hits)
      base_map[[param]] <- ancestors[[idx]]
      step_map[[param]] <- all_steps[seq.int(idx, length(all_steps))]
    } else {
      base_map[[param]] <- unname(normalized_parameters[[param]])
      step_map[param] <- list(all_steps)
    }
  }
  list(base = base_map, steps = step_map)
}

# Look up the normalizer unit for each row of `rows` from one recorded step
# table (a data.frame with optional group columns and a `unit` column, or NULL
# when the step had no units)
lookup_normalization_step_units <- function(rows, step) {
  n_rows <- nrow(rows)
  if (is.null(step)) {
    return(rep(NA_character_, n_rows))
  }
  step_group_cols <- setdiff(names(step), "unit")
  if (length(step_group_cols) == 0L) {
    return(rep(as.character(step$unit[[1L]]), n_rows))
  }
  if (!all(step_group_cols %in% names(rows))) {
    return(rep(NA_character_, n_rows))
  }
  joined <- pknca_join_keyed(
    x = as.data.frame(rows)[, step_group_cols, drop = FALSE],
    y = step,
    by = step_group_cols,
    relationship = "many-to-one",
    type = "left"
  )
  as.character(joined$unit)
}

# Divide each derived normalized parameter's PPORRESU (and PPSTRESU, when
# present) by its recorded normalizer unit steps in order; any step without a
# unit clears conversion_factor so missing-unit checks flag the parameter
apply_normalization_units <- function(result,
                                      derived_params,
                                      normalization_units) {
  if (length(derived_params) == 0L || nrow(result) == 0L) {
    return(result)
  }
  has_orresu <- "PPORRESU" %in% names(result)
  if (has_orresu && !is.character(result$PPORRESU)) {
    result$PPORRESU <- as.character(result$PPORRESU)
  }
  has_stresu <- "PPSTRESU" %in% names(result)
  if (has_stresu && !is.character(result$PPSTRESU)) {
    result$PPSTRESU <- as.character(result$PPSTRESU)
  }
  has_cf <- "conversion_factor" %in% names(result)
  pptestcd_chr <- as.character(result$PPTESTCD)
  for (param in derived_params) {
    idx <- which(pptestcd_chr == param)
    if (length(idx) == 0L) {
      next
    }
    steps <- if (!is.null(normalization_units)) {
      normalization_units[[param]]
    } else {
      NULL
    }
    if (length(steps) == 0L) {
      steps <- list(NULL)
    }
    rows <- result[idx, , drop = FALSE]
    for (step in steps) {
      step_u <- lookup_normalization_step_units(rows = rows, step = step)
      if (has_orresu) {
        result$PPORRESU[idx] <- pknca_units_quotient(
          result$PPORRESU[idx],
          step_u
        )
      }
      if (has_stresu) {
        result$PPSTRESU[idx] <- pknca_units_quotient(
          result$PPSTRESU[idx],
          step_u
        )
      }
      if (has_cf && anyNA(step_u)) {
        result$conversion_factor[idx[is.na(step_u)]] <- NA_real_
      }
    }
  }
  result
}

# Logical mask over rows of `intervals` whose shared key columns match `rows`
matched_intervals <- function(intervals, rows) {
  if (nrow(intervals) == 0L || nrow(rows) == 0L) {
    return(rep(FALSE, nrow(intervals)))
  }
  join_cols <- intersect(names(intervals), names(rows))
  if (length(join_cols) == 0L) {
    return(rep(TRUE, nrow(intervals)))
  }
  idx_col <-
    pknca_unique_names(
      existing_names = c(names(intervals), names(rows)),
      new_names = ".row_idx"
    )[[1L]]
  tagged <- intervals[, join_cols, drop = FALSE]
  tagged[[idx_col]] <- seq_len(nrow(intervals))
  kept <- semi_join_by_value(
    tagged,
    unique(rows[, join_cols, drop = FALSE]),
    by = join_cols
  )
  seq_len(nrow(intervals)) %in% kept[[idx_col]]
}

# Copy of a PKNCAresults object's intervals with logical columns for any
# normalized parameters present in its results, without modifying `$data` or
# the parameter registry
intervals_with_normalized <- function(object) {
  intervals <- as_PKNCAdata(object)$intervals
  norm_map <- object$normalized_parameters
  if (length(norm_map) == 0L || !is.data.frame(intervals)) {
    return(intervals)
  }
  res_df <- as.data.frame(object)
  for (norm_param in names(norm_map)) {
    base_param <- unname(norm_map[[norm_param]])
    norm_rows <- res_df[res_df$PPTESTCD %in% norm_param, , drop = FALSE]
    has_rows <- matched_intervals(intervals, norm_rows)
    base_requested <-
      base_param %in% names(intervals) && any(intervals[[base_param]])
    mask <- if (base_requested) {
      intervals[[base_param]] & has_rows
    } else {
      has_rows
    }
    intervals[[norm_param]] <- mask
  }
  intervals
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
  normalize_results_df(
    object = object,
    norm_table = norm_table,
    parameters = parameters,
    suffix = suffix
  )
}

# Normalize rows of a results data.frame; `extra_taken` names additional
# columns (such as interval and grouping columns on a PKNCAresults object)
# that normalized parameter names may not reuse
normalize_results_df <- function(object,
                                 norm_table,
                                 parameters,
                                 suffix,
                                 extra_taken = character(),
                                 call = rlang::caller_env()) {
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
      class = "pknca_error_norm_parameters_not_found",
      call = call
    )
  }
  # A normalized name that is already a parameter or a column of the results,
  # intervals, or groups would collide in results, wide output, or summaries
  new_names <- if (length(parameters) > 0L) {
    paste0(parameters, suffix)
  } else {
    character(0)
  }
  taken_names <- c(
    object$PPTESTCD,
    names(get.interval.cols()),
    names(object),
    extra_taken
  )
  taken <- unique(new_names[new_names %in% taken_names])
  if (length(taken) > 0L) {
    rlang::abort(
      paste(
        "The normalized parameter names are already parameter or column",
        "names; choose another suffix:",
        paste(taken, collapse = ", ")
      ),
      class = "pknca_error_norm_parameter_name_taken",
      call = call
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
        class = "pknca_error_norm_table_uncovered_groups",
        call = call
      )
    }
  }
  has_norm_unit <- "unit" %in% names(norm_table)

  if (length(norm_group_cols) > 0L) {
    norm_join <- norm_table[, norm_group_cols, drop = FALSE]
    extra_names <-
      pknca_unique_names(
        existing_names = c(names(df), names(norm_join)),
        new_names = c("normalization", "unit")
      )
    val_col <- extra_names[[1L]]
    unit_col <- extra_names[[2L]]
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
#'   single character value, or `NULL` when `object` has no unit columns
#'   (omitting the `unit` column gives no unit for the normalized parameter, so
#'   [pknca_unit_conversion()] stops with `pknca_error_units_partial_missing`
#'   unless missing units are allowed).
#' @param parameters Character vector of parameter names to normalize
#' @param suffix Suffix to add to the normalized parameter code names
#' @importFrom dplyr group_vars
#' @return The PKNCAresults object `object` with the normalized rows added to
#'   its results (see [normalize()]); the original rows are kept.
#' @export
normalize_by_col <- function(object, col, unit, parameters, suffix){
  assert_PKNCAresults(object)
  checkmate::assert_string(col)
  conc <- as_PKNCAconc(object)
  conc_df <- pknca_conc_table(conc)
  obj_conc_cols <- names(conc_df)
  if (!col %in% obj_conc_cols) {
    rlang::abort(
      sprintf(
        "Column %s not found in the PKNCAconc of the PKNCAresults object",
        col
      ),
      class = "pknca_error_norm_col_not_found"
    )
  }
  if (!is.null(unit) &&
      (length(unit) != 1L || (!is.character(unit) && !is.na(unit)))) {
    rlang::abort(
      "`unit` must be a single character string or `NULL`.",
      class = "pknca_error_norm_table_value"
    )
  }
  conc_groups <- pknca_conc_group_cols(conc)
  norm_table <- conc_df[, conc_groups, drop = FALSE]
  norm_table$normalization <- conc_df[[col]]
  if (!is.null(unit)) {
    if (!is.na(unit) && unit %in% obj_conc_cols) {
      norm_table$unit <- conc_df[[unit]]
    } else {
      norm_table$unit <- unit
    }
  }
  norm_table <- unique(norm_table)
  if (length(conc_groups) > 0L) {
    result_groups <- unique(
      as.data.frame(object)[, conc_groups, drop = FALSE]
    )
    norm_table <- semi_join_by_value(
      norm_table,
      result_groups,
      by = conc_groups
    )
    has_dup <- any(duplicated(norm_table[, conc_groups, drop = FALSE]))
  } else {
    has_dup <- nrow(norm_table) > 1L
  }
  if (has_dup) {
    rlang::abort(
      "There is at least one concentration group with multiple normalization values",
      class = "pknca_error_norm_multiple_values"
    )
  }
  normalize(object, norm_table, parameters, suffix)
}
