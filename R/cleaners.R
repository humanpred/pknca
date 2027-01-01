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

# Stop when a numeric conc.na applies and `conc` has missing values.
assert_conc_na_drop <- function(conc, conc.na, context, class, alt = NULL,
                                call = rlang::caller_env()) {
  if (is.numeric(conc.na) && anyNA(conc)) {
    alt_text <- if (is.null(alt)) "" else paste0(", ", alt, ",")
    msg <- sprintf(
      paste0(
        "%s only supports conc.na = 'drop', not a numeric value (%g), ",
        "when concentrations contain NA. Set conc.na = 'drop'%s or ",
        "replace missing concentrations before calculation."
      ),
      context, conc.na, alt_text
    )
    rlang::abort(
      msg,
      class = c(class, "pknca_error_conc_na_numeric"),
      call = call
    )
  }
  invisible(NULL)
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
#'   \item{before.tmax}{Values that are BLQ before `tmax`, where `tmax` is the
#'     first or last time of a tied maximum concentration as set by the
#'     `first.tmax` option (see [PKNCA.options()])}
#'   \item{after.tmax}{Values that are BLQ after `tmax`, where `tmax` is the
#'     first or last time of a tied maximum concentration as set by the
#'     `first.tmax` option (see [PKNCA.options()])}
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
  conc.blq <- PKNCA.choose.option(
    name = "conc.blq", value = conc.blq, options = options
  )
  conc.na <- PKNCA.choose.option(
    name = "conc.na", value = conc.na, options = options
  )
  first.tmax <- blq_first_tmax(conc.blq, options)
  if (check) assert_conc_time(conc, time)
  res <- clean_conc_blq_vec(
    conc, time, conc.blq, conc.na,
    first.tmax = first.tmax
  )
  clean_conc_blq_df(conc, time, list(...), res$keep, res$conc)
}

# Resolve `first.tmax` only when `conc.blq` uses a `before.tmax`/`after.tmax`
# rule, so the default first/middle/last path reads no extra options.
blq_first_tmax <- function(conc.blq, options) {
  if (any(names(conc.blq) %in% c("before.tmax", "after.tmax"))) {
    PKNCA.choose.option(name = "first.tmax", options = options)
  } else {
    NULL
  }
}

# Build one data.frame from cleaned vectors and optional extra columns, keeping
# original row indices as row names when rows are dropped.
clean_conc_blq_df <- function(
  conc, time, cols = list(), keep = seq_along(conc), conc_kept = conc
) {
  if (
    length(cols) == 0L && is.null(attributes(conc)) &&
      is.null(attributes(time)) && length(conc) == length(time)
  ) {
    full <- length(keep) == length(conc)
    return(structure(
      list(conc = conc_kept, time = if (full) time else time[keep]),
      class = "data.frame",
      row.names = if (full) .set_row_names(length(keep)) else keep
    ))
  }
  ret <- do.call(data.frame, c(list(conc = conc, time = time), cols))
  if (length(keep) < nrow(ret)) ret <- ret[keep, , drop = FALSE]
  ret$conc <- conc_kept
  ret
}

# Core BLQ and NA cleaning on vectors given already-validated rules.
clean_conc_blq_vec <- function(conc, time, conc.blq, conc.na,
                               first.tmax = NULL) {
  # Handle NA concentrations before applying BLQ rules
  keep <- seq_along(conc)
  if (conc.na %in% "drop") {
    if (anyNA(conc)) {
      keep <- which(!is.na(conc))
      conc <- conc[keep]
      time <- time[keep]
    }
  } else if (is.numeric(conc.na)) {
    conc[is.na(conc)] <- conc.na
  } else {
    # nocov start
    # This case should already have been captured by the PKNCA.options
    # call above.
    rlang::abort(
      "Unknown how to handle conc.na", class = "pknca_error_unknown_conc_na"
    )
    # nocov end
  }
  # If all data has been excluded, then don't do anything
  if (length(conc) > 0L && any(conc == 0)) {
    blq_names <- names(conc.blq)
    # If all measurements are BLQ
    if (all(conc == 0)) {
      # Apply "first" BLQ rule to everything for tfirst/tlast.
      # tlast is set to tfirst + 1 as a sentinel that is guaranteed to be
      # greater than all values in time (since tfirst = max(time)).
      tfirst <- max(time)
      tlast <- tfirst + 1
      # Apply "before.tmax" BLQ rule to everything for tmax
      tmax <- tfirst
    } else {
      if (any(blq_names %in% c("first", "middle", "last"))) {
        t_nz <- time[conc != 0]
        tfirst <- min(t_nz)
        tlast <- max(t_nz)
      }
      if (any(blq_names %in% c("before.tmax", "after.tmax"))) {
        tmax <- pk.calc.tmax(
          conc, time,
          first.tmax = first.tmax, check = FALSE
        )
      }
    }
    for (i in seq_along(conc.blq)) {
      this_rule <- unname(conc.blq)[[i]]
      if (this_rule %in% "keep") next
      time_type <- blq_names[i]
      pos_key <-
        if (is.null(time_type) && length(conc.blq) == 1L) "all" else time_type
      # Exact equality with 0 is used for BLQ checks throughout because BLQ
      # concentrations are set to 0 and NA values are already handled above.
      mask <- conc == 0 & switch(
        pos_key,
        all = TRUE, first = time <= tfirst,
        middle = tfirst < time & time < tlast, last = tlast <= time,
        before.tmax = time < tmax, after.tmax = tmax <= time,
        rlang::abort(
          "There is a bug in cleaning the conc.blq with position names",
          class = "pknca_error_internal_conc_blq_position"
        ) # nocov
      )
      if (this_rule %in% "drop") {
        if (any(mask)) {
          keep <- keep[!mask]
          conc <- conc[!mask]
          time <- time[!mask]
        }
      } else if (is.numeric(this_rule)) {
        conc[mask] <- this_rule
      } else {
        # nocov start
        # This case should already have been captured by the PKNCA.options
        # call above.
        rlang::abort(
          sprintf("Unknown how to handle conc.blq rule %s", this_rule),
          class = "pknca_error_unknown_conc_blq_rule"
        )
        # nocov end
      }
    }
  } else if (
    length(conc) > 0L && is.integer(conc) &&
      any(vapply(X = conc.blq, FUN = is.double, FUN.VALUE = TRUE))
  ) {
    storage.mode(conc) <- "double"
  }
  list(keep = keep, conc = conc)
}

# Encode each value of a grouping vector as an integer, with missing values 0L.
profile_value_code <- function(x) {
  replace(match(x, unique(x)), is.na(x), 0L)
}

# Sorted unique non-missing dose times strictly after the earliest sample time.
blq_dose_cuts <- function(time, time.dose) {
  if (is.null(time.dose) || (is.logical(time.dose) && all(is.na(time.dose)))) {
    return(numeric(0))
  }
  abort_check(
    checkmate::check_numeric(time.dose), "time.dose",
    class = "pknca_error_blq_time_dose_invalid"
  )
  if (length(time) == 0L || all(is.na(time))) return(numeric(0))
  doses <- sort(unique(time.dose[!is.na(time.dose)]))
  doses[doses > min(time, na.rm = TRUE)]
}

# Sorted unique non-missing IV bolus dose times (intravascular, duration 0).
blq_iv_bolus_times <- function(time.dose, route = NULL, duration.dose = 0) {
  if (is.null(time.dose) || length(time.dose) == 0L || all(is.na(time.dose))) {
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
  if (is.null(route)) return(numeric(0))
  is_iv <- as.character(route) %in% "intravascular"
  if (!any(is_iv)) return(numeric(0))
  dur <- if (is.null(duration.dose)) 0 else duration.dose
  sort(unique(time.dose[!is.na(time.dose) & is_iv & (dur %in% 0)]))
}

# Are the rows of `data_conc` collection data (such as urine or feces) rather
# than point-in-time concentration samples?
is_collection_conc <- function(data_conc) {
  impute_profile_is_collections(data_conc) ||
    ("duration" %in% names(data_conc) &&
       any((as.numeric(data_conc$duration) > 0) %in% TRUE))
}

# Is the measured concentration at IV bolus time `d` strictly above both the
# nearest earlier measured sample (if any) and the nearest later measured
# sample in `(d, next_d]` (excluding samples already marked post-bolus)?
# Expects `t_ord` sorted with NAs last; NA concentrations are skipped and BLQ
# (0) counts as 0.
is_post_bolus_at_dose <- function(
  c_ord, t_ord, d, next_d = Inf, pb_ord = logical(length(t_ord))
) {
  at_d <- t_ord %in% d
  c0 <- c_ord[at_d]
  c0 <- c0[!(c0 %in% c(NA, 0))]
  if (length(c0) != 1L) return(FALSE)
  after_d <- !is.na(t_ord) & t_ord > d & t_ord <= next_d &
    !pb_ord & !is.na(c_ord)
  if (!any(after_d)) return(FALSE)
  if (!isTRUE(c0 > c_ord[which(after_d)[1L]])) return(FALSE)
  before_d <- !is.na(t_ord) & t_ord < d & !is.na(c_ord)
  if (!any(before_d)) return(TRUE)
  prev_idx <- which(before_d)
  isTRUE(c0 > c_ord[prev_idx[length(prev_idx)]])
}

# Identify post-injection samples at IV bolus dose times.  By default skips a
# bolus at or before the earliest sample or dose; `include_first = TRUE` checks
# every bolus for the interval-end rule.  When `post_bolus_times` is given
# (precomputed on measured total concentrations), use it directly.
post_bolus_sample_mask <- function(
  conc, time, time.dose = NULL, route = NULL, duration.dose = 0,
  include_first = FALSE, post_bolus_times = NULL, snap = TRUE
) {
  n <- length(conc)
  bolus_times <- blq_iv_bolus_times(time.dose, route, duration.dose)
  if (!is.null(post_bolus_times)) {
    if (n == 0L || length(post_bolus_times) == 0L || all(is.na(time))) {
      return(logical(n))
    }
    doses <- sort(unique(time.dose[!is.na(time.dose)]))
    if (length(doses) == 0L) return(logical(n))
    bt <- post_bolus_times
    if (!include_first) {
      bt <- bt[bt > min(min(time, na.rm = TRUE), doses[1L])]
    }
    return(time %in% bt)
  }
  if (n == 0L || length(bolus_times) == 0L || all(is.na(time))) {
    return(logical(n))
  }
  doses <- sort(unique(time.dose[!is.na(time.dose)]))
  if (snap) time <- snap_time(time, bolus_times)
  if (!include_first) {
    bolus_times <- bolus_times[
      bolus_times > min(min(time, na.rm = TRUE), doses[1L])
    ]
  }
  bolus_times <- bolus_times[bolus_times %in% time]
  if (length(bolus_times) == 0L) return(logical(n))
  needs_sort <- anyNA(time) || is.unsorted(time)
  ord <- if (needs_sort) order(time) else NULL
  t_ord <- if (needs_sort) time[ord] else time
  c_ord <- if (needs_sort) conc[ord] else conc
  pb_ord <- logical(n)
  for (d in rev(bolus_times)) {
    idx_d <- match(d, doses)
    next_d <- if (idx_d < length(doses)) doses[idx_d + 1L] else Inf
    if (is_post_bolus_at_dose(c_ord, t_ord, d, next_d, pb_ord)) {
      pb_ord[t_ord %in% d] <- TRUE
    }
  }
  if (!needs_sort) return(pb_ord)
  replace(logical(n), ord, pb_ord)
}

# Post-bolus sample times for one group, decided once on measured values
# (BLQ counts as 0, NA is skipped).  Collection data (urine, feces) are not
# point-in-time samples and return none.
group_post_bolus_times <- function(
  data_conc, data_dose, data_sparse_conc = NULL
) {
  if (
    is.null(data_conc) || nrow(data_conc) == 0L ||
      all(is.na(data_conc$time)) ||
      is.null(data_dose) || identical(data_dose, NA) ||
      nrow(data_dose) == 0L ||
      is_collection_conc(data_conc) ||
      (!is.null(data_sparse_conc) && is_collection_conc(data_sparse_conc))
  ) {
    return(numeric(0))
  }
  td <- data_dose$time
  rt <- data_dose[["route"]]
  dur <- data_dose[["duration"]]
  bolus_times <- blq_iv_bolus_times(td, rt, dur)
  if (length(bolus_times) == 0L) return(numeric(0))
  if (!is.null(data_sparse_conc) && nrow(data_sparse_conc) > 0L) {
    snapped_time <- snap_time(
      data_sparse_conc$time, bolus_times, by = data_sparse_conc[["subject"]]
    )
    if (!identical(snapped_time, data_sparse_conc$time)) {
      data_sparse_conc$time <- snapped_time
      data_sparse_conc <-
        data_sparse_conc[order(data_sparse_conc$time), , drop = FALSE]
      data_conc <- sparse_mean_profile(data_sparse_conc)
    }
  } else {
    data_conc$time <- snap_time(data_conc$time, bolus_times)
  }
  if (!any(bolus_times %in% data_conc$time)) return(numeric(0))
  pb <- post_bolus_sample_mask(
    data_conc$conc, data_conc$time, td, rt, dur,
    include_first = TRUE, snap = FALSE
  )
  unique(data_conc$time[pb])
}

# Clean BLQ/NA across dose profiles of one group, returning kept input indices
# and their cleaned concentrations.
clean_conc_blq_dose_group <- function(
  conc, time, idx, group_doses, bolus_times, conc.blq, conc.na,
  route = NULL, duration.dose = 0, post_bolus_times = NULL,
  first.tmax = NULL
) {
  t_raw <- time[idx]
  if (length(bolus_times) > 0L && is.null(post_bolus_times)) {
    t_raw <- snap_time(t_raw, bolus_times)
  }
  needs_sort <- anyNA(t_raw) || is.unsorted(t_raw)
  ord <- if (needs_sort) order(t_raw) else NULL
  ord_idx <- if (needs_sort) idx[ord] else idx
  t_grp <- if (needs_sort) t_raw[ord] else t_raw
  c_grp <- conc[ord_idx]
  cuts <- blq_dose_cuts(t_grp, group_doses)
  n_cuts <- length(cuts)
  dose_id <- findInterval(t_grp, cuts, left.open = TRUE)
  dose_id[is.na(dose_id)] <- 0L
  is_post_bolus <- if (!is.null(post_bolus_times)) {
    cuts %in% post_bolus_times
  } else if (length(bolus_times) > 0L && n_cuts > 0L) {
    pb_grp <- post_bolus_sample_mask(
      c_grp, t_grp, group_doses, route, duration.dose, snap = FALSE
    )
    cuts %in% t_grp[pb_grp]
  } else {
    logical(n_cuts)
  }
  keep_grp <- logical(length(ord_idx))
  out_c_grp <- c_grp
  # Process each dose profile; a post-bolus sample at cuts[p + 1] belongs
  # only to dose p + 1 and is excluded from profile p.
  for (p in seq.int(n_cuts, 0L, by = -1L)) {
    owned_mask <- dose_id == p
    if (p < n_cuts && is_post_bolus[p + 1L]) {
      owned_mask <- owned_mask & !(t_grp %in% cuts[p + 1L])
    }
    owned_pos <- which(owned_mask)
    lead_pos <- if (p >= 1L) which(t_grp == cuts[p]) else integer(0)
    if (
      length(owned_pos) == 0L &&
        !(p >= 1L && is_post_bolus[p] && length(lead_pos) > 0L)
    ) {
      next
    }
    sub_pos <- c(lead_pos, owned_pos)
    kept_pos <- sub_pos
    kept_c <- c_grp[sub_pos]
    if (anyNA(kept_c) || any(kept_c == 0)) {
      res <- clean_conc_blq_vec(
        kept_c, t_grp[sub_pos], conc.blq, conc.na,
        first.tmax = first.tmax
      )
      kept_pos <- sub_pos[res$keep]
      kept_c <- res$conc
    }
    if (p >= 1L && length(lead_pos) > 0L && !is_post_bolus[p]) {
      keep_lead <- !(kept_pos %in% lead_pos)
      kept_pos <- kept_pos[keep_lead]
      kept_c <- kept_c[keep_lead]
    }
    keep_grp[kept_pos] <- TRUE
    out_c_grp[kept_pos] <- kept_c
  }
  list(idx = ord_idx[keep_grp], conc = out_c_grp[keep_grp])
}

# Validate a per-group dose-time data frame and, when `rows_by_group` is given,
# split its dose times by group key (keeping NA and "NA" distinct).
blq_group_doses <- function(time.dose, groups, rows_by_group = NULL) {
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
    checkmate::check_numeric(dose_time), "time.dose$time",
    class = "pknca_error_blq_time_dose_invalid"
  )
  key_cols <- setdiff(names(time.dose), "time")
  if (length(key_cols) == 0L || any(!(key_cols %in% names(groups)))) {
    rlang::abort(
      "time.dose key columns must match names in groups",
      class = "pknca_error_blq_time_dose_invalid"
    )
  }
  if (is.null(rows_by_group)) return(invisible(NULL))
  # Match by value, so integer, double, factor, and character keys agree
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

# Apply BLQ/NA rules independently to each group and dose profile, returning
# one data.frame in input row order with original row indices as row names.
clean_conc_blq_by_profile <- function(
  conc, time, ..., time.dose = NULL, route = NULL, duration.dose = 0,
  groups = NULL, conc.blq = NULL, conc.na = NULL, options = list(),
  post_bolus_times = NULL
) {
  conc.blq <- PKNCA.choose.option(
    "conc.blq", value = conc.blq, options = options
  )
  conc.na <- PKNCA.choose.option("conc.na", value = conc.na, options = options)
  first.tmax <- blq_first_tmax(conc.blq, options)
  groups <- if (is.null(groups)) list() else {
    groups[!vapply(X = groups, FUN = is.null, FUN.VALUE = TRUE)]
  }
  cols <- c(groups, list(...))
  is_df_dose <- is.data.frame(time.dose)
  bolus_times <-
    if (!is_df_dose) blq_iv_bolus_times(time.dose, route, duration.dose)
  if (length(conc) == 0L || (!anyNA(conc) && !any(conc == 0))) {
    if (is_df_dose) blq_group_doses(time.dose, groups)
    else blq_dose_cuts(numeric(0), time.dose)
    return(clean_conc_blq_df(conc, time, cols))
  }
  rows_by_group <- if (length(groups) == 0L) {
    list(seq_along(conc))
  } else {
    key <- do.call(paste, unname(lapply(X = groups, FUN = profile_value_code)))
    split(seq_along(conc), factor(key, levels = unique(key)))
  }
  doses_by_group <-
    if (is_df_dose) blq_group_doses(time.dose, groups, rows_by_group)
  keep <- logical(length(conc))
  out_conc <- conc
  for (g in seq_along(rows_by_group)) {
    g_doses <- if (is_df_dose) doses_by_group[[g]] else time.dose
    res <- clean_conc_blq_dose_group(
      conc, time, rows_by_group[[g]], g_doses, bolus_times, conc.blq, conc.na,
      route = route, duration.dose = duration.dose,
      post_bolus_times = post_bolus_times,
      first.tmax = first.tmax
    )
    keep[res$idx] <- TRUE
    out_conc[res$idx] <- res$conc
  }
  kept <- which(keep)
  clean_conc_blq_df(conc, time, cols, kept, out_conc[kept])
}
