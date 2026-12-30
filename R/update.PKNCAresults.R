#' Update existing PKNCAresults with new data
#'
#' The only thing that can change in the update is the concentration or dose
#' data. All other items (column definitions, etc) must remain the same.
#' Options not set in `data` are filled from the current [PKNCA.options()]
#' before comparing with the options used to compute `object`.  Date-time times
#' and intervals and `difftime` durations in `data` are converted to numeric as
#' in [pk.nca()] before comparing and are stored in the converted form.
#' Formulas are compared by their content, ignoring the environments in which
#' they were created, while the stored object keeps its original formulas.
#'
#' If more than the allowed settings change, then a full recalculation will
#' occur.  A full recalculation also occurs when the intervals request a
#' secondary parameter (see `vignette("v09-secondary-parameters")`), because
#' it reads results from another group:  a change to either group changes it.
#' Sparse results (`PKNCAconc(..., sparse = TRUE)`) are always fully
#' recalculated when the data change (signaling
#' `pknca_warning_full_recalculation`).
#'
#' This function is typically used with Shiny apps which may repeat analyses
#' with small changes (e.g. point exclusion).
#'
#' The rows that [normalize()] added are not recalculated:  `update()` drops
#' them with a warning (class `pknca_warning_update_normalized_dropped`); call
#' [normalize()] or [normalize_by_col()] again on the updated results.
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
  data_raw <- data
  is_datetime_input <- pknca_datetime_times(data_raw)$is_datetime
  user_options <- data$options
  data <- pknca_prepare_nca_data(data, warn = FALSE)
  data$options <- merge_pknca_options(options = user_options)
  # Keep the new data's own options (absent when empty) on every return path
  object$user_options <- if (length(user_options) > 0L) user_options else NULL
  old_data_cmp <- strip_formula_envs(object$data)
  new_data_cmp <- strip_formula_envs(data)
  if (identical(old_data_cmp, new_data_cmp)) {
    rlang::inform("No changes detected in data", class = "pknca_message_no_changes")
    return(object)
  }
  if (length(object$normalized_parameters) > 0L) {
    rlang::warn(
      paste0(
        "update() drops the normalized parameters (",
        paste(names(object$normalized_parameters), collapse = ", "),
        "); normalize the updated results again"
      ),
      class = "pknca_warning_update_normalized_dropped"
    )
    object <- drop_normalized_parameters(object)
  }
  if (
    !identical(
      strip_source_data(old_data_cmp),
      strip_source_data(new_data_cmp)
    )
  ) {
    rlang::warn(
      "Full recalculation: changes detected in data other than source concentration or dose data",
      class = "pknca_warning_full_recalculation"
    )
    return(pk.nca(data_raw))
  }
  if (is_sparse_pk(data)) {
    rlang::warn(
      "Full recalculation: sparse PK results are always recalculated in full",
      class = "pknca_warning_full_recalculation"
    )
    return(pk.nca(data_raw))
  }
  if (length(interval_requested_secondary(data$intervals)) > 0) {
    rlang::inform(
      "Full recalculation: secondary parameters read results from other groups",
      class = "pknca_message_full_recalculation_secondary"
    )
    return(pk.nca(data_raw))
  }
  # detect changed groups
  groups_changed <- find_changed_group(old = object$data, new = data)
  n_changed_dose <-
    if (is.null(groups_changed$dose)) 0L else nrow(groups_changed$dose)
  if ((nrow(groups_changed$conc) + n_changed_dose) == 0L) {
    # The data differ (e.g. group order) but no group's data did.
    rlang::inform(
      "No changes detected within any group; keeping existing results",
      class = "pknca_message_update_no_changes"
    )
    ret <- object
    ret$data <- data
    return(addProvenance(ret, replace = TRUE))
  }
  conc_changed <- filter_changed(
    as.data.frame(as_PKNCAconc(data)),
    changed = groups_changed
  )
  result_old_df_keep <- filter_old_results_keep(
    result_old_df = as.data.frame(object),
    data = data,
    groups_changed = groups_changed
  )
  if (nrow(conc_changed) == 0L) {
    # Only deletions occurred; no group remains to recalculate.
    if (nrow(result_old_df_keep) == 0L) {
      rlang::abort(
        "No NCA results remain after group deletion.",
        class = "pknca_error_no_results"
      )
    }
    ret <- object
    ret$data <- data
    ret$result <- result_old_df_keep
    return(addProvenance(ret, replace = TRUE))
  }
  intervals_changed <- filter_changed(data$intervals, changed = groups_changed)
  # insert the changed data into the old data as new data!  Intervals are
  # filtered too, so unchanged groups are neither recalculated nor warned
  # about for their missing concentration data.
  data_new <- data
  data_new$conc$data <- conc_changed
  if (inherits(as_PKNCAdose(data), "PKNCAdose")) {
    data_new$dose$data <- filter_changed(
      as.data.frame(as_PKNCAdose(data)),
      changed = groups_changed
    )
  }
  data_new$intervals <- intervals_changed
  # Compute kept interval columns from the full intervals (for example, an
  # imputation split on an unchanged group) so recalculated rows carry the same
  # interval columns and values as a full pk.nca() run.
  keep_cols <- interval_keep_cols(data)
  if (length(keep_cols) > 0L) {
    data_new$options["keep_interval_cols"] <- list(keep_cols)
  }
  if (is_datetime_input) {
    warn_changed_first_conc_reference(
      data = data,
      groups_changed = groups_changed
    )
  }
  result_new <- pk_nca_run(data_new)
  result_new_df <- as.data.frame(result_new)
  result_combined <- combine_updated_results(
    old_df = result_old_df_keep,
    new_df = result_new_df
  )
  if (nrow(result_combined) == 0L) {
    rlang::abort(
      paste(
        "No NCA results were calculated for any group;",
        "the warnings above say why for each group."
      ),
      class = "pknca_error_no_results"
    )
  }
  ret <- object
  ret$data <- data
  ret$result <- result_combined
  addProvenance(ret, replace = TRUE)
}

# Warn when a changed group has no included dose time and uses its first
# concentration as its date-time reference, matching pknca_datetime_reference()
# without re-warning for unchanged groups.
warn_changed_first_conc_reference <- function(data, groups_changed) {
  time_ref <- data$time_reference
  if (is.null(time_ref) || identical(as_PKNCAdose(data), NA)) {
    return(invisible(NULL))
  }
  first_conc_ref <-
    time_ref[time_ref$time_reference_type %in% "first_conc", , drop = FALSE]
  if (nrow(first_conc_ref) == 0L) {
    return(invisible(NULL))
  }
  changed_ref <- filter_changed(first_conc_ref, changed = groups_changed)
  if (nrow(changed_ref) == 0L) {
    return(invisible(NULL))
  }
  ref_groups <-
    setdiff(names(time_ref), c("time_reference", "time_reference_type"))
  pknca_warn_first_conc_reference(changed_ref[, ref_groups, drop = FALSE])
}

# Replace every formula's environment with emptyenv() so identical() compares
# formulas by content rather than by the environment in which they were
# created.  Returns a copy without altering the original object.
strip_formula_envs <- function(x) {
  if (rlang::is_formula(x)) {
    environment(x) <- emptyenv()
    return(x)
  }
  if (is.list(x) && !inherits(x, "POSIXlt")) {
    for (i in seq_along(x)) {
      el <- x[[i]]
      if (
        !is.null(el) &&
          (rlang::is_formula(el) || is.list(el) || !is.null(attributes(el)))
      ) {
        new_el <- strip_formula_envs(el)
        if (!identical(new_el, el)) {
          x[[i]] <- new_el
        }
      }
    }
  }
  attrs <- attributes(x)
  if (!is.null(attrs)) {
    for (nm in names(attrs)) {
      a <- attrs[[nm]]
      if (!is.null(a) && (rlang::is_formula(a) || is.list(a))) {
        new_a <- strip_formula_envs(a)
        if (!identical(new_a, a)) {
          attr(x, nm) <- new_a
        }
      }
    }
  }
  x
}

# remove the original data.frames from the source data to enable comparison for
# updates; keep the slot name ("data" vs "data_sparse") so dense and sparse
# objects still differ, replace per-group time_reference rows with a presence
# flag so date-time vs numeric still differs while a group's changed reference
# time or group addition/deletion stays incremental, and strip formula
# environments so identical() compares formulas by content
strip_source_data <- function(data) {
  assert_PKNCAdata(data)
  ret <- data
  # These are no longer valid PKNCAconc or PKNCAdose objects
  ret$conc[getDataName(ret$conc)] <- list(NULL)
  if (inherits(ret$dose, "PKNCAdose")) {
    ret$dose$data <- NULL
  }
  if (!is.null(ret$time_reference)) {
    ret$time_reference <- TRUE
  }
  strip_formula_envs(ret)
}

is_nested_group_changed <- function(data_old, data_new) {
  if (length(data_old) == 0L) {
    return(logical(0))
  }
  !mapply(
    FUN = identical,
    data_old,
    data_new,
    SIMPLIFY = TRUE,
    USE.NAMES = FALSE
  )
}

#' Find subject identifiers that have changes
#' @param old,new Two PKNCAconc, PKNCAdose, or PKNCAdata objects (must be the
#'   same class)
#' @returns A data.frame of groups that have changed (PKNCAconc or PKNCAdose) or
#'   a list of data.frames (PKNCAdata; `dose` is `NULL` when neither object has
#'   dose data)
#' @noRd
find_changed_group <- function(old, new) {
  if (!all(class(old) == class(new)))
    rlang::abort("old and new must be the same class", class = "pknca_error_find_changed_group_class_mismatch")
  if (inherits(old, "PKNCAdata")) {
    # Find subjects that changed (for PKNCAdata by going into conc and dose)
    dose_old <- as_PKNCAdose(old)
    dose_new <- as_PKNCAdose(new)
    changed_dose <-
      if (inherits(dose_old, "PKNCAdose") || inherits(dose_new, "PKNCAdose")) {
        find_changed_group(old = dose_old, new = dose_new)
      } else {
        NULL
      }
    list(
      conc = find_changed_group(old = as_PKNCAconc(old), new = as_PKNCAconc(new)),
      dose = changed_dose
    )
  } else {
    # Find subjects that changed (for PKNCAconc or PKNCAdose).  Group columns
    # match by value so differing factor levels do not prevent joining.
    group_col <- unlist(old$columns$groups, use.names = FALSE)
    old_df <- as.data.frame(old)
    new_df <- as.data.frame(new)
    if (length(group_col) == 0L) {
      changed <- !identical(
        tibble::as_tibble(old_df),
        tibble::as_tibble(new_df)
      )
      return(tibble::tibble(.rows = as.integer(changed)))
    }
    d_nest_old <-
      tidyr::nest(
        coerce_keys_as_character(
          old_df,
          cols = group_col,
          factors_only = TRUE
        ),
        data_old = !tidyr::all_of(group_col)
      )
    d_nest_new <-
      tidyr::nest(
        coerce_keys_as_character(
          new_df,
          cols = group_col,
          factors_only = TRUE
        ),
        data_new = !tidyr::all_of(group_col)
      )
    d_nest_combo <- dplyr::full_join(d_nest_old, d_nest_new, by = group_col)
    mask_changed_id <- is_nested_group_changed(
      data_old = d_nest_combo$data_old,
      data_new = d_nest_combo$data_new
    )
    # Find the unique set of groups that changed
    unique(d_nest_combo[mask_changed_id, group_col, drop = FALSE])
  }
}

# Retain rows of the old results whose groups remain in `data` and did not
# change in either concentration or dose data.
filter_old_results_keep <- function(result_old_df, data, groups_changed) {
  conc_new <- as_PKNCAconc(data)
  conc_new_df <- as.data.frame(conc_new)
  if (nrow(conc_new_df) == 0L || nrow(result_old_df) == 0L) {
    return(result_old_df[0, , drop = FALSE])
  }
  changed_ids <- filter_changed_row_ids(
    data = result_old_df,
    changed = groups_changed
  )
  keep_mask <- !(seq_len(nrow(result_old_df)) %in% changed_ids)
  keep_df <- result_old_df[keep_mask, , drop = FALSE]
  if (nrow(keep_df) == 0L) {
    return(keep_df)
  }
  group_cols <- intersect(
    unlist(conc_new$columns$groups, use.names = FALSE),
    names(keep_df)
  )
  if (length(group_cols) == 0L) {
    return(keep_df)
  }
  new_groups <- unique(conc_new_df[, group_cols, drop = FALSE])
  semi_join_by_value(keep_df, new_groups, by = group_cols)
}

filter_changed_row_ids <- function(data, changed) {
  if (nrow(data) == 0L) {
    return(integer(0))
  }
  # Find rows that are of interest from concentration or dose
  c(
    filter_changed_match_ids(data = data, changed = changed$conc),
    filter_changed_match_ids(data = data, changed = changed$dose)
  )
}

filter_changed <- function(data, changed) {
  matched_ids <- filter_changed_row_ids(data = data, changed = changed)
  data[seq_len(nrow(data)) %in% matched_ids, , drop = FALSE]
}

filter_changed_match_ids <- function(data, changed) {
  if (is.null(changed) || nrow(changed) == 0L || nrow(data) == 0L) {
    return(integer(0))
  }
  by_cols <- intersect(names(data), names(changed))
  if (length(by_cols) == 0L) {
    # Match all rows when there is no intersection in column names
    seq_len(nrow(data))
  } else {
    join_row_index(
      x = data,
      y = changed,
      by = by_cols,
      join_fun = dplyr::semi_join
    )
  }
}

# Combine retained old results and recalculated results column-safely while
# preserving row order (retained rows, then recalculated rows) and unifying
# factor levels across shared columns.
combine_updated_results <- function(old_df, new_df) {
  abort_check(
    checkmate::check_data_frame(old_df),
    .var.name = "old_df",
    class = "pknca_error_update_results_not_df"
  )
  abort_check(
    checkmate::check_data_frame(new_df),
    .var.name = "new_df",
    class = "pknca_error_update_results_not_df"
  )
  if (nrow(old_df) == 0L) {
    return(new_df)
  }
  if (nrow(new_df) == 0L) {
    return(old_df)
  }
  shared_cols <- intersect(names(old_df), names(new_df))
  unified <- unify_factor_join_keys(old_df, new_df, by = shared_cols)
  combined <- dplyr::bind_rows(unified$x, unified$y)
  # The recalculated rows have the columns of a full pk.nca() on the new data,
  # so their order leads.  When the retained rows have every column of the
  # recalculated rows and more (a column the new data no longer gives), the
  # retained rows' order, which bind_rows() keeps, places those columns.
  new_is_strict_subset <-
    all(names(new_df) %in% names(old_df)) &&
    !all(names(old_df) %in% names(new_df))
  if (!new_is_strict_subset) {
    col_order <- c(names(new_df), setdiff(names(old_df), names(new_df)))
    combined <- combined[, col_order, drop = FALSE]
  }
  combined
}
