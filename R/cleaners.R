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
  # Prep it as a data frame
  ret <- data.frame(conc, time, ...)
  if (conc.na %in% "drop") {
    # If it is set to "drop" then omit the NA concentrations
    ret <- ret[!is.na(conc),]
  } else if (is.numeric(conc.na)) {
    ret$conc[is.na(conc)] <- conc.na
  } else {
    # This case should already have been captured by the PKNCA.options
    # call above.
    rlang::abort("Unknown how to handle conc.na", class = "pknca_error_unknown_conc_na")  # nocov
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
  conc.na <- PKNCA.choose.option(name="conc.na", value=conc.na, options=options)
  if (check) {
    assert_conc_time(conc, time)
  }
  # Handle NA concentrations and make the data frame
  ret <- clean.conc.na(conc, time, ..., conc.na=conc.na, check=FALSE)
  # If all data has been excluded, then don't do anything
  if (nrow(ret) > 0) {
    tfirst <- pk.calc.tfirst(ret$conc, ret$time, check=FALSE)
    tlast <- pk.calc.tlast(ret$conc, ret$time, check=FALSE)
    tmax <- pk.calc.tmax(ret$conc, ret$time, check=FALSE)

    # If all measurements are BLQ
    if (all(ret$conc == 0)){
      # Apply "first" BLQ rule to everything for tfirst/tlast.
      # tlast is set to tfirst + 1 as a sentinel that is guaranteed to be
      # greater than all values in ret$time (since tfirst = max(ret$time)).
      # It is only ever compared to ret$time (never used as an actual time
      # point), so the fact that it lies outside the observed time range is
      # intentional and harmless.
      tfirst <- max(ret$time)
      tlast <- tfirst + 1

      # Apply "before.tmax" BLQ rule to everything for tmax
      tmax <- max(ret$time)
    }

    # Depending on the specified argument perform the corresponding action
    for (i in seq_len(length(conc.blq))) {
      # Set the mask to apply the rule to
      time_type <- names(conc.blq)[i]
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
        rlang::abort("There is a bug in cleaning the conc.blq with position names", class = "pknca_error_internal_conc_blq_position")  # nocov
      }
      # Choose the rule to apply
      this_rule <- unname(conc.blq)[[i]]

      if (this_rule %in% "keep") {
        # Do nothing
      } else if (this_rule %in% "drop") {
        ret <- ret[!mask,]
      } else if (is.numeric(this_rule)) {
        ret$conc[mask] <- this_rule
      } else {
        # This case should already have been captured by the PKNCA.options
        # call above.
        rlang::abort(sprintf("Unknown how to handle conc.blq rule %s", as.character(this_rule)), class = "pknca_error_unknown_conc_blq_rule")  # nocov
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

#' Dose times that split a concentration-time profile
#'
#' @param time Numeric vector of observation times for one profile
#' @param time.dose Optional numeric vector of dose times (`NULL`, empty,
#'   unsorted, or containing `NA`)
#' @returns Sorted unique non-missing dose times strictly after the earliest
#'   observation time
#' @keywords Internal
#' @noRd
blq_dose_cuts <- function(time, time.dose) {
  if (
    is.null(time.dose) ||
      (is.logical(time.dose) && all(is.na(time.dose)))
  ) {
    return(numeric(0))
  }
  abort_check(
    checkmate::check_numeric(time.dose),
    "time.dose",
    class = "pknca_error_blq_time_dose_invalid"
  )
  if (length(time) == 0L || all(is.na(time))) {
    return(numeric(0))
  }
  doses <- sort(unique(time.dose[!is.na(time.dose)]))
  if (length(doses) == 0L) {
    return(numeric(0))
  }
  doses[doses > min(time, na.rm = TRUE)]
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
  cuts <- blq_dose_cuts(time, time.dose)
  if (length(cuts) == 0L) {
    return(rep(0L, length(time)))
  }
  findInterval(time, cuts, left.open = TRUE)
}

#' Dose times that correspond to an IV bolus administration
#'
#' @param time.dose Numeric vector of dose times (or `NULL`)
#' @param route Optional route of administration (scalar or length
#'   `length(time.dose)`)
#' @param duration.dose Optional dose duration (scalar or length
#'   `length(time.dose)`); `NULL` is treated as `0`
#' @returns Sorted unique non-missing dose times with route `"intravascular"`
#'   and duration `0`
#' @keywords Internal
#' @noRd
blq_iv_bolus_times <- function(time.dose, route = NULL, duration.dose = 0) {
  if (
    is.null(route) ||
      is.null(time.dose) ||
      length(time.dose) == 0L ||
      all(is.na(time.dose))
  ) {
    return(numeric(0))
  }
  if (is.null(duration.dose)) {
    duration.dose <- 0
  }
  route_chr <- as.character(route)
  if (length(route_chr) == 1L) {
    route_chr <- rep(route_chr, length(time.dose))
  }
  if (length(duration.dose) == 1L) {
    duration.dose <- rep(duration.dose, length(time.dose))
  }
  if (
    length(route_chr) != length(time.dose) ||
      length(duration.dose) != length(time.dose)
  ) {
    return(numeric(0))
  }
  is_bolus <-
    !is.na(time.dose) &
    route_chr %in% "intravascular" &
    duration.dose %in% 0
  sort(unique(time.dose[is_bolus]))
}

#' Test whether a sample at an IV bolus dose time is post-injection
#'
#' For one dose's time-ordered, cleaned concentration-time slice, a sample at
#' `time.dose` is post-injection when it is nonzero and strictly above the
#' first non-missing concentration strictly after `time.dose` in that slice.
#'
#' @param conc,time Cleaned concentration and time vectors for one dose
#'   profile, ordered by `time`
#' @param time.dose Scalar IV bolus dose time
#' @returns Scalar logical (`TRUE` if a post-bolus sample is present at
#'   `time.dose`, `FALSE` otherwise)
#' @keywords Internal
#' @noRd
is_post_bolus_at_dose <- function(conc, time, time.dose) {
  !is.na(
    pk.calc.c0.method.c0_above_c1(
      conc = conc,
      time = time,
      time.dose = time.dose,
      check = FALSE
    )
  )
}

#' Identify post-injection samples at IV bolus dose times
#'
#' For an already-cleaned concentration-time profile, returns a logical vector
#' marking each sample measured at an IV bolus dose time that is nonzero and
#' strictly above the next non-missing sample in that bolus's own dose profile.
#' Dose profiles are checked from the latest dose backwards so a post-bolus
#' sample at a later dose is excluded from the earlier dose's profile.
#'
#' @param conc,time Cleaned concentration and time vectors for one profile
#' @param time.dose Optional numeric vector of dose times
#' @param route Optional route of administration (scalar or length
#'   `length(time.dose)`)
#' @param duration.dose Optional dose duration (scalar or length
#'   `length(time.dose)`); `NULL` is treated as `0`
#' @returns Logical vector the same length as `conc`
#' @keywords Internal
#' @noRd
post_bolus_sample_mask <- function(
  conc,
  time,
  time.dose = NULL,
  route = NULL,
  duration.dose = 0
) {
  n <- length(conc)
  if (n == 0L || all(is.na(time))) {
    return(logical(n))
  }
  bolus_times <- blq_iv_bolus_times(
    time.dose = time.dose,
    route = route,
    duration.dose = duration.dose
  )
  if (length(bolus_times) == 0L) {
    return(logical(n))
  }
  ord <- order(time)
  t_ord <- time[ord]
  c_ord <- conc[ord]
  cuts <- blq_dose_cuts(t_ord, time.dose)
  ret_ord <- logical(n)
  if (length(cuts) == 0L) {
    first_t <- min(t_ord, na.rm = TRUE)
    if (
      first_t %in% bolus_times &&
        is_post_bolus_at_dose(c_ord, t_ord, first_t)
    ) {
      ret_ord[t_ord %in% first_t] <- TRUE
    }
    ret <- logical(n)
    ret[ord] <- ret_ord
    return(ret)
  }
  dose_id <- findInterval(t_ord, cuts, left.open = TRUE)
  dose_id[is.na(dose_id)] <- 0L
  n_cuts <- length(cuts)
  is_post_bolus <- logical(n_cuts)
  for (p in seq.int(n_cuts, 0L, by = -1L)) {
    owned_mask <- dose_id == p
    if (p < n_cuts && is_post_bolus[p + 1L]) {
      owned_mask <- owned_mask & !(t_ord %in% cuts[p + 1L])
    }
    owned_pos <- which(owned_mask)
    if (length(owned_pos) == 0L) {
      next
    }
    if (p >= 1L) {
      lead_pos <- which(t_ord %in% cuts[p])
      if (length(lead_pos) > 0L && cuts[p] %in% bolus_times) {
        slice_pos <- c(lead_pos, owned_pos)
        if (
          is_post_bolus_at_dose(c_ord[slice_pos], t_ord[slice_pos], cuts[p])
        ) {
          is_post_bolus[p] <- TRUE
          ret_ord[lead_pos] <- TRUE
        }
      }
    } else {
      first_t <- min(t_ord[owned_pos], na.rm = TRUE)
      if (
        first_t %in% bolus_times &&
          is_post_bolus_at_dose(c_ord[owned_pos], t_ord[owned_pos], first_t)
      ) {
        ret_ord[owned_pos[t_ord[owned_pos] %in% first_t]] <- TRUE
      }
    }
  }
  ret <- logical(n)
  ret[ord] <- ret_ord
  ret
}

#' Clean one sorted slice of observations with clean.conc.blq()
#'
#' @param conc,time Full concentration and time vectors
#' @param cols Named list of grouping and extra columns
#' @param sub_idx Integer row indices of the slice, sorted by `time`
#' @param row_col Unique column name used to track input row indices
#' @inheritParams clean.conc.blq
#' @returns Cleaned data frame for `sub_idx` with the tracking column `row_col`
#' @keywords Internal
#' @noRd
clean_conc_blq_slice <- function(
  conc,
  time,
  cols,
  sub_idx,
  row_col,
  conc.blq,
  conc.na,
  options
) {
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

#' Clean BLQ values across dose profiles within a single group
#'
#' A sample at a dose time is predose and counts for both adjacent doses:  it
#' ends the earlier dose's profile (which decides its cleaned value) and serves
#' as the leading context for the next dose's profile.  After an IV bolus, a
#' sample at the dose time that is strictly above the next cleaned sample in
#' the new dose's profile was drawn just after injection and belongs only to
#' the new dose's profile.
#'
#' @inheritParams clean_conc_blq_slice
#' @param idx Integer row indices belonging to one group
#' @param pb_col Unique column name used to track post-bolus sample status
#' @param group_doses Optional numeric vector of dose times for this group
#' @param bolus_times Numeric vector of IV bolus dose times for this group
#' @returns List of cleaned data frames, one per non-empty dose profile
#' @keywords Internal
#' @noRd
clean_conc_blq_dose_group <- function(
  conc,
  time,
  cols,
  idx,
  row_col,
  pb_col,
  group_doses,
  bolus_times,
  conc.blq,
  conc.na,
  options
) {
  ord_idx <- idx[order(time[idx])]
  t_grp <- time[ord_idx]
  cuts <- blq_dose_cuts(t_grp, group_doses)
  if (length(cuts) == 0L) {
    cleaned <- clean_conc_blq_slice(
      conc = conc,
      time = time,
      cols = cols,
      sub_idx = ord_idx,
      row_col = row_col,
      conc.blq = conc.blq,
      conc.na = conc.na,
      options = options
    )
    pb <- logical(nrow(cleaned))
    if (nrow(cleaned) > 0L && length(bolus_times) > 0L) {
      first_t <- min(cleaned$time, na.rm = TRUE)
      if (
        first_t %in% bolus_times &&
          is_post_bolus_at_dose(cleaned$conc, cleaned$time, first_t)
      ) {
        pb[cleaned$time %in% first_t] <- TRUE
      }
    }
    cleaned[[pb_col]] <- pb
    return(list(cleaned))
  }
  dose_id <- findInterval(t_grp, cuts, left.open = TRUE)
  dose_id[is.na(dose_id)] <- 0L
  n_cuts <- length(cuts)
  is_post_bolus <- logical(n_cuts)
  pieces <- list()
  # Process from the latest dose backwards so a post-bolus sample at cuts[p + 1]
  # is excluded from profile p before profile p is cleaned.
  for (p in seq.int(n_cuts, 0L, by = -1L)) {
    owned_mask <- dose_id == p
    if (p < n_cuts && is_post_bolus[p + 1L]) {
      owned_mask <- owned_mask & !(t_grp %in% cuts[p + 1L])
    }
    owned_pos <- which(owned_mask)
    if (length(owned_pos) == 0L) {
      next
    }
    lead_pos <- if (p >= 1L) which(t_grp %in% cuts[p]) else integer(0)
    sub_idx <- ord_idx[c(lead_pos, owned_pos)]
    cleaned <- clean_conc_blq_slice(
      conc = conc,
      time = time,
      cols = cols,
      sub_idx = sub_idx,
      row_col = row_col,
      conc.blq = conc.blq,
      conc.na = conc.na,
      options = options
    )
    pb <- logical(nrow(cleaned))
    if (p >= 1L && length(lead_pos) > 0L) {
      if (cuts[p] %in% bolus_times) {
        is_post_bolus[p] <- is_post_bolus_at_dose(
          conc = cleaned$conc,
          time = cleaned$time,
          time.dose = cuts[p]
        )
      }
      lead_rows <- ord_idx[lead_pos]
      if (is_post_bolus[p]) {
        pb[cleaned[[row_col]] %in% lead_rows] <- TRUE
      } else {
        keep_mask <- !(cleaned[[row_col]] %in% lead_rows)
        cleaned <- cleaned[keep_mask, , drop = FALSE]
        pb <- pb[keep_mask]
      }
    } else if (p == 0L && nrow(cleaned) > 0L && length(bolus_times) > 0L) {
      first_t <- min(cleaned$time, na.rm = TRUE)
      if (
        first_t %in% bolus_times &&
          is_post_bolus_at_dose(cleaned$conc, cleaned$time, first_t)
      ) {
        pb[cleaned$time %in% first_t] <- TRUE
      }
    }
    cleaned[[pb_col]] <- pb
    pieces[[length(pieces) + 1L]] <- cleaned
  }
  pieces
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
#' Matches key columns by character value while keeping `NA` and `"NA"`
#' distinct through `profile_value_code()`, so numeric, factor, and character
#' keys align across concentration and dosing tables without paste collisions.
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
  first_rows <- vapply(X = rows_by_group, FUN = `[[`, FUN.VALUE = 1L, 1L)
  n_grp <- length(first_rows)
  grp_codes <- vector("list", length(key_cols))
  dose_codes <- vector("list", length(key_cols))
  for (k in seq_along(key_cols)) {
    nm <- key_cols[k]
    combined <- c(
      as.character(groups[[nm]][first_rows]),
      as.character(time.dose[[nm]])
    )
    all_codes <- profile_value_code(combined)
    grp_codes[[k]] <- all_codes[seq_len(n_grp)]
    dose_codes[[k]] <- all_codes[n_grp + seq_len(nrow(time.dose))]
  }
  grp_key <- do.call(paste, grp_codes)
  dose_key <-
    if (nrow(time.dose) > 0L) {
      do.call(paste, dose_codes)
    } else {
      character(0)
    }
  dose_by_key <- split(dose_time, dose_key)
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
#' group.  Each profile is sorted by `time` and cleaned with [clean.conc.blq()]
#' (`check = FALSE`) on its own, so whether a BLQ concentration is first,
#' middle, or last (or before or after Tmax) depends only on its own dose
#' profile.  A sample at a dose time ends the earlier dose's profile and serves
#' as leading context for the next dose, except after an IV bolus when a sample
#' at the dose time is strictly above the next cleaned sample (counting only
#' for the new dose).  Kept rows are returned in their original input order
#' with row names equal to their positions in the input.
#'
#' @inheritParams clean.conc.blq
#' @param time.dose Optional dose times:  `NULL` (no dose splitting), a numeric
#'   vector of dose times shared by every group, or a data frame with a numeric
#'   `time` column and grouping columns matching `groups` for per-group dose
#'   schedules.
#' @param route Optional route of administration for `time.dose` when
#'   `time.dose` is a numeric vector (`"extravascular"` or `"intravascular"`,
#'   scalar or length `length(time.dose)`).
#' @param duration.dose Optional dose duration for `time.dose` when `time.dose`
#'   is a numeric vector (scalar or length `length(time.dose)`).
#' @param groups Optional named list of grouping vectors (each the same length
#'   as `conc`).  `NULL` entries are ignored.  Non-`NULL` entries define
#'   profiles and are returned as columns after `conc` and `time`.
#' @param return_post_bolus Logical flag; if `TRUE`, return a list with
#'   `data` (the cleaned data frame) and `post_bolus` (logical vector marking
#'   post-bolus samples in `data`) instead of the data frame alone.
#' @returns The data frame from [clean.conc.blq()] across all profiles (columns
#'   `conc`, `time`, any non-`NULL` `groups`, and any `...` columns), with kept
#'   rows in input order and named by their input row indices; or a list with
#'   `data` and `post_bolus` when `return_post_bolus = TRUE`.
#' @keywords Internal
#' @noRd
clean_conc_blq_by_profile <- function(
  conc,
  time,
  ...,
  time.dose = NULL,
  route = NULL,
  duration.dose = 0,
  groups = NULL,
  conc.blq = NULL,
  conc.na = NULL,
  options = list(),
  return_post_bolus = FALSE
) {
  if (is.null(groups)) {
    groups <- list()
  }
  groups <- groups[!vapply(X = groups, FUN = is.null, FUN.VALUE = TRUE)]
  extra <- list(...)
  cols <- c(groups, extra)
  existing_names <- c("conc", "time", names(cols))
  existing_names <- existing_names[!is.na(existing_names)]
  temp_cols <- pknca_unique_names(existing_names, c(".row", ".post_bolus"))
  row_col <- temp_cols[[1L]]
  pb_col <- temp_cols[[2L]]

  if (length(conc) == 0L) {
    if (is.data.frame(time.dose)) {
      blq_validate_time_dose_df(time.dose, groups)
    } else {
      blq_dose_cuts(numeric(0), time.dose)
    }
    ret_empty <-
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
    if (return_post_bolus) {
      return(list(data = ret_empty, post_bolus = logical(0)))
    }
    return(ret_empty)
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
  bolus_times <-
    if (is.data.frame(time.dose)) {
      numeric(0)
    } else {
      blq_iv_bolus_times(
        time.dose = time.dose,
        route = route,
        duration.dose = duration.dose
      )
    }

  pieces <- list()
  for (g in seq_along(rows_by_group)) {
    group_doses <-
      if (is.data.frame(time.dose)) {
        doses_by_group[[g]]
      } else {
        time.dose
      }
    group_pieces <- clean_conc_blq_dose_group(
      conc = conc,
      time = time,
      cols = cols,
      idx = rows_by_group[[g]],
      row_col = row_col,
      pb_col = pb_col,
      group_doses = group_doses,
      bolus_times = bolus_times,
      conc.blq = conc.blq,
      conc.na = conc.na,
      options = options
    )
    pieces <- c(pieces, group_pieces)
  }
  ret <- do.call(rbind, pieces)
  ret <- ret[order(ret[[row_col]]), , drop = FALSE]
  rownames(ret) <- ret[[row_col]]
  post_bolus <- ret[[pb_col]]
  ret[[row_col]] <- NULL
  ret[[pb_col]] <- NULL
  if (return_post_bolus) {
    return(list(data = ret, post_bolus = post_bolus))
  }
  ret
}
