#' Combine PKNCAconc and PKNCAdose objects
#'
#' The function is inspired by `dplyr::full_join`, but it has different
#' semantics.
#'
#' @param o_conc a PKNCAconc object
#' @param o_dose a PKNCAdose object or `NA`
#' @param extra_cols_conc Additional columns to include in the concentration data
#' @returns A tibble with columns for the groups, "data_conc" (the concentration
#'   data), and "data_dose" (the dosing data).  If `is.na(o_dose)`, "data_dose"
#'   will be `NA`.
#' @family Combine PKNCA objects
#' @keywords Internal
#' @noRd
full_join_PKNCAconc_PKNCAdose <- function(o_conc, o_dose, extra_cols_conc = character()) {
  assert_PKNCAconc_class(o_conc)
  is_bootstrap <- !is.null(o_conc$bootstrap)
  if (identical(o_dose, NA)) {
    # Whether this matters depends on which parameters were requested, which is
    # only known where the intervals are; full_join_PKNCAdata() reports it.
    n_dose <- tibble::tibble(data_dose=list(NA))
  } else {
    assert_PKNCAdose(o_dose)
    n_dose <-
      prepare_PKNCAdose(
        o_dose,
        sparse = is_sparse_pk(o_conc),
        subject_col = conc_original_subject_col(o_conc)
      )
  }
  n_conc <- prepare_PKNCAconc(o_conc, extra_cols = extra_cols_conc)
  if (is_bootstrap && !identical(o_dose, NA)) {
    # Each bootstrap replicate inherits the group-level dosing of the original
    # subjects, keyed on the shared group columns and the replicate column.
    # A left join drops dose-only groups (treatments with no concentrations):
    # those groups were never bootstrapped, so a full join against the
    # replicate-crossed dose table would fabricate n_boot + 1 empty rows.
    replicate_col <- o_conc$bootstrap$replicate_col
    if (!(replicate_col %in% names(n_dose))) {
      replicates <- unique(n_conc[, replicate_col, drop = FALSE])
      n_dose <- tidyr::crossing(n_dose, replicates)
    }
    shared_groups <- intersect(names(n_conc), names(n_dose))
    return(
      pknca_join_keyed(
        x = n_conc,
        y = n_dose,
        by = shared_groups,
        relationship = "many-to-one",
        type = "left"
      )
    )
  }
  shared_groups <- intersect(names(n_conc), names(n_dose))
  if (length(shared_groups) > 0) {
    join_unify_factor_keys(n_conc, n_dose, by = shared_groups, join_fun = dplyr::full_join)
  } else {
    tidyr::crossing(n_conc, n_dose)
  }
}

# Verify that grouping columns of `o_dose` absent from `o_conc` do not create
# multiple dose groups for one concentration group.  Such unmatched keys would
# multiply rows when joining doses or trigger a misleading nonuniform-units
# error when building the units table.
assert_dose_join_keys <- function(o_conc, o_dose) {
  assert_PKNCAconc_class(o_conc)
  if (identical(o_dose, NA)) {
    return(invisible(NULL))
  }
  assert_PKNCAdose(o_dose)
  conc_groups <- pknca_conc_group_cols(o_conc)
  dose_groups <- dplyr::group_vars(o_dose)
  if (is_sparse_pk(o_conc)) {
    dose_groups <- setdiff(dose_groups, conc_original_subject_col(o_conc))
  }
  unmatched <- setdiff(dose_groups, conc_groups)
  if (length(unmatched) == 0L) {
    return(invisible(NULL))
  }
  shared <- intersect(dose_groups, conc_groups)
  dose_keys <- unique(as.data.frame(o_dose)[, dose_groups, drop = FALSE])
  is_ambiguous <-
    if (length(shared) == 0L) {
      nrow(dose_keys) > 1L
    } else {
      anyDuplicated(dose_keys[, shared, drop = FALSE]) > 0L
    }
  if (is_ambiguous) {
    rlang::abort(
      sprintf(
        paste(
          "Dose grouping column(s) not present in concentration groups (%s)",
          "produce multiple dose groups per concentration group.  Add the",
          "column(s) to the concentration groups or remove them from the dose",
          "groups."
        ),
        paste(unmatched, collapse = ", ")
      ),
      class = "pknca_error_dose_unmatched_groups"
    )
  }
  invisible(NULL)
}

# Is concentration input `x_input` needed by any parameter in `intervals`?
is_blocking_conc_input <- function(x_input, intervals) {
  length(uncalculable_without(intervals, x_input)) > 0L
}

#' Check for absent concentration or dosing inputs needed by `intervals`
#'
#' Report only the absent inputs that something actually needs, so that (for
#' example) a plasma analysis is not told about the sample volume it will
#' never use.
#' @keywords Internal
#' @noRd
check_pknca_absent_inputs <- function(conc, dose, intervals) {
  absent_conc <- absent_conc_inputs(conc)
  blocking_conc <-
    absent_conc[vapply(
      X = absent_conc,
      FUN = is_blocking_conc_input,
      intervals = intervals,
      FUN.VALUE = TRUE
    )]
  if (length(blocking_conc) > 0L) {
    blocking_args <- pknca_conc_input_args[blocking_conc]
    rlang::abort(
      sprintf(
        paste0(
          "No sample %s was given (see the %s %s to `PKNCAconc()`); ",
          "these parameters cannot be calculated: %s"
        ),
        paste(blocking_args, collapse = " or "),
        paste0("`", blocking_args, "`", collapse = " and "),
        ngettext(length(blocking_args), msg1 = "argument", msg2 = "arguments"),
        paste(uncalculable_without(intervals, blocking_conc), collapse = ", ")
      ),
      class = "pknca_error_missing_conc_input"
    )
  }
  missing_dose_params <-
    uncalculable_without(
      intervals,
      absent_dose_inputs(dose),
      route = if (identical(dose, NA)) "extravascular" else NULL
    )
  if (length(missing_dose_params) > 0L) {
    rlang::inform(
      sprintf(
        paste0(
          "Missing dosing information; these parameters will not be ",
          "calculated: %s"
        ),
        paste(missing_dose_params, collapse = ", ")
      ),
      class = "pknca_message_missing_dose"
    )
  }
  invisible(NULL)
}

#' Convert a PKNCAdata object into a data.frame for analysis
#'
#' The function is inspired by `dplyr::full_join`, but it has different
#' semantics.
#'
#' @param x The PKNCAdata object
#' @param check_inputs Check for absent concentration and dosing inputs needed
#'   by the requested parameters?  Set to `FALSE` for a subset of data whose
#'   full dataset was already checked (such as the unbound run of
#'   `pk_nca_frac_unbound()`).
#' @inheritParams full_join_PKNCAconc_PKNCAdose
#' @returns A tibble with columns the grouping variables, "data_conc" for
#'   concentration data, "data_dose" for dosing data, and "data_intervals" for
#'   intervals data.
#' @family Combine PKNCA objects
#' @keywords Internal
#' @noRd
full_join_PKNCAdata <- function(x, extra_conc_cols = character(),
                                check_inputs = TRUE) {
  checkmate::assert_flag(check_inputs)
  conc <- as_PKNCAconc(x)
  dose <- as_PKNCAdose(x)
  if (check_inputs) {
    check_pknca_absent_inputs(conc = conc, dose = dose, intervals = x$intervals)
  }
  conc_dose <- full_join_PKNCAconc_PKNCAdose(o_conc = conc, o_dose = dose, extra_cols_conc = extra_conc_cols)
  n_i <-
    prepare_PKNCAintervals(
      .dat=x$intervals,
      vars=setdiff(names(conc_dose), c("data_conc", "data_dose", "data_intervals"))
    )
  shared_groups <- intersect(names(conc_dose), names(n_i))
  if (length(shared_groups) > 0) {
    ret <- join_unify_factor_keys(conc_dose, n_i, by = shared_groups, join_fun = dplyr::full_join)
  } else {
    ret <- tidyr::crossing(conc_dose, n_i)
  }
  ret
}

#' Prepare a PKNCA object and drop unnecessary columns
#'
#' @param .dat The PKNCA object to prepare as a nested tibble
#' @param ...,.names_sep,.key Ignored
#' @return A nested tibble with a column named "data_conc" containing the
#'   concentration data and a column
#' @family Combine PKNCA objects
#' @keywords Internal
#' @noRd
prepare_PKNCA_general <- function(.dat, cols, exclude, group_cols, data_name, insert_if_missing=list()) {
  check_reserved_column_names(.dat)
  intermediate_group_cols <-
    if (length(group_cols) > 0) {
      paste0("group", seq_along(group_cols))
    } else {
      character(0)
    }
  data_no_exclude <-
    as.data.frame(.dat[
      is.na(normalize_exclude(.dat[[exclude]])),,
      drop=FALSE
    ])
  data_standard <-
    standardize_column_names(
      x=data_no_exclude,
      cols=cols,
      group_cols=group_cols,
      insert_if_missing=insert_if_missing
    )
  # data_conc is used since it is reserved, and it will be replaced on the next
  # line.
  as_nest <- tidyr::nest(data_standard, data_conc=!dplyr::all_of(intermediate_group_cols))
  names(as_nest)[names(as_nest) %in% "data_conc"] <- data_name
  ret <- restore_group_col_names(as_nest, group_cols=group_cols)
  ret
}

prepare_PKNCAconc_dense <- function(.dat, needed_cols, group_cols_selected) {
  ret <-
    prepare_PKNCA_general(
      .dat = pknca_conc_table(.dat),
      exclude=.dat$columns$exclude,
      cols=needed_cols,
      data_name="data_conc",
      group_cols=group_cols_selected
    )
  ret
}

prepare_PKNCAconc_sparse <- function(.dat, needed_cols, group_cols_selected) {
  needed_cols$subject <- .dat$columns$subject
  ret <-
    prepare_PKNCA_general(
      .dat = pknca_conc_table(.dat),
      exclude=.dat$columns$exclude,
      cols=needed_cols,
      data_name="data_sparse_conc",
      group_cols = group_cols_selected
    )
  # Generate the mean profile for non-sparse parameters
  ret$data_conc <- lapply(X = ret$data_sparse_conc, FUN = sparse_mean_profile)
  ret
}

# The arithmetic mean profile of one group's pooled samples (a data.frame with
# `conc`, `time`, and `subject`), with the LLOQ of each time when the samples
# have one:  the median of the LLOQs of its samples, so that a time whose mean
# the BLQ rule of sparse_mean() sets to zero (more than half of its samples
# BLQ) is below it.  A half-life method that needs the LLOQ (hl_method =
# "tobit") can then use the mean profile.  Missing LLOQs are ignored:  a time
# whose samples have none has an NA LLOQ, and when no sample has one, the
# profile has no LLOQ, as when none is given.
sparse_mean_profile <- function(data) {
  ret <- sparse_to_dense_pk(sparse_mean(as_sparse_pk(data)))
  if ("lloq" %in% names(data) && !all(is.na(data$lloq))) {
    # The samples as_sparse_pk() keeps
    measured <- data[!is.na(data$conc), , drop = FALSE]
    lloq_by_time <- tapply(measured$lloq, match(measured$time, ret$time), stats::median, na.rm = TRUE)
    ret$lloq <- as.numeric(lloq_by_time[as.character(seq_len(nrow(ret)))])
  }
  ret
}

prepare_PKNCAconc <- function(.dat, extra_cols = character()) {
  # Remove rows to be excluded from all calculations
  # Drop unnecessary column names
  needed_cols <-
    list(
      conc=.dat$columns$concentration,
      time=.dat$columns$time,
      time.nominal=.dat$columns$time.nominal,
      volume=.dat$columns[["volume"]],
      duration=.dat$columns$duration,
      include_half.life=.dat$columns$include_half.life,
      exclude_half.life=.dat$columns$exclude_half.life,
      lloq=.dat$columns$lloq,
      frac_unbound=.dat$columns$frac_unbound
    )
  needed_cols <- append(needed_cols, stats::setNames(nm = extra_cols))
  data_name <- getDataName(.dat)
  group_cols_selected <- pknca_conc_group_cols(.dat)
  if (is_sparse_pk(.dat)) {
    ret <-
      prepare_PKNCAconc_sparse(
        .dat=.dat,
        needed_cols=needed_cols,
        group_cols_selected=group_cols_selected
      )
  } else if (data_name == "data") {
    ret <-
      prepare_PKNCAconc_dense(
        .dat=.dat,
        needed_cols=needed_cols,
        group_cols_selected=group_cols_selected
      )
  } else {
    rlang::abort("Please report this as a bug: Invalid data_name", class = "pknca_error_internal_invalid_data_name")  # nocov
  }
  ret
}

#' @describeIn prepare_PKNCAconc Nest a PKNCAdose object
#'
#' @param sparse Is the data for sparse PK?
#' @param subject_col The column name indicating the subject identifier (to be
#'   dropped from groups with sparse PK)
#' @family Combine PKNCA objects
#' @keywords Internal
#' @noRd
prepare_PKNCAdose <- function(.dat, sparse, subject_col) {
  ret <- prepare_PKNCAdose_general(.dat)
  if (sparse && (length(subject_col) == 1) && (subject_col %in% names(ret))) {
    # Verify that all subjects in a group had the same data_dose and then drop
    # the subjects
    # ret_grp will have one column named "sparse_group_check" with one row per ID and all of the dosing information within a group and
    ret_grp <-
      tidyr::nest(
        ret,
        sparse_group_check=!setdiff(names(ret), c("data_dose", subject_col))
      )
    ret_grp$data_dose <- rep(list(NULL), nrow(ret_grp))
    for (current_row in seq_len(nrow(ret_grp))) {
      # Dosing information for all subjects are identical to the first subject
      all_match <-
        all(vapply(
          X=ret_grp$sparse_group_check[[current_row]]$data_dose,
          FUN=identical,
          y=ret_grp$sparse_group_check[[current_row]]$data_dose[[1]],
          FUN.VALUE = TRUE
        ))
      if (all_match) {
        # Drop the subject identifier from the dosing
        ret_grp$data_dose[[current_row]] <- ret_grp$sparse_group_check[[current_row]]$data_dose[[1]]
      } else {
        names_to_print <- setdiff(names(ret_grp), c("sparse_group_check", "data_dose"))
        msg_error_row <- name_value_text(ret_grp[current_row, names_to_print], collapse="; ")
        msg_error <-
          if (length(names_to_print) > 0) {
            paste(
              "Not all subjects have the same dosing information for this group: ",
              msg_error_row
            )
          } else {
            "Not all subjects have the same dosing information."
          }
        rlang::abort(
          sprintf(
            "With sparse PK, all subjects in a group must have the same dosing information.\n%s",
            msg_error
          ),
          class = "pknca_error_sparse_dose_mismatch"
        )
      }
    }
    ret <- ret_grp[, setdiff(names(ret_grp), "sparse_group_check")]
  }
  ret
}

#' @describeIn prepare_PKNCAconc Nest a PKNCAdose object
#' @family Combine PKNCA objects
#' @keywords Internal
#' @noRd
prepare_PKNCAdose_general <- function(.dat) {
  dose_col <- .dat$columns$dose
  time_col <- .dat$columns$time
  if (length(dose_col) == 0) dose_col <- NULL
  if (length(time_col) == 0) time_col <- NULL
  needed_cols <-
    list(
      dose=dose_col,
      time=time_col,
      time.nominal=.dat$columns$time.nominal,
      duration=.dat$columns$duration,
      route=.dat$columns$route
    )
  ret <-
    prepare_PKNCA_general(
      .dat=.dat$data,
      exclude=.dat$columns$exclude,
      cols=needed_cols,
      data_name="data_dose",
      group_cols=unlist(.dat$columns$groups),
      insert_if_missing=list(dose=NA, time=NA)
    )
  ret
}

#' @describeIn prepare_PKNCAconc Nest a PKNCAdose object
#' @noRd
#' @family Combine PKNCA objects
#' @keywords Internal
prepare_PKNCAintervals <- function(.dat, vars=character(0)) {
  check_reserved_column_names(.dat)
  .dat <- tibble::as_tibble(.dat)
  vars <- intersect(vars, names(.dat))
  if (length(vars) == 0) {
    as_nest <- tibble::tibble(data_intervals=list(.dat))
  } else {
    as_nest <- tidyr::nest(.dat, data_intervals=!dplyr::all_of(vars))
  }
  as_nest
}

#' Confirm that PKNCA reserved column names are not in a data.frame
#'
#' @param x A data.frame or similar object
#' @return NULL (generate an error if a reserved name is present)
#' @keywords Internal
#' @noRd
check_reserved_column_names <- function(x) {
  reserved_names <- c("data_conc", "data_dose", "data_intervals", "data_results")
  overlap <- intersect(reserved_names, names(x))
  if (length(overlap) > 0) {
    msg <-
      paste(
        ngettext(length(overlap), msg1="The column", msg2="The columns"),
        paste0("'", overlap, "'", collapse=", "),
        ngettext(length(overlap), msg1="is", msg2="are"),
        "reserved for internal use in PKNCA.  Change the",
        ngettext(length(overlap), msg1="name", msg2="names"),
        "and retry."
      )
    rlang::abort(msg, class = "pknca_error_reserved_column_names")
  }
}

#' Standardize column names and drop unnecessary columns from a data.frame or
#' tibble
#'
#' @param x The data.frame or tibble
#' @param cols A named list where the names are the standardized column names
#'   and the values are the original column names
#' @returns A data.frame or tibble with columns cleaned of unlisted columns and
#'   with names set to the expected names.
#' @noRd
#' @keywords Internal
standardize_column_names <- function(x, cols, group_cols=NULL, insert_if_missing=list()) {
  abort_check(
    checkmate::check_list(cols, names = "named"),
    .var.name = "cols",
    class = "pknca_error_standardize_cols_invalid"
  )
  # `.var.name` is kept here because the default would report `unlist(cols)`
  abort_check(
    checkmate::check_subset(unlist(cols), choices = names(x)),
    .var.name = "cols",
    class = "pknca_error_standardize_cols_invalid"
  )
  abort_check(
    checkmate::check_character(group_cols, null.ok = TRUE),
    .var.name = "group_cols",
    class = "pknca_error_standardize_group_cols_invalid"
  )
  if (!is.null(group_cols) && (length(group_cols) > 0)) {
    # Give a clear error message if group columns overlap
    mask_overlap_colvalues <- group_cols %in% unlist(cols)
    mask_overlap_colnames <- group_cols %in% names(cols)
    if (any(mask_overlap_colvalues)) {
      rlang::abort(
        sprintf(
          "group_cols must not overlap with other column names. Change the name of the following groups: %s",
          paste(group_cols[mask_overlap_colvalues], collapse = ", ")
        ),
        class = "pknca_error_group_cols_overlap_values"
      )
    }
    if (any(mask_overlap_colnames)) {
      rlang::abort(
        sprintf(
          "group_cols must not overlap with standardized column names. Change the name of the following groups: %s",
          paste(group_cols[mask_overlap_colnames], collapse = ", ")
        ),
        class = "pknca_error_group_cols_overlap_names"
      )
    }
    new_group_cols <- paste0("group", seq_along(group_cols))
  } else {
    new_group_cols <- NULL
  }
  cols_clean <- cols[!vapply(X = cols, FUN = is.null, FUN.VALUE = TRUE)]
  ret <-
    stats::setNames(
      # Keep only columns of interest
      x[, c(group_cols, unlist(cols_clean)), drop=FALSE],
      nm=c(new_group_cols, names(cols_clean))
    )
  for (current_nm in names(insert_if_missing)) {
    if (!(current_nm %in% names(ret))) {
      ret[[current_nm]] <- insert_if_missing[[current_nm]]
    }
  }
  ret
}

restore_group_col_names <- function(x, group_cols=NULL) {
  if (is.null(group_cols) || (length(group_cols) == 0)) {
    return(x)
  }
  new_group_cols <- paste0("group", seq_along(group_cols))
  if (!all(new_group_cols %in% names(x)))
    rlang::abort("missing intermediate group_cols names", class = "pknca_error_missing_group_cols")
  if (!all(names(x)[names(x) %in% new_group_cols] == new_group_cols))
    rlang::abort("Intermediate group_cols are out of order", class = "pknca_error_group_cols_order")
  names(x)[names(x) %in% new_group_cols] <- group_cols
  x
}
