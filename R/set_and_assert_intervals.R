#'  Set Intervals
#'
#'  Takes in two objects, the PKNCAdata object and the proposed intervals.
#'  It will then check that the intervals are valid, given the data object.
#'  If the intervals are valid, it will set them in the object, completed as
#'  [PKNCAdata()] completes them (see [check.interval.specification()]):  a
#'  parameter that the intervals do not name is added as a column that does not
#'  request it.
#'  When the units table of the object is the one [PKNCAdata()] builds (see
#'  [pknca_units_table()]), a requested parameter that has no row in it, such
#'  as one registered with [add.interval.col()] after the object was built,
#'  gets its rows.  A units table given to [PKNCAdata()], or a built one that
#'  was edited, is kept as it is.
#'  It will return the data object with the intervals set.
#'
#'  With date-time data, `start` and `end` may be date-times; they are kept
#'  as given and converted to numeric time relative to each group's time
#'  reference by [pk.nca()] (see the "Date-time input" section of
#'  [PKNCAdata()]).
#'  
#' @param data PKNCAdata object
#' @param intervals Proposed intervals
#' @returns The data object with the intervals set.
#'   
#' @export
set_intervals <- function(data, intervals) {
  checkmate::assert_data_frame(intervals)
  checkmate::assert_class(data, classes = "PKNCAdata")
  data$intervals <-
    validate_intervals(
      intervals = intervals,
      data = data,
      coerce = FALSE,
      allow_empty = TRUE,
      expand = TRUE
    )
  data$units <- set_intervals_units(data)

  data
}

# The units table of `data` with rows for each requested parameter that has
# none, when the table is the one PKNCAdata() builds; any other table is kept
# as given.  A table is the built one when rebuilding it gives the same rows
# for the parameters it has, and every parameter it lacks was registered after
# the package was loaded (a table missing a parameter of the package's own was
# given or edited).
set_intervals_units <- function(data) {
  units <- data$units
  if (is.null(units) || nrow(data$intervals) == 0) {
    return(units)
  }
  param_cols <- intersect(setdiff(names(get.interval.cols()), c("start", "end")), names(data$intervals))
  is_requested <-
    vapply(
      X = param_cols,
      FUN = function(x) any(!(data$intervals[[x]] %in% c(NA, FALSE))),
      FUN.VALUE = TRUE
    )
  missing_params <- setdiff(param_cols[is_requested], units$PPTESTCD)
  if (length(missing_params) == 0) {
    return(units)
  }
  rebuilt <- pknca_units_table(data)
  if (is.null(rebuilt) || !identical(names(rebuilt), names(units))) {
    return(units)
  }
  package_params <- get("interval.cols_package", envir = .PKNCAEnv)
  lacking <- setdiff(rebuilt$PPTESTCD, units$PPTESTCD)
  if (any(lacking %in% package_params)) {
    return(units)
  }
  if (!units_tables_equal(rebuilt[rebuilt$PPTESTCD %in% units$PPTESTCD, , drop = FALSE], units)) {
    return(units)
  }
  rbind(units, rebuilt[rebuilt$PPTESTCD %in% missing_params, , drop = FALSE])
}

# Do two units tables with the same columns have the same rows, in any order?
units_tables_equal <- function(x, y) {
  if (nrow(x) != nrow(y)) {
    return(FALSE)
  }
  x_sorted <- x[do.call(order, unname(as.list(x))), , drop = FALSE]
  y_sorted <- y[do.call(order, unname(as.list(y))), , drop = FALSE]
  rownames(x_sorted) <- NULL
  rownames(y_sorted) <- NULL
  isTRUE(all.equal(x_sorted, y_sorted, check.attributes = FALSE))
}

#'  Assert Intervals
#'
#'  Verifies that an interval definition is valid for a PKNCAdata object.
#'  Valid means that intervals are a data.frame (or data.frame-like object)
#'  with `start` and `end` columns (missing either raises
#'  `pknca_error_interval_missing_cols`), and that the column names are the
#'  groupings of the PKNCAconc part of the PKNCAdata object, one of the NCA
#'  parameters allowed (i.e. `names(get.interval.cols())`), or a column named
#'  by the `keep_interval_cols` option (from `data$options` or
#'  [PKNCA.options()]).
#'  The column that the `impute` setting of the PKNCAdata object names (see
#'  [get_impute_method()]) is also allowed, and it must be a character column,
#'  or a `pknca_error_interval_impute_not_character` error is raised.
#'  An `interval_id` identifies one interval:  rows that share it may differ
#'  only in the parameters they request (and `impute`), not in `start`, `end`,
#'  or the groups, or a `pknca_error_secondary_id_conflict` error is raised.
#'  The `<parameter>_ref_vary` columns (see [interval_add_secondary()]) must
#'  name group columns of the concentration data other than the subject, or a
#'  `pknca_error_secondary_ref_vary_invalid` error is raised.
#'  Interval AUC and AUMC parameters (`aucint.*`, `aumcint.*`, `aucivint.*`,
#'  `aumcivint.*`) and any parameter derived from them cannot be requested on a
#'  row whose `end` is `Inf`:  requesting one raises
#'  `pknca_error_aucint_infinite_end` naming the non-interval parameter to use
#'  instead (or asking for a finite interval end when none exists).
#'  It will return the intervals argument unchanged, or it will raise an error.
#'  
#' @param intervals Proposed intervals
#' @param data PKNCAdata object
#' @returns The intervals argument unchanged, or it will raise an error.
#'   
#' @export
assert_intervals <- function(intervals, data) {
  checkmate::assert_data_frame(intervals)
  checkmate::assert_class(data, classes = "PKNCAdata")
  validate_intervals(
    intervals = intervals,
    data = data,
    coerce = FALSE,
    allow_empty = TRUE,
    expand = FALSE
  )
}

# Validate an interval specification through one ordered pipeline:
#   1. Input structure (coerce non-data.frame or assert data.frame; check data)
#   2. Data-context checks when `data` is supplied (allowed columns, required
#      start/end, impute column type, non-NA and date-time/numeric bounds,
#      interval_id uniqueness, _ref_vary group columns, finite end for
#      interval AUCs, deprecation and basis-consistency warnings, sparse-only
#      refusal)
#   3. Empty-row refusal when `allow_empty` is FALSE
#   4. Standalone start/end checks when `data` is NULL (required start/end,
#      non-NA bounds before type check so logical NA keeps NA errors, numeric
#      or date-time types)
#   5. Early return when empty or `expand` is FALSE; otherwise specification
#      completion (default column filling and value checks, standalone bound
#      checks when `data` is NULL, secondary linkage checks,
#      nothing-calculated warning, column ordering)
validate_intervals <- function(intervals,
                               data = NULL,
                               impute = NULL,
                               coerce = is.null(data),
                               allow_empty = !is.null(data),
                               expand = is.null(data),
                               warn = TRUE) {
  checkmate::assert_flag(coerce)
  checkmate::assert_flag(allow_empty)
  checkmate::assert_flag(expand)
  checkmate::assert_flag(warn)
  if (coerce) {
    if (!is.data.frame(intervals)) {
      # Warn and let as.data.frame() error if coercion fails.
      if (warn) {
        rlang::warn(
          "Interval specification must be a data.frame",
          class = "pknca_warning_interval_not_df"
        )
      }
      intervals <- as.data.frame(intervals)
    }
  } else {
    checkmate::assert_data_frame(intervals)
  }
  if (!is.null(data)) {
    checkmate::assert_class(data, classes = "PKNCAdata")
  }
  if (is.null(impute)) {
    impute <-
      if (is.null(data)) {
        NA_character_
      } else {
        data$impute %||% NA_character_
      }
  }

  if (!is.null(data)) {
    assert_interval_allowed_cols(intervals, data)
    assert_interval_required_cols(intervals)
    assert_impute_columns_character(intervals, impute = data$impute)
    assert_interval_times_for_data(intervals, data)
    assert_interval_col_logical(intervals)
    assert_interval_ids_identify_one(intervals, impute = data$impute)
    assert_interval_ref_vary(intervals, as_PKNCAconc(data))
    assert_interval_auc_finite_end(intervals)
    if (warn) {
      warn_interval_parameters(intervals, data)
    }
    assert_interval_sparse_only(intervals, data)
  }

  if (nrow(intervals) == 0 && !allow_empty) {
    rlang::abort(
      "interval specification has no rows",
      class = "pknca_error_interval_no_rows"
    )
  }

  if (is.null(data)) {
    assert_interval_required_cols(intervals)
    assert_interval_start_end_no_na(intervals)
    assert_interval_start_end_type(intervals)
  }

  if (nrow(intervals) == 0 || !expand) {
    return(intervals)
  }

  interval_cols <- get.interval.cols()
  intervals <- check_interval_col_values(intervals, interval_cols)
  if (is.null(data)) {
    assert_interval_spec_bounds(intervals)
  }
  intervals <- check_interval_secondary_cols(intervals, impute = impute)
  if (warn) {
    warn_interval_nothing_calculated(intervals, interval_cols)
  }
  intervals[,
    c(names(interval_cols), setdiff(names(intervals), names(interval_cols))),
    drop = FALSE
  ]
}

# Confirm that every column in `intervals` is an allowed group, parameter,
# linkage, imputation, or kept column for `data`.
assert_interval_allowed_cols <- function(intervals, data) {
  keep_interval_cols <-
    PKNCA.choose.option(
      name = "keep_interval_cols",
      value = NULL,
      options = data$options
    )
  allowed_columns <-
    c(
      names(getGroups.PKNCAdata(data)),
      names(get.interval.cols()),
      impute_column_names(data$impute),
      "conc_above",
      "time.above",
      "impute",
      "tau",
      "interval_id",
      "interval_time_kind",
      paste0(secondary_parameter_names(), "_ref"),
      ref_vary_col(secondary_parameter_names()),
      keep_interval_cols
    )
  invalid_columns <- setdiff(names(intervals), allowed_columns)
  if (length(invalid_columns) > 0) {
    # A renamed parameter gets a pointer to its new name instead of a bare
    # rejection
    renamed <- c(f = "f.inf.obs")
    hints <- renamed[intersect(names(renamed), invalid_columns)]
    # A name of the form <rule prefix>.<parameter> says why the rule makes no
    # such parameter
    refusals <- parameter_rule_refusals(invalid_columns)
    hint_text <-
      paste(
        c(
          "",
          sprintf("'%s' is now named '%s'.", names(hints), hints),
          refusals
        ),
        collapse = "  "
      )
    err_class <-
      c(
        if (length(refusals) > 0) "pknca_error_parameter_rule_ineligible",
        "pknca_error_invalid_interval_columns"
      )
    rlang::abort(
      sprintf(
        "The following columns in 'intervals' are not allowed: %s%s",
        paste(invalid_columns, collapse = ", "),
        hint_text
      ),
      class = err_class
    )
  }
  invisible(intervals)
}

# Check interval start and end bounds against `data` (non-NA before type check
# so bare logical NA keeps NA errors, then date-time or numeric bounds).
assert_interval_times_for_data <- function(intervals, data) {
  assert_interval_start_end_no_na(intervals)
  assert_interval_start_end_type(intervals)
  if (is_datetime_date(intervals$start) || is_datetime_date(intervals$end)) {
    assert_interval_times_datetime(intervals, data)
  } else {
    assert_interval_times_numeric(intervals)
  }
  invisible(intervals)
}

# Emit deprecation and parameter-basis consistency warnings for requested
# interval parameters.
warn_interval_parameters <- function(intervals, data) {
  # Name only what the specification itself asks for, not the dependencies it
  # drags in, so that the user is told about the columns they wrote
  requested <- interval_requested_params(intervals, expand = FALSE)
  warn_deprecated_sparse_parameters(requested)
  warn_deprecated_renamed_parameters(requested)
  # Parameters that no single context gives together
  warn_inconsistent_interval_parameters(
    intervals,
    route = intervals_route_classes(
      intervals, as_PKNCAdose(data), as_PKNCAconc(data)
    )
  )
  invisible(intervals)
}

# Refuse sparse-only parameters when `data` is not sparse PK.  Deprecated names
# are exempt because they were skipped for dense data before deprecation.
assert_interval_sparse_only <- function(intervals, data) {
  if (is_sparse_pk(data)) {
    return(invisible(intervals))
  }
  refusable <-
    setdiff(sparse_only_params(), names(deprecated_sparse_parameters))
  requested_sparse_only <-
    intersect(refusable, interval_requested_params(intervals))
  if (length(requested_sparse_only) > 0) {
    n_req <- length(requested_sparse_only)
    msg <- paste0(
      "%s only calculated for sparse PK; give `sparse = TRUE` to ",
      "`PKNCAconc()` or drop %s from the intervals: %s"
    )
    subject_text <-
      ngettext(
        n_req,
        msg1 = "This parameter is",
        msg2 = "These parameters are"
      )
    pronoun_text <- ngettext(n_req, msg1 = "it", msg2 = "them")
    rlang::abort(
      sprintf(
        msg,
        subject_text,
        pronoun_text,
        paste(requested_sparse_only, collapse = ", ")
      ),
      class = "pknca_error_sparse_only_parameter"
    )
  }
  invisible(intervals)
}

# The column names the `impute` setting of a PKNCAdata object can make the
# imputation column:  the setting itself when it is a name, else none.
impute_column_names <- function(impute) {
  if (length(impute) != 1 || is_impute_empty(impute)) {
    character(0)
  } else {
    as.character(impute)
  }
}

# Stop unless the imputation column that get_impute_method() would read is a
# character column; the generic "impute" column is held to the same rule.
assert_impute_columns_character <- function(intervals, impute) {
  impute <- if (is.null(impute)) NA_character_ else impute
  impute_col <- get_impute_column(intervals = intervals, impute = impute)
  if (!is.null(impute_col) && !is_impute_column_valid(intervals[[impute_col]])) {
    rlang::abort(
      sprintf(
        "The imputation column '%s' in the intervals data.frame must be a character column",
        impute_col
      ),
      class = "pknca_error_interval_impute_not_character"
    )
  }
  invisible(intervals)
}

# Map an interval-AUC parameter to its non-interval counterpart when one is
# registered and valid for an infinite interval end; otherwise return NA.
# Historical aliases (such as aucint.last.dose -> aucint.last,
# aucivpbextint.last -> aucivpbext.int.last, f.int.obs -> f.int.inf.obs)
# resolve through their canonical parameter name first.
interval_auc_base_param <- function(param, all_intervals, finite_only, int_params) {
  canonical <- all_intervals[[param]]$historical_of %||% param
  candidate <- sub("au(m?)c(iv)?int\\.", "au\\1c\\2", canonical)
  candidate <- sub("\\.ivint\\.", ".iv.", candidate)
  candidate <- sub("\\.int\\.", ".", candidate)
  if (!identical(candidate, canonical) &&
      (candidate %in% names(all_intervals)) &&
      !(candidate %in% finite_only) &&
      !(candidate %in% int_params)) {
    candidate
  } else {
    NA_character_
  }
}

# Named character vector of every registered interval-AUC/AUMC parameter and
# every parameter calculated from one (see parameter_basis_aucs()), mapping each
# name to its base parameter for an infinite end (or NA when none exists).
# Cached until the registry changes.
interval_auc_params <- function(route = NULL) {
  if (!is.null(route)) {
    route <- match.arg(route, choices = pknca_routes())
  }
  all_intervals <- get.interval.cols()
  route_key <- route %||% ".all"
  cached <-
    interval_cols_cache_get(
      "interval_auc_params",
      all_intervals,
      key = route_key
    )
  if (!is.null(cached)) {
    return(cached)
  }
  roots <- interval_auc_calc_params()
  # auc_basis_families() already holds the named roots; only the others (the
  # historical aliases and parameters registered with the same function) are
  # searched here
  families <- auc_basis_families(route = route)
  families <- families[intersect(roots, names(families))]
  other_roots <- setdiff(roots, names(families))
  families <-
    c(
      families,
      stats::setNames(
        lapply(X = other_roots, FUN = parameter_deps_for_route, route = route),
        other_roots
      )
    )
  basis <- parameter_basis_aucs(families, route = route)
  found <- sort(names(basis))
  finite_only <- finite_interval_params(interval_aucs = FALSE, route = route)
  value <-
    vapply(
      X = stats::setNames(nm = found),
      FUN = interval_auc_base_param,
      all_intervals = all_intervals,
      finite_only = finite_only,
      int_params = found,
      FUN.VALUE = NA_character_
    )
  interval_cols_cache_set(
    "interval_auc_params",
    value,
    all_intervals,
    key = route_key
  )
  value
}

# Stop when any interval row with `end == Inf` requests an interval-AUC/AUMC
# parameter or a parameter derived from one.
assert_interval_auc_finite_end <- function(intervals) {
  if (nrow(intervals) == 0 || !("end" %in% names(intervals))) {
    return(invisible(intervals))
  }
  # as.numeric() drops units and difftime classes and gives POSIXct seconds,
  # all of which keep Inf
  inf_rows <- (as.numeric(pknca_interval_bound_number(intervals$end)) == Inf) %in% TRUE
  if (!any(inf_rows)) {
    return(invisible(intervals))
  }
  int_map <- interval_auc_params()
  candidates <- intersect(names(intervals), names(int_map))
  if (length(candidates) == 0) {
    return(invisible(intervals))
  }
  offending <- character(0)
  for (p in candidates) {
    col <- intervals[[p]]
    if (is.logical(col) && any(col[inf_rows] %in% TRUE)) {
      offending <- c(offending, p)
    }
  }
  if (length(offending) > 0) {
    bases <- unname(int_map[offending])
    lines <-
      ifelse(
        is.na(bases),
        sprintf("  %s: give the interval a finite end", offending),
        sprintf("  %s: use %s instead", offending, bases)
      )
    rlang::abort(
      paste0(
        "Interval AUC parameters cannot be used when `end` is `Inf`:\n",
        paste(lines, collapse = "\n")
      ),
      class = "pknca_error_aucint_infinite_end"
    )
  }
  invisible(intervals)
}
