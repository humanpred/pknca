#' Handle NA values in the concentration measurements as requested by the user.
#'
#' NA concentrations (and their associated times) will be removed then the BLQ
#' values in the middle
#'
#' @inheritParams assert_conc_time
#' @inheritParams PKNCA.choose.option
#' @param \dots Additional items to add to the data frame
#' @param conc.na How to handle NA concentrations?  Either 'drop' or a number to
#'   impute.
#' @param check Run [assert_conc_time()]?
#' @returns The concentration and time measurements (data frame) filtered
#'   and cleaned as requested relative to NA in the concentration.
#' @family Data cleaners
#' @export
clean.conc.na <- function(conc, time, ...,
                          options=list(),
                          conc.na=NULL,
                          check=TRUE) {
  conc.na <- PKNCA.choose.option(name="conc.na", value=conc.na, options=options)
  if (check)
    assert_conc_time(conc, time)
  ret <- data.frame(conc, time, ...)
  if (conc.na %in% "drop") {
    # If it is set to "drop" then omit the NA concentrations
    ret <- ret[!is.na(conc), ]
  } else if (is.numeric(conc.na)) {
    ret$conc[is.na(conc)] <- conc.na
  } else {
    # This case should already have been captured by the PKNCA.options
    # call above.
    # nocov start
    rlang::abort(
      "Unknown how to handle conc.na",
      class = "pknca_error_unknown_conc_na"
    )
    # nocov end
  }
  ret
}

#' Handle BLQ values in the concentration measurements as requested by the user.
#'
#' @inheritParams assert_conc_time
#' @inheritParams PKNCA.choose.option
#' @param \dots Additional arguments passed to clean.conc.na
#' @param conc.blq How to handle a BLQ value that is between above LOQ values?
#'   See details for description.
#' @param conc.na How to handle NA concentrations.  (See [clean.conc.na()])
#' @param check Run [assert_conc_time()]?
#' @returns The concentration and time measurements (data frame) filtered and
#'   cleaned as requested relative to BLQ in the middle.
#'
#' @details `NA` concentrations (and their associated times) will be handled as
#'   described in [clean.conc.na()] before working with the BLQ values.  The
#'   method for handling NA concentrations can affect the output of which points
#'   are considered BLQ and which are considered "middle".  Values are
#'   considered BLQ if they are 0.
#'
#'   `conc.blq` can be set either a scalar indicating what should be done for
#'   all BLQ values or a list with elements either named "first", "middle" and "last" or "before.tmax" and "after.tmax"
#'   each set to a scalar.
#'
#' The meaning of each of the list elements is:
#' \describe{
#'   \item{first}{Values up to the first non-BLQ value.  Note
#'     that if all values are BLQ, this includes all values.}
#'   \item{middle}{Values that are BLQ between the first and last
#'     non-BLQ values.}
#'   \item{last}{Values that are BLQ after the last non-BLQ value}
#'   \item{before.tmax}{Values that are BLQ before the time at first maximum concentration}
#'   \item{after.tmax}{Values that are BLQ after the time at first maximum concentration}
#' }
#'
#' The valid settings for each are:
#' \describe{
#'   \item{"drop"}{Drop the BLQ values}
#'   \item{"keep"}{Keep the BLQ values}
#'   \item{a number}{Set the BLQ values to that number}
#' }
#'
#' @family Data cleaners
#' @export
clean.conc.blq <- function(conc, time,
                           ...,
                           options=list(),
                           conc.blq=NULL,
                           conc.na=NULL,
                           check=TRUE) {
  conc.blq <- PKNCA.choose.option(name="conc.blq", value=conc.blq, options=options)
  ret <- clean.conc.na(
    conc = conc, time = time, ...,
    options = options, conc.na = conc.na, check = check
  )
  # If all data has been excluded, then don't do anything
  if (nrow(ret) > 0) {
    blq_names <- names(conc.blq)
    needs_tfirst_tlast <- any(blq_names %in% c("first", "middle", "last"))
    needs_tmax <- any(blq_names %in% c("before.tmax", "after.tmax"))
    all_zero <- all(ret$conc == 0)
    if (needs_tfirst_tlast) {
      if (all_zero) {
        # Apply "first" BLQ rule to everything for tfirst/tlast.
        # tlast is set to tfirst + 1 as a sentinel that is guaranteed to be
        # greater than all values in ret$time (since tfirst = max(ret$time)).
        # It is only ever compared to ret$time (never used as an actual time
        # point), so the fact that it lies outside the observed time range is
        # intentional and harmless.
        tfirst <- max(ret$time)
        tlast <- tfirst + 1
      } else {
        tfirst <- pk.calc.tfirst(ret$conc, ret$time, check = FALSE)
        tlast <- pk.calc.tlast(ret$conc, ret$time, check = FALSE)
      }
    }
    if (needs_tmax) {
      if (all_zero) {
        # Apply "before.tmax" BLQ rule to everything for tmax
        tmax <- max(ret$time)
      } else {
        tmax <- pk.calc.tmax(ret$conc, ret$time, check = FALSE)
      }
    }

    # Depending on the specified argument perform the corresponding action
    for (i in seq_len(length(conc.blq))) {
      # Set the mask to apply the rule to
      time_type <- blq_names[i]
      if (is.null(time_type) && length(conc.blq) == 1) {
        # %in% 0 is used for BLQ checks throughout because BLQ concentrations
        # are set to exactly 0 by this function. Exact equality is
        # definitionally correct; a tolerance cannot be used because we do not
        # know what a "low" concentration may be in all situations.
        mask <- ret$conc %in% 0
      } else if (time_type == "first") {
        mask <- ret$time <= tfirst & ret$conc %in% 0
      } else if (time_type == "middle") {
        mask <- tfirst < ret$time & ret$time < tlast & ret$conc %in% 0
      } else if (time_type == "last") {
        mask <- tlast <= ret$time & ret$conc %in% 0
      } else if (time_type == "before.tmax") {
        mask <- ret$time < tmax & ret$conc %in% 0
      } else if (time_type == "after.tmax") {
        mask <- tmax <= ret$time & ret$conc %in% 0
      } else {
        # nocov start
        rlang::abort(
          "There is a bug in cleaning the conc.blq with position names",
          class = "pknca_error_internal_conc_blq_position"
        )
        # nocov end
      }
      # Choose the rule to apply
      this_rule <- unname(conc.blq)[[i]]

      if (this_rule %in% "keep") {
        # Do nothing
      } else if (this_rule %in% "drop") {
        ret <- ret[!mask, ]
      } else if (is.numeric(this_rule)) {
        ret$conc[mask] <- this_rule
      } else {
        # This case should already have been captured by the PKNCA.options
        # call above.
        # nocov start
        rlang::abort(
          sprintf(
            "Unknown how to handle conc.blq rule %s",
            as.character(this_rule)
          ),
          class = "pknca_error_unknown_conc_blq_rule"
        )
        # nocov end
      }
    }
  }
  ret
}

#' Encode each value of a profile column as an integer
#'
#' @param x A grouping vector or factor
#' @returns An integer for each element of `x`, equal for equal values, with
#'   every missing value (`NA` or `NaN`) coded `0L`
#' @keywords Internal
#' @noRd
profile_value_code <- function(x) {
  code <- match(x, unique(x))
  code[is.na(x)] <- 0L
  code
}

#' Assign each observation time to its dose profile
#'
#' A sample at a dose time is predose and ends the profile of the dose before
#' it.  Doses at or before the earliest sample time do not split the profile,
#' so a single dose at or before the first sample (or no dose times) keeps all
#' observations in one profile.
#'
#' @param time Numeric vector of observation times for one profile
#' @param time.dose Optional numeric vector of dose times (`NULL`, empty,
#'   unsorted, or containing `NA`)
#' @returns Integer vector the same length as `time` giving the dose profile
#'   index (starting at `0L`)
#' @keywords Internal
#' @noRd
blq_dose_profile <- function(time, time.dose) {
  if (
    is.null(time.dose) ||
      (is.logical(time.dose) && all(is.na(time.dose)))
  ) {
    return(rep(0L, length(time)))
  }
  abort_check(
    checkmate::check_numeric(time.dose),
    "time.dose",
    class = "pknca_error_blq_time_dose_invalid"
  )
  if (length(time) == 0L || all(is.na(time))) {
    return(rep(0L, length(time)))
  }
  doses <- sort(unique(time.dose[!is.na(time.dose)]))
  if (length(doses) == 0L) {
    return(rep(0L, length(time)))
  }
  cuts <- doses[doses > min(time, na.rm = TRUE)]
  if (length(cuts) == 0L) {
    return(rep(0L, length(time)))
  }
  findInterval(time, cuts, left.open = TRUE)
}

#' Validate a per-group dose-time data frame for BLQ profile cleaning
#'
#' @param time.dose Data frame with a numeric `time` column and grouping key
#'   columns matching names in `groups`
#' @param groups Named list of grouping columns for the concentration data
#' @returns List with `dose_time` (numeric) and `key_cols` (character)
#' @keywords Internal
#' @noRd
blq_validate_time_dose_df <- function(time.dose, groups) {
  if (!("time" %in% names(time.dose))) {
    rlang::abort(
      "time.dose data frame must contain a 'time' column",
      class = "pknca_error_blq_time_dose_invalid"
    )
  }
  dose_time <- time.dose$time
  if (is.logical(dose_time) && all(is.na(dose_time))) {
    dose_time <- rep(NA_real_, length(dose_time))
  }
  abort_check(
    checkmate::check_numeric(dose_time),
    "time.dose$time",
    class = "pknca_error_blq_time_dose_invalid"
  )
  key_cols <- setdiff(names(time.dose), "time")
  missing_cols <- setdiff(key_cols, names(groups))
  if (length(key_cols) == 0L || length(missing_cols) > 0L) {
    rlang::abort(
      "time.dose key columns must match names in groups",
      class = "pknca_error_blq_time_dose_invalid"
    )
  }
  list(dose_time = dose_time, key_cols = key_cols)
}

#' Split a per-group dose-time table by the group key of each profile
#'
#' Matches each key column directly by value with [match()], so numeric types
#' (integer and double), factors, character values, and `NA` versus `"NA"`
#' align across concentration and dosing tables without text-coercion
#' mismatches or paste collisions.
#'
#' @param time.dose Data frame with a numeric `time` column and one or more
#'   grouping columns also present in `groups`
#' @param groups Named list of grouping columns for the concentration data
#' @param rows_by_group List of integer row indices per concentration group
#' @returns A list the same length as `rows_by_group`, each element a numeric
#'   vector of dose times for that group (empty when the group has no doses)
#' @keywords Internal
#' @noRd
blq_group_doses <- function(time.dose, groups, rows_by_group) {
  checked <- blq_validate_time_dose_df(time.dose, groups)
  dose_time <- checked$dose_time
  key_cols <- checked$key_cols
  first_rows <- vapply(X = rows_by_group, FUN = "[[", FUN.VALUE = 1L, 1L)
  n_grp <- length(first_rows)
  grp_codes <- vector("list", length(key_cols))
  dose_codes <- vector("list", length(key_cols))
  keep_dose <- rep(TRUE, nrow(time.dose))
  for (k in seq_along(key_cols)) {
    nm <- key_cols[k]
    grp_vals <- groups[[nm]][first_rows]
    grp_uniq <- unique(grp_vals)
    grp_codes[[k]] <- match(grp_vals, grp_uniq)
    dose_code <- match(time.dose[[nm]], grp_uniq)
    keep_dose <- keep_dose & !is.na(dose_code)
    dose_codes[[k]] <- dose_code
  }
  if (!any(keep_dose)) {
    return(rep(list(numeric(0)), n_grp))
  }
  grp_key <- do.call(paste, grp_codes)
  dose_codes_kept <- lapply(X = dose_codes, FUN = "[", keep_dose)
  dose_key <- do.call(paste, dose_codes_kept)
  dose_by_key <- split(dose_time[keep_dose], dose_key)
  ret <- vector("list", n_grp)
  for (i in seq_len(n_grp)) {
    val <- dose_by_key[[grp_key[i]]]
    ret[[i]] <- if (is.null(val)) numeric(0) else val
  }
  ret
}

#' Apply the BLQ rules to each concentration-time and dose profile
#'
#' Splits observations into independent profiles by any columns in `groups`
#' and, when `time.dose` is supplied, further into dose profiles within each
#' group using `blq_dose_profile()`.  Each profile is sorted by `time` and
#' cleaned with [clean.conc.blq()] (`check = FALSE`) on its own, so whether a
#' BLQ concentration is first, middle, or last (or before or after Tmax)
#' depends only on its own dose profile.  Kept rows are returned in their
#' original input order with row names equal to their positions in the input.
#'
#' @inheritParams clean.conc.blq
#' @param time.dose Optional dose times:  `NULL` (no dose splitting), a numeric
#'   vector of dose times shared by every group, or a data frame with a numeric
#'   `time` column and grouping columns matching `groups` for per-group dose
#'   schedules.
#' @param groups Optional named list of grouping vectors (each the same length
#'   as `conc`).  `NULL` entries are ignored.  Non-`NULL` entries define
#'   profiles and are returned as columns after `conc` and `time`.
#' @returns The data frame from [clean.conc.blq()] across all profiles (columns
#'   `conc`, `time`, any non-`NULL` `groups`, and any `...` columns), with kept
#'   rows in input order and named by their input row indices.
#' @keywords Internal
#' @noRd
clean_conc_blq_by_profile <- function(
  conc,
  time,
  ...,
  time.dose = NULL,
  groups = NULL,
  conc.blq = NULL,
  conc.na = NULL,
  options = list()
) {
  if (is.null(groups)) {
    groups <- list()
  }
  groups <- groups[!vapply(X = groups, FUN = is.null, FUN.VALUE = TRUE)]
  extra <- list(...)
  cols <- c(groups, extra)
  existing_names <- c("conc", "time", names(cols))
  existing_names <- existing_names[!is.na(existing_names)]
  row_col <- pknca_unique_names(existing_names, ".row")[[1L]]

  if (length(conc) == 0L) {
    if (is.data.frame(time.dose)) {
      blq_validate_time_dose_df(time.dose, groups)
    } else {
      blq_dose_profile(numeric(0), time.dose)
    }
    return(
      do.call(
        clean.conc.blq,
        c(
          list(
            conc = conc,
            time = time,
            conc.blq = conc.blq,
            conc.na = conc.na,
            options = options,
            check = FALSE
          ),
          cols
        )
      )
    )
  }

  # Profiles are keyed by the integer code of each column's value so values
  # that would paste to the same label stay apart, with NA and NaN coded 0L.
  codes <- lapply(X = groups, FUN = profile_value_code)
  rows_by_group <-
    if (length(codes) == 0L) {
      list(seq_along(conc))
    } else {
      key <- do.call(paste, unname(codes))
      split(seq_along(conc), factor(key, levels = unique(key)))
    }

  doses_by_group <-
    if (is.data.frame(time.dose)) {
      blq_group_doses(time.dose, groups, rows_by_group)
    } else {
      NULL
    }

  pieces <- list()
  for (g in seq_along(rows_by_group)) {
    idx <- rows_by_group[[g]]
    group_doses <-
      if (is.data.frame(time.dose)) {
        doses_by_group[[g]]
      } else {
        time.dose
      }
    dose_id <- blq_dose_profile(time[idx], group_doses)
    sub_profiles <-
      if (length(unique(dose_id)) <= 1L) {
        list(idx)
      } else {
        unname(split(idx, dose_id))
      }
    for (sub_idx in sub_profiles) {
      sub_idx <- sub_idx[order(time[sub_idx])]
      pieces[[length(pieces) + 1L]] <-
        do.call(
          clean.conc.blq,
          c(
            list(
              conc = conc[sub_idx],
              time = time[sub_idx],
              conc.blq = conc.blq,
              conc.na = conc.na,
              options = options,
              check = FALSE
            ),
            lapply(X = cols, FUN = `[`, sub_idx),
            stats::setNames(list(sub_idx), row_col)
          )
        )
    }
  }
  ret <- do.call(rbind, pieces)
  ret <- ret[order(ret[[row_col]]), , drop = FALSE]
  rownames(ret) <- ret[[row_col]]
  ret[[row_col]] <- NULL
  ret
}
