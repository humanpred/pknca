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
#'   should be included (for the current exclusion test).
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
#'   intervals and run [pk.nca()] again.  A parameter that was calculated as
#'   `NA` or under a deprecated name counts as present, and intermediate
#'   parameters that were not requested in the intervals do not trigger the
#'   warning.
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
  # Check inputs
  group_rows <- NULL
  if (missing(mask) && !missing(FUN)) {
    # operate on one group at a time
    groupnames <- exclude_group_cols(object)
    group_rows <- dplyr::group_rows(
      dplyr::grouped_df(object[[dataname]], groupnames)
    )
    mask <- exclude_by_group(
      object = object,
      dataname = dataname,
      groupnames = groupnames,
      FUN = FUN,
      group_rows = group_rows
    )
    if (is.character(mask)) {
      reason <- mask
      mask <- !is.na(reason)
    }
  } else if (!xor(missing(mask), missing(FUN))) {
    rlang::abort("Either mask or FUN must be given (but not both).", class = "pknca_error_mask_or_fun")
  }
  if (!(length(reason) %in% c(1, nrow(object[[dataname]])))) {
    rlang::abort("reason must be a scalar or have the same length as the data.", class = "pknca_error_reason_length")
  } else if (!is.character(reason)) {
    rlang::abort("reason must be a character vector.", class = "pknca_error_reason_type")
  }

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
#' @param groupnames The columns that define the groups (see
#'   `exclude_group_cols()`)
#' @param group_rows Optional precomputed list of row index vectors from
#'   [dplyr::group_rows()]
#' @returns The values `FUN` returned, one per row of the data in the order of
#'   the data (a value of length one for a group is used for every row of it)
#' @keywords Internal
#' @noRd
exclude_by_group <- function(
  object,
  dataname,
  groupnames,
  FUN,
  group_rows = NULL
) {
  data <- object[[dataname]]
  if (is.null(group_rows)) {
    group_rows <- dplyr::group_rows(dplyr::grouped_df(data, groupnames))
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

# Format a character vector of parameter names for a warning message,
# shortening lists longer than `max_items`.
exclude_format_param_list <- function(params, max_items = 5L) {
  if (length(params) <= max_items) {
    paste(params, collapse = ", ")
  } else {
    sprintf(
      "%s, and %d more",
      paste(params[seq_len(max_items)], collapse = ", "),
      length(params) - max_items
    )
  }
}

# Interval matching key for rows of a results or intervals table, using full
# double precision on start/end when both columns are present.
exclude_interval_key <- function(data, key_cols) {
  if (all(c("start", "end") %in% key_cols)) {
    pknca_interval_window_key(data, setdiff(key_cols, c("start", "end")))
  } else {
    pknca_interval_group_key(data, key_cols)
  }
}

# Determine which result row indices `rows` were explicitly requested in the
# intervals specification (excluding intermediate calculation dependencies).
exclude_rows_requested <- function(object, rows) {
  if (length(rows) == 0L) {
    return(logical(0))
  }
  if (
    !inherits(object$data, "PKNCAdata") ||
      !is.data.frame(object$data$intervals) ||
      nrow(object$data$intervals) == 0L
  ) {
    return(rep(TRUE, length(rows)))
  }
  intervals <- intervals_with_normalized(object)
  data <- object$result
  all_param_cols <- union(
    setdiff(names(get.interval.cols()), c("start", "end")),
    names(object$normalized_parameters)
  )
  non_key_result_cols <- c(
    "PPTESTCD", "PPORRES", "PPANMETH",
    "PPORRESU", "PPSTRES", "PPSTRESU",
    object$columns$exclude
  )
  key_cols <- intersect(
    setdiff(names(data), non_key_result_cols),
    setdiff(names(intervals), all_param_cols)
  )
  cand_df <- data[rows, , drop = FALSE]
  cand_pptestcd <- as.character(cand_df$PPTESTCD)
  cand_params <- unique(cand_pptestcd)
  iv_keys <- NULL
  cand_keys <- NULL
  is_req <- logical(length(rows))
  for (p in cand_params) {
    if (!(p %in% names(intervals))) {
      next
    }
    req_iv <- which(intervals[[p]] %in% TRUE)
    if (length(req_iv) == 0L) {
      next
    }
    if (is.null(iv_keys)) {
      iv_keys <- exclude_interval_key(intervals, key_cols)
      cand_keys <- exclude_interval_key(cand_df, key_cols)
    }
    p_idx <- which(cand_pptestcd == p)
    is_req[p_idx] <- cand_keys[p_idx] %in% iv_keys[req_iv]
  }
  is_req
}

# Signal one warning for `exclude()` on a PKNCAresults object when a rule's
# judging parameter was not calculated in intervals that have unchecked
# requested results.
exclude_signal_missing_parameter <- function(
  missing_parameters,
  unchecked_parameters,
  n_missing_intervals,
  n_total_intervals
) {
  missing_text <- paste(missing_parameters, collapse = ", ")
  interval_word <- ngettext(n_total_intervals, "interval", "intervals")
  msg <-
    if (length(unchecked_parameters) == 0L) {
      sprintf(
        paste0(
          "Exclusion rule parameter %s was not calculated in %d of %d %s ",
          "(not present in the results). Request %s in the intervals and ",
          "run pk.nca() again."
        ),
        missing_text,
        n_missing_intervals,
        n_total_intervals,
        interval_word,
        missing_text
      )
    } else {
      param_word <- ngettext(
        length(missing_parameters),
        "Exclusion rule parameter %s was",
        "Exclusion rule parameters %s were"
      )
      sprintf(
        paste0(
          param_word,
          " not calculated in %d of %d %s, so %s could not be checked. ",
          "Request %s in the intervals and run pk.nca() again."
        ),
        missing_text,
        n_missing_intervals,
        n_total_intervals,
        interval_word,
        exclude_format_param_list(unchecked_parameters),
        missing_text
      )
    }
  rlang::warn(
    msg,
    class = "pknca_warning_exclude_parameter_missing",
    missing_parameters = missing_parameters,
    unchecked_parameters = unchecked_parameters,
    n_missing_intervals = n_missing_intervals,
    n_total_intervals = n_total_intervals
  )
}

# Check once per exclude() call on PKNCAresults whether any judging parameter
# declared in `pknca_judged_by` was not calculated where results need it.
exclude_warn_missing_parameters <- function(object, FUN, group_rows) {
  judged_by <- exclude_nca_judged_by(FUN)
  if (is.null(judged_by) || length(judged_by) == 0L) {
    return(invisible(NULL))
  }
  data <- object$result
  n_rows <- nrow(data)
  n_groups <- length(group_rows)
  if (n_rows == 0L || n_groups == 0L) {
    return(invisible(NULL))
  }

  judge_params <- names(judged_by)
  n_judges <- length(judge_params)
  renames <- parameter_renames()
  judge_aliases <- vector("list", n_judges)
  for (j in seq_len(n_judges)) {
    judge_aliases[[j]] <- parameter_and_deprecated_names(
      judge_params[j],
      renames = renames
    )
  }

  group_id <- integer(n_rows)
  group_id[unlist(group_rows, use.names = FALSE)] <-
    rep.int(seq_len(n_groups), lengths(group_rows))
  pptestcd <- as.character(data$PPTESTCD)

  present_mat <- matrix(FALSE, nrow = n_groups, ncol = n_judges)
  for (j in seq_len(n_judges)) {
    hit <- which(pptestcd %in% judge_aliases[[j]])
    if (length(hit) > 0L) {
      present_mat[group_id[hit], j] <- TRUE
    }
  }
  if (all(present_mat)) {
    return(invisible(NULL))
  }

  # When the rule only excludes its own judging parameter (as in
  # exclude_nca_by_param("x") without affected_parameters), warn if that
  # parameter does not appear anywhere in the results.
  is_self_only <-
    n_judges == 1L &&
      length(judged_by[[1L]]) > 0L &&
      all(judged_by[[1L]] %in% judge_aliases[[1L]])
  if (is_self_only && !any(present_mat[, 1L])) {
    exclude_signal_missing_parameter(
      missing_parameters = judge_params,
      unchecked_parameters = character(0),
      n_missing_intervals = n_groups,
      n_total_intervals = n_groups
    )
    return(invisible(NULL))
  }

  affected_aliases <- vector("list", n_judges)
  for (j in seq_len(n_judges)) {
    aff <- judged_by[[j]]
    affected_aliases[[j]] <- unique(
      c(aff, names(renames)[renames %in% aff])
    )
  }

  pporres <- data$PPORRES
  all_affected <- unique(unlist(affected_aliases, use.names = FALSE))
  cand_rows <- which(!is.na(pporres) & pptestcd %in% all_affected)
  if (length(cand_rows) == 0L) {
    return(invisible(NULL))
  }

  p_judges <- NULL
  if (n_judges == 1L) {
    cand_rows <- cand_rows[!present_mat[group_id[cand_rows], 1L]]
  } else {
    cand_ppt <- pptestcd[cand_rows]
    cand_params <- unique(cand_ppt)
    p_judges <- vector("list", length(cand_params))
    names(p_judges) <- cand_params
    has_any_judge <- logical(length(cand_rows))
    for (p in cand_params) {
      j_idx <- integer(0)
      for (j in seq_len(n_judges)) {
        if (p %in% affected_aliases[[j]]) {
          j_idx <- c(j_idx, j)
        }
      }
      p_judges[[p]] <- j_idx
      p_rows <- which(cand_ppt == p)
      p_gids <- group_id[cand_rows[p_rows]]
      any_pres <- logical(length(p_rows))
      for (j in j_idx) {
        any_pres <- any_pres | present_mat[p_gids, j]
      }
      has_any_judge[p_rows] <- any_pres
    }
    cand_rows <- cand_rows[!has_any_judge]
  }
  if (length(cand_rows) == 0L) {
    return(invisible(NULL))
  }

  cand_rows <- cand_rows[
    exclude_rows_requested(object = object, rows = cand_rows)
  ]
  if (length(cand_rows) == 0L) {
    return(invisible(NULL))
  }

  unchecked_parameters <- sort(unique(pptestcd[cand_rows]))
  missing_parameters <-
    if (n_judges == 1L) {
      judge_params
    } else {
      sort(unique(
        judge_params[unique(unlist(p_judges[unchecked_parameters]))]
      ))
    }
  exclude_signal_missing_parameter(
    missing_parameters = missing_parameters,
    unchecked_parameters = unchecked_parameters,
    n_missing_intervals = length(unique(group_id[cand_rows])),
    n_total_intervals = n_groups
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
