#' Exclude data points or results from calculations or summarization.
#'
#' @param object The object to exclude data from.
#' @param reason The reason to add as a reason for exclusion.
#' @param mask A logical vector or numeric index of values to exclude (see
#'   details).
#' @param FUN A function to operate on the data (one group at a time) to select
#'   reasons for exclusions (see details).
#' @returns The object with updated information in the exclude column. The
#'   exclude column will contain the `reason` if `mask` or `FUN` indicate.  If a
#'   previous reason for exclusion was given, then subsequent reasons for
#'   exclusion will be added to the first with a semicolon space ("; ")
#'   separator.
#'
#' @details Only one of `mask` or `FUN` may be given.  If `FUN` is given, it
#'   will be called with two arguments:  a data.frame (or similar object) that
#'   consists of a single group of the data and the full object (e.g. the
#'   PKNCAconc object), `FUN(current_group, object)`, and it must return a
#'   logical vector equivalent to `mask` or a character vector with the reason
#'   text given when data should be excluded or `NA_character_` when the data
#'   should be included (for the current exclusion test).  If `reason` is also
#'   given when `FUN` returns a character vector, `reason` is still validated,
#'   the reasons returned by `FUN` are recorded, and a
#'   `pknca_warning_exclude_reason_unused` warning is signaled.  When the
#'   object's data have zero rows, `FUN` is not called and the object is
#'   returned unchanged (without requiring `reason`).
#'
#'   On a `PKNCAresults` object, exclusions on a reference interval's parameter
#'   propagate to any secondary parameters (such as bioavailability, renal
#'   clearance, or parameter ratios) that reference it, with a reason naming the
#'   reference parameter and interval.
#'
#'   When `FUN` is a built-in NCA exclusion rule (see [exclude_nca] and
#'   [exclude_nca_by_param()]) applied to a `PKNCAresults` object, `exclude()`
#'   checks once across all intervals whether any non-missing requested result
#'   that the rule can exclude lacked the parameter(s) the rule reads to judge
#'   it (or, for `exclude_nca_by_param()` with its default
#'   `affected_parameters`, whether that parameter is absent from the results
#'   altogether).  If so, it signals a single warning of class
#'   `pknca_warning_exclude_parameter_missing` (with `missing_parameters`,
#'   `unchecked_parameters`, `n_missing_intervals`, and `n_total_intervals`
#'   fields) naming the missing parameter(s), the interval count, and the
#'   unchecked parameter(s), and advising that you request them in the
#'   intervals and run [pk.nca()] again, or keep them when filtering the
#'   results.  A parameter that was calculated as `NA` or under a deprecated
#'   name counts as present, and intermediate parameters that were not
#'   requested in the intervals do not trigger the warning.
#' @examples
#' myconc <- PKNCAconc(data.frame(subject=1,
#'                                time=0:6,
#'                                conc=c(1, 2, 3, 2, 1, 0.5, 0.25)),
#'                     conc~time|subject)
#' exclude(myconc,
#'         reason="Carryover",
#'         mask=c(TRUE, rep(FALSE, 6)))
#' @export
#' @family Result exclusions
#' @importFrom dplyr "%>%"
exclude <- function(object, reason, mask, FUN)
  UseMethod("exclude")

#' @describeIn exclude The general case for data exclusion
#' @export
exclude.default <- function(object, reason, mask, FUN) {
  dataname <- getDataName(object)
  n_rows <- nrow(object[[dataname]])
  # Check inputs
  group_rows <- NULL
  reason_given <- !missing(reason)
  if (missing(mask) && !missing(FUN)) {
    if (reason_given) {
      assert_exclude_reason(reason, n_rows)
    }
    # operate on one group at a time
    groupnames <- exclude_group_cols(object)
    group_rows <- dplyr::group_rows(
      dplyr::grouped_df(object[[dataname]], groupnames)
    )
    mask <- exclude_by_group(
      object = object,
      dataname = dataname,
      FUN = FUN,
      group_rows = group_rows
    )
    if (is.character(mask)) {
      if (reason_given) {
        rlang::warn(
          paste0(
            "`reason` is not used when `FUN` returns character ",
            "exclusion reasons."
          ),
          class = "pknca_warning_exclude_reason_unused"
        )
      }
      reason <- mask
      mask <- !is.na(reason)
    } else if (!reason_given && length(mask) == 0L) {
      reason <- character(0)
    }
  } else if (!xor(missing(mask), missing(FUN))) {
    rlang::abort(
      "Either mask or FUN must be given (but not both).",
      class = "pknca_error_mask_or_fun"
    )
  }
  assert_exclude_reason(reason, n_rows)

  if (!("exclude" %in% names(object$columns))) {
    rlang::abort("object must have an exclude column specified.", class = "pknca_error_no_exclude_col")
  } else if (!(object$columns$exclude %in% names(object[[dataname]]))) {
    rlang::abort(
      sprintf(
        "exclude column must exist in object[['%s']].",
        dataname
      ),
      class = "pknca_error_exclude_col_missing"
    )
  }
  # Make a scalar reason a vector
  if (length(reason) == 1)
    reason <- rep(reason, length(mask))
  # Find the original value of the 'exclude' column.
  orig <- object[[dataname]][[object$columns$exclude]]
  if (length(mask) != length(orig)) {
    rlang::abort("mask must match the length of the data.", class = "pknca_error_mask_length")
  }
  # No current value for exclude
  mask.none <- orig %in% c(NA, "")
  # Replace the empty value with the reason
  mask.one <- mask & mask.none
  # Add the new reason to an existing reason
  mask.multiple <- mask & (!mask.one)
  ret <- orig
  if (any(mask.one)) {
    ret[mask.one] <- reason[mask.one]
  }
  if (any(mask.multiple)) {
    ret[mask.multiple] <- paste(ret[mask.multiple], reason[mask.multiple], sep="; ")
  }
  ret_object <- object
  ret_object[[dataname]][,object$columns$exclude] <- ret
  if (inherits(ret_object, "PKNCAresults")) {
    ret_object <- propagate_secondary_exclusions(ret_object)
    if (!missing(FUN)) {
      exclude_warn_missing_parameters(
        object = object,
        FUN = FUN,
        group_rows = group_rows
      )
    }
  }
  ret_object
}

# Validate `reason` for exclude.default(): character scalar or one per row.
assert_exclude_reason <- function(reason, n_rows, call = rlang::caller_env()) {
  if (!(length(reason) %in% c(1L, n_rows))) {
    rlang::abort(
      "reason must be a scalar or have the same length as the data.",
      class = "pknca_error_reason_length",
      call = call
    )
  } else if (!is.character(reason)) {
    rlang::abort(
      "reason must be a character vector.",
      class = "pknca_error_reason_type",
      call = call
    )
  }
  invisible(reason)
}

# The columns that exclude() with `FUN` calls the rule once for each
# combination of:  the groups and, in results, the interval (`start`, `end`,
# and the interval columns the results keep, see interval_keep_cols())
exclude_group_cols <- function(object) {
  keep_cols <- if (inherits(object, "PKNCAresults")) interval_keep_cols(object$data) else NULL
  unique(c(
    names(getGroups(object)),
    intersect(names(object[[getDataName(object)]]), c("start", "end", keep_cols))
  ))
}

#' Call an exclusion function on each group of an object's data
#'
#' The groups are those of [dplyr::grouped_df()], so a missing group value is
#' its own group.  `FUN` is called outside of any dplyr verb so that the
#' conditions it signals reach the caller with their classes and fields (a
#' grouped `dplyr::mutate()` collects warnings and signals one summary warning
#' in their place).
#'
#' @inheritParams exclude
#' @param dataname The name of the data.frame within `object`
#' @param group_rows Precomputed list of row index vectors from
#'   [dplyr::group_rows()]
#' @returns The values `FUN` returned, one per row of the data in the order of
#'   the data (a value of length one for a group is used for every row of it)
#' @keywords Internal
#' @noRd
exclude_by_group <- function(
  object,
  dataname,
  FUN,
  group_rows
) {
  data <- object[[dataname]]
  if (nrow(data) == 0L) {
    return(logical(0))
  }
  ret <- rep(NA, nrow(data))
  for (current_rows in group_rows) {
    current_value <- FUN(as.data.frame(data[current_rows, , drop = FALSE]), object)
    if (length(current_value) == 1) {
      current_value <- rep(current_value, length(current_rows))
    } else if (length(current_value) != length(current_rows)) {
      rlang::abort(
        sprintf(
          "The exclusion function must return one value or one value per row of the group; it returned %d values for a group of %d rows.",
          length(current_value), length(current_rows)
        ),
        class = "pknca_error_exclude_fun_length"
      )
    }
    ret[current_rows] <- current_value
  }
  ret
}

# Signal one warning for `exclude()` on a PKNCAresults object when a rule's
# judging parameter is not in the results of intervals that need it.
exclude_signal_missing_parameter <- function(
  missing_parameters, unchecked_parameters,
  n_missing_intervals, n_total_intervals
) {
  n_miss <- length(missing_parameters)
  n_unch <- length(unchecked_parameters)
  unch_text <- if (n_unch <= 5L) {
    paste(unchecked_parameters, collapse = ", ")
  } else {
    paste0(paste(unchecked_parameters[1:5], collapse = ", "),
      ", and ", n_unch - 5L, " more")
  }
  detail <- if (n_unch == 0L) {
    ""
  } else {
    paste0(", so ", unch_text, " could not be checked")
  }
  pronoun <- ngettext(n_miss, "it", "them")
  rlang::warn(
    sprintf(
      paste0(
        "Exclusion rule %s %s %s not in the results of %d of %d %s%s. ",
        "Request %s in the intervals and run pk.nca() again, ",
        "or keep %s when filtering the results."
      ),
      ngettext(n_miss, "parameter", "parameters"),
      paste(missing_parameters, collapse = ", "),
      ngettext(n_miss, "is", "are"),
      n_missing_intervals, n_total_intervals,
      ngettext(n_total_intervals, "interval", "intervals"),
      detail, pronoun, pronoun
    ),
    class = "pknca_warning_exclude_parameter_missing",
    missing_parameters = missing_parameters,
    unchecked_parameters = unchecked_parameters,
    n_missing_intervals = n_missing_intervals,
    n_total_intervals = n_total_intervals
  )
}

# Check once per exclude() call on PKNCAresults whether any judging parameter
# declared in `pknca_judged_by` is absent from intervals that need it.
exclude_warn_missing_parameters <- function(object, FUN, group_rows) {
  judged_by <- exclude_nca_judged_by(FUN)
  data <- object$result
  n_rows <- nrow(data)
  n_groups <- length(group_rows)
  if (length(judged_by) == 0L || n_rows == 0L || n_groups == 0L) {
    return(invisible(NULL))
  }
  judge_params <- names(judged_by)
  n_judges <- length(judge_params)
  renames <- parameter_renames()
  group_id <- integer(n_rows)
  group_id[unlist(group_rows, use.names = FALSE)] <-
    rep.int(seq_len(n_groups), lengths(group_rows))
  pptestcd <- as.character(data$PPTESTCD)

  judge_aliases <- lapply(
    judge_params, parameter_and_deprecated_names, renames = renames
  )
  present <- matrix(FALSE, nrow = n_groups, ncol = n_judges)
  for (j in seq_len(n_judges)) {
    present[group_id[pptestcd %in% judge_aliases[[j]]], j] <- TRUE
  }
  if (all(present)) return(invisible(NULL))

  # Self-only rule (e.g. exclude_nca_by_param("x")): warn when absent everywhere
  if (
    n_judges == 1L && length(judged_by[[1L]]) > 0L &&
      all(judged_by[[1L]] %in% judge_aliases[[1L]]) && !any(present[, 1L])
  ) {
    exclude_signal_missing_parameter(
      judge_params, character(0), n_groups, n_groups
    )
    return(invisible(NULL))
  }

  affected_aliases <- lapply(
    judged_by, parameter_and_deprecated_names, renames = renames
  )
  judgeable <- logical(n_rows)
  checked <- logical(n_rows)
  for (j in seq_len(n_judges)) {
    hit <- pptestcd %in% affected_aliases[[j]]
    judgeable <- judgeable | hit
    checked <- checked | (hit & present[group_id, j])
  }
  is_hl_cond <- isTRUE(attr(FUN, "pknca_halflife_conditional", exact = TRUE))
  cond_used_params <- character(0)
  if (is_hl_cond) {
    for (g in which(!present[, 1L])) {
      rows_g <- group_rows[[g]]
      extra_g <- exclude_nca_halflife_used_deps(data[rows_g, , drop = FALSE])
      if (length(extra_g) > 0L) {
        hit_g <- pptestcd[rows_g] %in% extra_g
        judgeable[rows_g[hit_g]] <- TRUE
        cond_used_params <- union(cond_used_params, extra_g)
      }
    }
  }
  cand_rows <- which(!is.na(data$PPORRES) & judgeable & !checked)
  if (length(cand_rows) == 0L) return(invisible(NULL))

  iv <- if (inherits(object$data, "PKNCAdata")) object$data$intervals else NULL
  if (is.data.frame(iv) && nrow(iv) > 0L) {
    all_params <- setdiff(names(get.interval.cols()), c("start", "end"))
    cand_params <- unique(pptestcd[cand_rows])
    norm_params <- object$normalized_parameters
    iv_names <- names(iv)
    iv_keep <- iv_names[
      iv_names %in% c(cand_params, unname(unlist(norm_params)))
    ]
    if (length(iv_keep) == 0L && !any(cand_params %in% names(norm_params))) {
      return(invisible(NULL))
    }
    row_col <- pknca_unique_names(c(names(data), names(iv)), ".pknca_row")[[1L]]
    sub_obj <- object
    sub_obj$data$intervals <- iv[
      , union(setdiff(names(iv), all_params), iv_keep), drop = FALSE
    ]
    sub_obj$result <- data[cand_rows, , drop = FALSE]
    sub_obj$result[[row_col]] <- cand_rows
    cand_rows <- unique(
      as.data.frame(sub_obj, filter_requested = TRUE)[[row_col]]
    )
    if (length(cand_rows) == 0L) return(invisible(NULL))
  }

  unchecked <- sort(unique(pptestcd[cand_rows]))
  missing_mask <- logical(n_judges)
  for (j in seq_len(n_judges)) {
    missing_mask[j] <-
      any(unchecked %in% affected_aliases[[j]]) ||
      (is_hl_cond && j == 1L && any(unchecked %in% cond_used_params))
  }
  exclude_signal_missing_parameter(
    sort(unique(judge_params[missing_mask])), unchecked,
    length(unique(group_id[cand_rows])), n_groups
  )
  invisible(NULL)
}

#' Set the exclude parameter on an object
#'
#' This function adds the exclude column to an object.  To change the
#' exclude value, use the [exclude()] function.
#'
#' @param object The object to set the exclude column on.
#' @param exclude The column name to set as the exclude value.
#' @param dataname The name of the data.frame within the object to add the
#'   exclude column to.
#' @returns The object with an exclude column and attribute
setExcludeColumn <- function(object, exclude = NULL, dataname = "data") {
  add.exclude <- FALSE
  if (missing(exclude) || is.null(exclude)) {
    # Exclude is not provided.
    if ("exclude" %in% names(object$columns)) {
      # If exclude is already given, then do nothing.
    } else {
      add.exclude <- TRUE
    }
  } else if ("exclude" %in% names(object$columns)) {
    # If exclude is already in the object, then make sure it matches
    # (and do nothing).
    if (!(object$columns$exclude == exclude)) {
      rlang::abort("exclude is already set for the object.", class = "pknca_error_exclude_already_set")
    }
  } else {
    # If exclude is not already in the object and it is given, then add
    # the column.
    add.exclude <- TRUE
  }
  if (add.exclude) {
    if (missing(exclude) || is.null(exclude)) {
      # Generate the column name
      exclude <-
        setdiff(c("exclude", paste0("exclude.", max(names(object[[dataname]])))),
                names(object[[dataname]]))[1]
      object[[dataname]][[exclude]] <- rep(NA_character_, nrow(object[[dataname]]))
    } else if (nrow(object[[dataname]]) == 0) {
      object[[dataname]][[exclude]] <- rep(NA_character_, nrow(object[[dataname]]))
    } else if (!(exclude %in% names(object[[dataname]]))) {
      rlang::abort(
        sprintf(
          paste0(
            "exclude, if given, must be a column name in the input data ",
            "(not found: '%s')."
          ),
          exclude
        ),
        class = "pknca_error_exclude_not_in_data"
      )
    } else {
      if (is.factor(object[[dataname]][[exclude]])) {
        object[[dataname]][[exclude]] <- as.character(object[[dataname]][[exclude]])
      } else if (is.logical(object[[dataname]][[exclude]]) &&
                 all(is.na(object[[dataname]][[exclude]]))) {
        object[[dataname]][[exclude]] <- rep(NA_character_, nrow(object[[dataname]]))
      } else if (!is.character(object[[dataname]][[exclude]])) {
        rlang::abort(
          "exclude column must be character vector or something convertible to character without loss of information.",
          class = "pknca_error_exclude_not_character"
        )
      }
    }
    object$columns$exclude <- exclude
  }
  object
}

#' Normalize the exclude column by setting blanks to NA
#'
#' @param object The object to extract the exclude column from
#' @returns The exclude vector where `NA` indicates not to exclude and anything
#'   else indicates to exclude.
normalize_exclude <- function(object) {
  dataname <- getDataName(object)
  if (is.null(dataname)) {
    ret <- object
  } else {
    ret <- object[[dataname]][[object$columns$exclude]]
  }
  mask_blank <- ret %in% ""
  if (any(mask_blank)) {
    ret[mask_blank] <- NA
  }
  ret
}
