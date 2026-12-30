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
  clean_conc_blq_core(
    conc = conc, time = time, cols = list(...),
    conc.blq = conc.blq, conc.na = conc.na
  )
}

# Core BLQ and NA cleaning given already-validated conc.blq and conc.na rules.
clean_conc_blq_core <- function(conc, time, cols, conc.blq, conc.na) {
  ret <- do.call(data.frame, c(list(conc = conc, time = time), cols))
  if (conc.na %in% "drop") {
    ret <- ret[!is.na(conc), , drop = FALSE]
  } else if (is.numeric(conc.na)) {
    ret$conc[is.na(conc)] <- conc.na
  } else {
    rlang::abort(
      "Unknown how to handle conc.na",
      class = "pknca_error_unknown_conc_na"
    ) # nocov
  }
  # If all data has been excluded, then don't do anything
  if (nrow(ret) > 0 && any(ret$conc %in% 0)) {
    tfirst <- pk.calc.tfirst(ret$conc, ret$time, check=FALSE)
    tlast <- pk.calc.tlast(ret$conc, ret$time, check=FALSE)
    tmax <- pk.calc.tmax(ret$conc, ret$time, check=FALSE)

    # If all measurements are BLQ
    if (all(ret$conc == 0)) {
      # Apply "first" BLQ rule to everything for tfirst/tlast.
      # tlast is set to tfirst + 1 as a sentinel that is guaranteed to be
      # greater than all values in ret$time (since tfirst = max(ret$time)).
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
        # are set to exactly 0 by this function.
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
        ret <- ret[!mask, , drop = FALSE]
      } else if (is.numeric(this_rule)) {
        ret$conc[mask] <- this_rule
      } else {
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
    is.null(time.dose) ||
      length(time.dose) == 0L ||
      all(is.na(time.dose))
  ) {
    return(numeric(0))
  }
  n_dose <- length(time.dose)
  if (!is.null(route) && !(length(route) %in% c(1L, n_dose))) {
    rlang::abort(
      "route must either be a scalar or the same length as time.dose",
      class = "pknca_error_route_dose_length"
    )
  }
  if (!is.null(duration.dose) && !(length(duration.dose) %in% c(1L, n_dose))) {
    rlang::abort(
      "duration.dose must either be a scalar or the same length as time.dose",
      class = "pknca_error_duration_dose_length"
    )
  }
  if (is.null(route)) {
    return(numeric(0))
  }
  if (is.null(duration.dose)) {
    duration.dose <- 0
  }
  is_iv <- as.character(route) %in% "intravascular"
  if (!any(is_iv)) {
    return(numeric(0))
  }
  is_bolus <- !is.na(time.dose) & is_iv & (duration.dose %in% 0)
  sort(unique(time.dose[is_bolus]))
}

# Identify post-injection samples at IV bolus dose times strictly after the
# earliest sample or dose.  Checks only bolus times that have a sample, from
# the latest backwards so a later post-bolus sample is excluded from an earlier
# bolus's profile.
post_bolus_sample_mask <- function(
  conc, time, time.dose = NULL, route = NULL, duration.dose = 0
) {
  n <- length(conc)
  bolus_times <- blq_iv_bolus_times(time.dose, route, duration.dose)
  if (n == 0L || length(bolus_times) == 0L || all(is.na(time))) {
    return(logical(n))
  }
  doses <- sort(unique(time.dose[!is.na(time.dose)]))
  min_event <- min(min(time, na.rm = TRUE), doses[1L])
  bolus_times <- bolus_times[bolus_times > min_event & bolus_times %in% time]
  if (length(bolus_times) == 0L) {
    return(logical(n))
  }
  needs_sort <- anyNA(time) || is.unsorted(time)
  if (needs_sort) {
    ord <- order(time)
    t_ord <- time[ord]
    c_ord <- conc[ord]
  } else {
    t_ord <- time
    c_ord <- conc
  }
  pb_ord <- logical(n)
  for (d in rev(bolus_times)) {
    idx_d <- match(d, doses)
    next_d <- if (idx_d < length(doses)) doses[idx_d + 1L] else Inf
    at_d <- t_ord %in% d
    c_at <- c_ord[at_d]
    c0 <- c_at[!(c_at %in% c(NA, 0))]
    if (length(c0) != 1L) next
    in_prof <- !is.na(t_ord) & t_ord > d & t_ord <= next_d &
      !pb_ord & !is.na(c_ord)
    if (any(in_prof)) {
      pb_ord[at_d] <- isTRUE(c0 > c_ord[which(in_prof)[1L]])
    }
  }
  if (!needs_sort) {
    return(pb_ord)
  }
  ret <- logical(n)
  ret[ord] <- pb_ord
  ret
}

# Post-bolus sample times for one group, decided once after BLQ/NA cleaning.
group_post_bolus_times <- function(data_conc, data_dose, options = list()) {
  if (
    is.null(data_conc) || nrow(data_conc) == 0L || all(is.na(data_conc$time)) ||
      is.null(data_dose) || identical(data_dose, NA) || nrow(data_dose) == 0L
  ) {
    return(numeric(0))
  }
  td <- data_dose$time
  rt <- data_dose[["route"]]
  dur <- data_dose[["duration"]]
  bolus_times <- blq_iv_bolus_times(td, rt, dur)
  if (length(bolus_times) == 0L) return(numeric(0))
  min_event <- min(min(data_conc$time, na.rm = TRUE), min(td, na.rm = TRUE))
  cand <- bolus_times[bolus_times > min_event & bolus_times %in% data_conc$time]
  if (length(cand) == 0L) return(numeric(0))
  mask_tail <- (data_conc$time >= cand[1L]) %in% TRUE
  tail_c <- data_conc$conc[mask_tail]
  cleaned <-
    if (anyNA(tail_c) || any(tail_c == 0)) {
      clean_conc_blq_by_profile(
        conc = data_conc$conc, time = data_conc$time,
        time.dose = td, route = rt, duration.dose = dur, options = options
      )
    } else {
      data_conc
    }
  pb <- post_bolus_sample_mask(
    conc = cleaned$conc, time = cleaned$time,
    time.dose = td, route = rt, duration.dose = dur
  )
  unique(cleaned$time[pb])
}

clean_conc_blq_slice <- function(
  conc, time, cols, sub_idx, row_col, conc.blq, conc.na
) {
  sub_cols <- c(
    lapply(X = cols, FUN = `[`, sub_idx),
    stats::setNames(list(sub_idx), row_col)
  )
  conc_sub <- conc[sub_idx]
  time_sub <- time[sub_idx]
  if (!anyNA(conc_sub) && !any(conc_sub == 0)) {
    return(do.call(
      data.frame,
      c(list(conc = conc_sub, time = time_sub), sub_cols)
    ))
  }
  clean_conc_blq_core(
    conc = conc_sub, time = time_sub, cols = sub_cols,
    conc.blq = conc.blq, conc.na = conc.na
  )
}

clean_conc_blq_dose_group <- function(
  conc, time, cols, idx, row_col, group_doses, bolus_times, conc.blq, conc.na
) {
  ord_idx <- idx[order(time[idx])]
  t_grp <- time[ord_idx]
  cuts <- blq_dose_cuts(t_grp, group_doses)
  if (length(cuts) == 0L) {
    return(list(clean_conc_blq_slice(
      conc = conc, time = time, cols = cols, sub_idx = ord_idx,
      row_col = row_col, conc.blq = conc.blq, conc.na = conc.na
    )))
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
      conc = conc, time = time, cols = cols, sub_idx = sub_idx,
      row_col = row_col, conc.blq = conc.blq, conc.na = conc.na
    )
    if (p >= 1L && length(lead_pos) > 0L) {
      if (cuts[p] %in% bolus_times) {
        is_post_bolus[p] <- !is.na(
          pk.calc.c0.method.c0_above_c1(
            cleaned$conc, cleaned$time, cuts[p], check = FALSE
          )
        )
      }
      if (!is_post_bolus[p]) {
        cleaned <- cleaned[
          !(cleaned[[row_col]] %in% ord_idx[lead_pos]),
          ,
          drop = FALSE
        ]
      }
    }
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
#' @returns The data frame from [clean.conc.blq()] across all profiles (columns
#'   `conc`, `time`, any non-`NULL` `groups`, and any `...` columns), with kept
#'   rows in input order and named by their input row indices.
#' @keywords Internal
#' @noRd
clean_conc_blq_by_profile <- function(
  conc, time, ..., time.dose = NULL, route = NULL, duration.dose = 0,
  groups = NULL, conc.blq = NULL, conc.na = NULL, options = list()
) {
  conc.blq <- PKNCA.choose.option(
    "conc.blq", value = conc.blq, options = options
  )
  conc.na <- PKNCA.choose.option("conc.na", value = conc.na, options = options)
  if (is.null(groups)) groups <- list()
  groups <- groups[!vapply(X = groups, FUN = is.null, FUN.VALUE = TRUE)]
  cols <- c(groups, list(...))

  bolus_times <-
    if (is.data.frame(time.dose)) {
      numeric(0)
    } else {
      blq_iv_bolus_times(time.dose, route, duration.dose)
    }
  if (length(conc) == 0L || (!anyNA(conc) && !any(conc == 0))) {
    if (is.data.frame(time.dose)) {
      blq_validate_time_dose_df(time.dose, groups)
    } else {
      blq_dose_cuts(numeric(0), time.dose)
    }
    return(do.call(data.frame, c(list(conc = conc, time = time), cols)))
  }
  if (
    length(groups) == 0L && !is.data.frame(time.dose) &&
      !anyNA(time) && !is.unsorted(time) &&
      length(blq_dose_cuts(time, time.dose)) == 0L
  ) {
    return(clean_conc_blq_core(conc, time, cols, conc.blq, conc.na))
  }
  existing_names <- c("conc", "time", names(cols))
  existing_names <- existing_names[!is.na(existing_names)]
  row_col <- pknca_unique_names(existing_names, ".row")[[1L]]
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
    group_doses <-
      if (is.data.frame(time.dose)) doses_by_group[[g]] else time.dose
    group_pieces <- clean_conc_blq_dose_group(
      conc = conc, time = time, cols = cols, idx = rows_by_group[[g]],
      row_col = row_col, group_doses = group_doses, bolus_times = bolus_times,
      conc.blq = conc.blq, conc.na = conc.na
    )
    pieces <- c(pieces, group_pieces)
  }
  ret <- do.call(rbind, pieces)
  ret <- ret[order(ret[[row_col]]), , drop = FALSE]
  rownames(ret) <- ret[[row_col]]
  ret[[row_col]] <- NULL
  ret
}
