# Comparing times
#
# Times in PK data are arithmetic on nominal values:  a dose every third of a
# day, a sample twenty minutes after it, a nominal hour converted from minutes.
# Two times that the protocol calls the same time can therefore differ in the
# last few bits, so equality is tested within a relative tolerance.  The
# tolerance scales with the magnitude because the spacing of representable
# doubles does; `pmax(1, ...)` keeps it from collapsing to zero near time 0.
time_tolerance <- function(x, y = x) {
  sqrt(.Machine$double.eps) * pmax(1, abs(x), abs(y))
}

# Are these the same time, up to floating-point representation?  Exact equality
# is checked alongside dplyr::near() so equal infinite values match while NA
# stays NA.
time_same <- function(x, y) {
  (x == y) | dplyr::near(x, y, tol = time_tolerance(x, y))
}

# Does each value in `times` match any value in `target` within `time_same()`?
time_in_times <- function(times, target) {
  if (length(times) == 0L) {
    return(logical(0))
  }
  if (length(target) == 0L) {
    return(rep(FALSE, length(times)))
  }
  if (length(times) == 1L) {
    return(any(time_same(target, times) %in% TRUE))
  }
  out <- rep(FALSE, length(times))
  for (t_ref in target) {
    out <- out | (time_same(times, t_ref) %in% TRUE)
  }
  out
}

# Snap values in `x` to exact values in `target` when they agree within
# `time_same()` and `target` is not already present in `all_x` (default `x`).
#
# An exact match always wins and locks both the target and that value so it is
# not moved to another target.  Without an exact match, at most one distinct
# value within `time_same()` of a target is snapped to it -- the unique closest
# distinct value in `all_x` (all occurrences of that value in `x` move
# together), and only when replacing it neither collides with nor crosses any
# other distinct value.  Two distinct values equally close on opposite sides of
# a target are left untouched.  Two different samples within the tolerance
# therefore always keep their order and are never made equal.
#
# When `by` is given (such as subject identifiers for sparse PK), the rule
# applies independently within each level of `by` (using `all_by` to restrict
# `all_x` to that level), so one subject's exact match does not block another
# subject's replicate from snapping.
snap_time <- function(x, target, all_x = x, by = NULL, all_by = NULL) {
  if (!is.null(by) && length(by) != length(x)) {
    rlang::abort(
      sprintf(
        "`by` must have the same length as `x` (%d), not %d.",
        length(x), length(by)
      ),
      class = "pknca_error_snap_time_by_length"
    )
  }
  if (length(x) == 0L || length(target) == 0L) {
    return(x)
  }
  targets <- unique(target[is.finite(target)])
  if (length(targets) == 0L) {
    return(x)
  }
  if (!is.null(by)) {
    has_all_x <- !missing(all_x)
    return(snap_time_by(
      x = x,
      targets = targets,
      all_x = if (has_all_x) all_x else x,
      by = by,
      all_by = if (has_all_x) all_by else by,
      has_all_x = has_all_x
    ))
  }
  ref <- if (missing(all_x)) x else c(x, all_x)
  snap_time_single(x = x, targets = targets, ref = ref)
}

# Snap one profile's times `x` to finite `targets`, using `ref` as the full set
# of times for exact-match and order-preservation checks.
snap_time_single <- function(x, targets, ref = x) {
  vals <- unique(ref[is.finite(ref)])
  if (length(vals) == 0L) {
    return(x)
  }
  exact_targets <- targets[targets %in% vals]
  locked_vals <- exact_targets
  remaining_targets <- setdiff(targets, exact_targets)
  if (length(remaining_targets) == 0L) {
    return(x)
  }
  for (t_ref in remaining_targets) {
    free_vals <- setdiff(vals, locked_vals)
    if (length(free_vals) == 0L) {
      break
    }
    near_mask <- time_same(free_vals, t_ref) %in% TRUE
    if (!any(near_mask)) {
      next
    }
    cand <- free_vals[near_mask]
    dists <- abs(cand - t_ref)
    best <- cand[dists == min(dists)]
    if (length(best) != 1L) {
      next
    }
    other <- setdiff(vals, best)
    if (t_ref %in% other || any((other < best) != (other < t_ref))) {
      next
    }
    x[x %in% best] <- t_ref
    vals[vals %in% best] <- t_ref
    locked_vals <- c(locked_vals, t_ref)
  }
  x
}

# Apply snap_time_single() independently within each level of `by`, touching
# only levels that contain a non-exact value within `time_same()` of a target.
snap_time_by <- function(x, targets, all_x, by, all_by, has_all_x) {
  if (has_all_x && (is.null(all_by) || length(all_by) != length(all_x))) {
    rlang::abort(
      sprintf(
        "`all_by` must have the same length as `all_x` (%d), not %d.",
        length(all_x), length(all_by)
      ),
      class = "pknca_error_snap_time_by_length"
    )
  }
  ux <- unique(x[is.finite(x)])
  cand_x <- setdiff(ux, targets)
  if (length(cand_x) == 0L) {
    return(x)
  }
  near_mask <- rep(FALSE, length(cand_x))
  for (t_ref in targets) {
    near_mask <- near_mask | (time_same(cand_x, t_ref) %in% TRUE)
  }
  if (!any(near_mask)) {
    return(x)
  }
  near_vals <- cand_x[near_mask]
  affected_by <- unique(by[x %in% near_vals])
  grp_x <- match(by, affected_by)
  idx_by_x <- split(seq_along(x), grp_x)
  idx_by_all <-
    if (has_all_x) {
      split(seq_along(all_x), match(all_by, affected_by))
    } else {
      NULL
    }
  for (key in names(idx_by_x)) {
    idx_x <- idx_by_x[[key]]
    x_sub <- x[idx_x]
    ref_sub <-
      if (has_all_x) {
        idx_all <- idx_by_all[[key]]
        if (is.null(idx_all)) x_sub else c(x_sub, all_x[idx_all])
      } else {
        x_sub
      }
    x[idx_x] <- snap_time_single(x = x_sub, targets = targets, ref = ref_sub)
  }
  x
}

# Sort times and drop the ones that repeat, treating times that differ only by
# floating-point representation as one time.
sort_unique_time <- function(x) {
  x <- sort(x)
  if (length(x) < 2) {
    return(x)
  }
  x[c(TRUE, !time_same(x[-1], x[-length(x)]))]
}

# Replace times that differ only by floating-point representation (within
# time_same()) with a single value per group (its median), preserving input
# order and leaving separated times untouched.
canonical_time <- function(x) {
  idx <- which(!is.na(x))
  if (length(idx) < 2L) {
    return(x)
  }
  ord <- idx[order(x[idx])]
  xs <- x[ord]
  is_new <- c(TRUE, !time_same(xs[-1], xs[-length(xs)]))
  grp <- cumsum(is_new)
  reps <- xs[is_new]
  if (all(xs == reps[grp])) {
    return(x)
  }
  reps <-
    vapply(
      X = split(xs, grp),
      FUN = stats::median,
      FUN.VALUE = numeric(1),
      USE.NAMES = FALSE
    )
  x[ord] <- reps[grp]
  x
}

# Is there a sample that bounds an interval at this time?
#
# The window only reaches backward.  A sample drawn after the boundary belongs
# to what follows it rather than to the boundary:  a concentration drawn after a
# dose is not the predose concentration, and a sample drawn after the dose that
# ends a dosing interval carries that dose's drug, so neither can stand in for
# the sample at the boundary.  A sample drawn a little early can, which is what
# a predose sample at -0.05 hours and a trough at 167.5 instead of 168 are.
time_has_boundary_sample <- function(boundary, time.conc, window = 0) {
  if (length(time.conc) == 0) {
    return(FALSE)
  }
  any(
    time_same(time.conc, boundary) |
      (time.conc < boundary & (boundary - time.conc) <= window)
  )
}

# The cycle of each of the sorted dose times `x` of a regimen that repeats
# every `tau` with doses at `offsets` within the period (from the first dose,
# as find.dose.regimen() reports them), and the place in the period (the index
# of the offset) that each dose is at.  Each dose is matched to its nearest
# offset, so a dose recorded a little early stays in its own cycle rather than
# falling into the one before it.
dose_cycles <- function(x, tau, offsets = 0) {
  since_first <- x - x[1]
  phase <- since_first %% tau
  distance <- abs(outer(phase, offsets, "-"))
  distance <- pmin(distance, tau - distance)
  position <- max.col(-distance, ties.method = "first")
  list(index = round((since_first - offsets[position]) / tau), position = position)
}

# Do the doses of one cycle fit it?  Each must be at its own place in the
# period (two doses at one place are less than a period apart, so they are not
# one cycle), a complete cycle fills every place, and no other dose may come
# after the cycle starts.  `in_cycle` marks the cycle's doses among `x`.
cycle_doses_fit <- function(x, in_cycle, position, n_offsets, complete) {
  places <- position[in_cycle]
  filled <- if (complete) length(places) == n_offsets else length(places) <= n_offsets
  start <- min(x[in_cycle])
  later_other <- !in_cycle & x > start & !time_same(x, start)
  anyDuplicated(places) == 0 && filled && !any(later_other)
}

# The dose that starts the last dosing cycle.
#
# A regimen giving more than one dose per interval ends its record partway
# through a cycle, and the interval to summarize is the whole cycle, not the
# last `tau` of the record:  twice-daily doses ending at 106 hours have their
# last cycle running from 96 to 120 hours, and an interval from 106 to 130
# would contain the unrecorded dose at 120.
#
# When the doses of the last cycle do not fit it (see cycle_doses_fit()), such
# as two doses less than a period apart, the last dose starts the last cycle,
# so the interval after it never contains a recorded dose.
last_cycle_start <- function(x, tau, offsets = 0) {
  cycles <- dose_cycles(x, tau, offsets)
  last <- cycles$index == max(cycles$index)
  if (!cycle_doses_fit(x, last, cycles$position, length(offsets), complete = FALSE)) {
    return(max(x))
  }
  min(x[last])
}

# How far the spacing from one cycle to the next may be from the period for the
# cycle to be complete, as a fraction of the period (the `tol` of
# find.dose.regimen())
interval_cycle_tolerance <- 0.2

#' Find the repeating interval within a vector of doses
#'
#' The regimen is found with [find.dose.regimen()], and the interval is the
#' period of its segment with the most doses (the latest of those when segments
#' tie).  In brief, the dose times are sorted and times that repeat are dropped;
#' equally spaced doses give their spacing; a pattern of more than one dose per
#' interval that repeats over at least two complete intervals gives the interval
#' it repeats over; doses scattered within a tolerance of one spacing give their
#' median spacing; and otherwise runs of the same spacing form the regimen, with
#' the gaps between them read as missed doses (a whole number of intervals) or
#' doses off schedule.  Times are compared on the log scale within `tol` and
#' `snap.tol` of [find.dose.regimen()], so a dose recorded at 23.6 hours is a
#' daily dose.
#'
#' Looking for a repeating pattern before reading anything as a missed dose is
#' what keeps a regimen with a regular gap in it, such as dosing three times a
#' day at 0, 6, and 12 hours, from being reported as a 6 hour interval with a
#' dose missing overnight.
#'
#' The intervals are matched to `tau.choices` when it is given.  When it is `NA`
#' (the default), they are matched to the built-in nominal intervals listed in
#' [find.dose.regimen()], in the unit `timeu`.  **Without a time unit, the times
#' are taken to be hours**, so `find.tau(c(0, 24, 50))` is 24 (once daily)
#' rather than the median spacing of 25; times in another unit should give
#' `timeu`, or they are compared with intervals in hours and an interval that
#' matches none of them gives a `"pknca_warning_tau_not_nominal"` warning.
#' The warnings of [find.dose.regimen()] are given here as well, notably
#' `"pknca_warning_tau_irregular_dosing"` for missed doses or doses off schedule.
#'
#' @inheritParams find.dose.regimen
#' @param x the vector to find the interval within
#' @param na.action What to do with NAs in `x`
#' @returns `NA` when there are no dose times or no interval repeats, 0 for a
#'   single dose time, and otherwise the repeating interval.
#' @family Interval determination
#' @examples
#' # Equally spaced doses give their spacing
#' find.tau(c(0, 24, 48, 72))
#' # Twice-daily dosing repeats daily although no two doses are a day apart
#' find.tau(c(0, 10, 24, 34, 48, 58), tau.choices = c(12, 24))
#' # Dose times as recorded, with the unit known
#' find.tau(c(0, 23.6, 48, 72.4, 96), timeu = "hr")
#' @export
find.tau <- function(x, na.action=stats::na.omit,
                     options=list(),
                     tau.choices=NULL,
                     timeu=NULL) {
  x <- na.action(x)
  # An na.action that keeps NA, such as na.pass, leaves no NA to detect from
  x <- x[!is.na(x)]
  if (length(x) == 0) {
    return(NA)
  }
  regimen_tau(find.dose.regimen(x, tau.choices=tau.choices, timeu=timeu, options=options))
}

# The tau of a regimen table from find.dose.regimen():  the period of the
# segment with the most doses, 0 for a single dose, and NA when nothing repeats
regimen_tau <- function(regimen) {
  primary <- regimen_primary(regimen)
  if (regimen$n_doses[primary] == 1) {
    return(0)
  }
  ret <- regimen$interval[primary]
  if (is.na(ret)) {
    return(NA)
  }
  ret
}

# The time unit of one group's times, for matching its dosing interval to the
# nominal intervals of find.dose.regimen():  the unit given to PKNCAconc() as a
# value; or the one unit in the group's unit column, read from the group's
# columns when the unit column is a grouping column and otherwise from its rows
# (the pooled samples, with sparse PK).  NULL when no unit is given, which
# find.dose.regimen() takes to be hours (as date-times are converted to hours).
# NA when a unit is given but cannot be used:  the group's rows give more than
# one unit, or the unit cannot be converted to hours (a unit may be any label).
# Without the units package a unit outside `pknca_difftime_unit_map` cannot be
# checked, and is handed on for find.dose.regimen() to say so.
pknca_group_timeu <- function(o_conc, data_conc = NULL, data_sparse_conc = NULL,
                              group = NULL) {
  timeu <- o_conc$units[["timeu"]]
  column <- o_conc$columns[["timeu"]]
  if (is.null(timeu) && !is.null(column)) {
    rows <- if (column %in% names(group)) group else if (is.null(data_sparse_conc)) data_conc else data_sparse_conc
    timeu <- unique(as.character(rows[[column]]))
    timeu <- timeu[!is.na(timeu)]
    if (length(timeu) == 0) {
      return(NULL)
    }
  }
  if (is.null(timeu)) {
    return(NULL)
  }
  timeu <- as.vector(timeu)
  if (length(timeu) != 1) {
    return(NA_character_)
  }
  if (is.na(pknca_hours_factor(timeu))) {
    if (!pknca_has_package("units")) {
      return(timeu)
    }
    return(NA_character_)
  }
  timeu
}

# The unit column to carry with each group's concentration data, so that
# pknca_group_timeu() can read it:  none when the unit is a value, and none
# when the column is already carried as a grouping column or a column that the
# calculations use, where carrying it twice would collide.
pknca_timeu_extra_col <- function(o_conc) {
  column <- o_conc$columns$timeu
  carried <-
    c(
      unlist(o_conc$columns$groups), o_conc$columns$subject,
      o_conc$columns$concentration, o_conc$columns$time, o_conc$columns[["volume"]],
      o_conc$columns$duration, o_conc$columns$include_half.life,
      o_conc$columns$exclude_half.life, o_conc$columns$lloq
    )
  if (is.null(column) || column %in% carried) {
    return(character(0))
  }
  as.character(column)
}

# The time unit of each group of a split PKNCAdata object (see
# full_join_PKNCAdata()), as a list with one element per row
pknca_split_timeu <- function(splitdata, group_info, o_conc) {
  ret <- vector("list", nrow(splitdata))
  for (idx in seq_len(nrow(splitdata))) {
    timeu <-
      pknca_group_timeu(
        o_conc = o_conc,
        data_conc = splitdata$data_conc[[idx]],
        data_sparse_conc = splitdata[["data_sparse_conc"]][[idx]],
        group = group_info[idx, , drop = FALSE]
      )
    if (!is.null(timeu)) {
      ret[[idx]] <- timeu
    }
  }
  ret
}

# Gathering the dose regimen warnings of one group (the
# "pknca_warning_dose_regimen" class of find.dose.regimen() and
# resolve_dose_tau()), and its message that the units package is missing, so
# that each is given once for the group, with the group named, rather than once
# for every interval and every parameter that needed tau.  While the group's
# intervals are chosen, the other warnings of choose.auc.intervals() and
# dose_route_for_intervals() (such as "pknca_warning_no_tau_for_intervals") are
# gathered too, so that they name the group as well.
pknca_regimen_warning_collector <- function() {
  collector <- new.env(parent = emptyenv())
  collector$conditions <- list()
  collector
}

# Evaluate `expr`, keeping its dose regimen warnings in `collector`.  With
# `all_pknca = TRUE` (interval selection, where every PKNCA warning concerns the
# group) any warning with a `pknca_warning_*` class is kept, so that a warning
# added there names its group without being listed here; other warnings pass
# through unchanged.
pknca_collect_regimen_warnings <- function(expr, collector, all_pknca = FALSE) {
  withCallingHandlers(
    expr,
    warning = function(cnd) {
      if (inherits(cnd, "pknca_warning_dose_regimen") ||
          (all_pknca && any(startsWith(class(cnd), "pknca_warning_")))) {
        pknca_keep_regimen_warning(cnd, collector)
      }
    },
    pknca_message_tau_units_fallback = function(cnd) pknca_keep_regimen_warning(cnd, collector)
  )
}

# Keep one dose regimen warning or message (by class and message) and muffle it
pknca_keep_regimen_warning <- function(cnd, collector) {
  key <- paste(class(cnd)[1], conditionMessage(cnd))
  collector$conditions[[key]] <- cnd
  rlang::cnd_muffle(cnd)
}

# Evaluate `expr` for one group, giving its PKNCA warnings once each, prefixed
# with the group.  They are given on the way out, so an error in
# `expr` does not lose the warnings that came before it.
pknca_with_regimen_warnings <- function(expr, prefix) {
  collector <- pknca_regimen_warning_collector()
  on.exit(pknca_emit_regimen_warnings(collector, prefix), add = TRUE)
  pknca_collect_regimen_warnings(expr, collector, all_pknca = TRUE)
}

# Give the kept warnings, each once, prefixed with the group
pknca_emit_regimen_warnings <- function(collector, prefix) {
  for (cnd in collector$conditions) {
    text <- paste0(prefix, sub("\n$", "", conditionMessage(cnd)))
    own_class <-
      setdiff(class(cnd), c("rlang_warning", "warning", "rlang_message", "message", "condition"))
    if (inherits(cnd, "message")) {
      rlang::inform(text, class = own_class)
    } else {
      rlang::warn(text, class = own_class)
    }
  }
  invisible(NULL)
}

# Indices of the dose(s) governing an interval [start, end).
# Prefers the latest dose(s) at or before `start` (`dose_time <= start`, within
# `time_same()`, all ties kept); when none exists, falls back to the earliest
# dose(s) strictly before `end` (`dose_time < end`, excluding `time_same()`
# ties with `end`, all ties kept).  Missing `dose_time` values are ignored, and
# a missing `start` gives no governing doses.
governing_dose_indices <- function(dose_time, start, end = Inf) {
  if (is.null(dose_time) || length(dose_time) == 0L ||
      length(start) != 1L || is.na(start)) {
    return(integer(0))
  }
  valid <- which(!is.na(dose_time))
  if (length(valid) == 0L) {
    return(integer(0))
  }
  t_valid <- dose_time[valid]
  at_start <- if (is.finite(start)) time_same(t_valid, start) else FALSE
  prior <- valid[t_valid <= start | at_start]
  if (length(prior) > 0L) {
    max_time <- max(dose_time[prior])
    return(prior[time_same(dose_time[prior], max_time)])
  }
  if (length(end) != 1L || is.na(end)) {
    return(integer(0))
  }
  at_end <- if (is.finite(end)) time_same(t_valid, end) else FALSE
  within <- valid[t_valid < end & !at_end]
  if (length(within) == 0L) {
    return(integer(0))
  }
  min_time <- min(dose_time[within])
  within[time_same(dose_time[within], min_time)]
}

# Latest sample time in [start, end] (matching the bounds within time_same()),
# or NA_real_ when there is none.
interval_last_sample_time <- function(time, start, end = Inf) {
  if (is.null(time) || length(time) == 0L ||
      length(start) != 1L || is.na(start) ||
      length(end) != 1L || is.na(end)) {
    return(NA_real_)
  }
  valid <- time[!is.na(time)]
  if (length(valid) == 0L) {
    return(NA_real_)
  }
  at_start <- if (is.finite(start)) time_same(valid, start) else FALSE
  at_end <- if (is.finite(end)) time_same(valid, end) else FALSE
  in_ivl <- (valid >= start | at_start) & (valid <= end | at_end)
  if (any(in_ivl)) max(valid[in_ivl]) else NA_real_
}

# The route to build an interval for, from the route and duration recorded with
# the doses.  `PKNCAdose()` records the route as extravascular or intravascular
# and the way the drug entered the vein as a duration, while the parameter
# classification names the two separately (see `pknca_routes()`).  When
# `time.dose` and `last_sample_time` are given, an intravascular infusion whose
# end (`time.dose + duration`) reaches or passes `last_sample_time` is
# `"iv_continuous_infusion"`.  When more than one route is present, warns with
# `pknca_warning_multiple_dose_routes` and returns the route class of the first
# non-NA entry.
dose_route_for_intervals <- function(route=NULL, duration=NULL,
                                     time.dose=NULL,
                                     last_sample_time=NULL) {
  if (is.null(route) || length(route) == 0 || all(is.na(route))) {
    return("extravascular")
  }
  keep <- !is.na(route)
  route <- tolower(route[keep])
  if (length(unique(route)) > 1) {
    rlang::warn(
      sprintf(
        paste0(
          "More than one dosing route in a group (%s); each interval uses ",
          "the route of its governing dose"
        ),
        paste(unique(route), collapse = ", ")
      ),
      class = "pknca_warning_multiple_dose_routes"
    )
  }
  route <- route[1]
  if (!identical(route, "intravascular")) {
    return("extravascular")
  }
  dur <-
    if (!is.null(duration) && length(duration) == length(keep)) {
      duration[keep][1]
    } else if (!is.null(duration) && length(duration) > 0) {
      duration[1]
    } else {
      NA_real_
    }
  bolus <- is.na(dur) || isTRUE(dur == 0)
  if (bolus) {
    return("iv_bolus")
  }
  dose_t <-
    if (!is.null(time.dose) && length(time.dose) == length(keep)) {
      time.dose[keep][1]
    } else if (!is.null(time.dose) && length(time.dose) > 0) {
      time.dose[1]
    } else {
      NA_real_
    }
  if (!is.null(last_sample_time) && length(last_sample_time) == 1L &&
      !is.na(last_sample_time) && !is.na(dose_t)) {
    end_infusion <- dose_t + dur
    if (end_infusion >= last_sample_time ||
        (is.finite(end_infusion) && is.finite(last_sample_time) &&
         time_same(end_infusion, last_sample_time))) {
      return("iv_continuous_infusion")
    }
  }
  "iv_infusion"
}

# Route class of the governing dose(s) for an interval [start, end), combining
# governing_dose_indices(), NA-route filtering, and dose_route_for_intervals().
# When dose times are absent (or `start` is NULL), all non-NA routes govern.
# The C0-back-extrapolated bolus class (`"iv_bolus"`) applies only when the
# interval holds a single dose (the governing dose(s) plus any doses with times
# in (governing time, end), or every dose given when dose times are absent);
# c0 is not calculated for more than one dose, so bolus inputs would give NA.
governing_route <- function(route, duration = NULL, time.dose = NULL,
                            start = NULL, end = Inf,
                            last_sample_time = NULL) {
  if (is.null(route) || length(route) == 0L || all(is.na(route))) {
    return("extravascular")
  }
  has_times <-
    !is.null(time.dose) &&
    length(time.dose) == length(route) &&
    !all(is.na(time.dose)) &&
    !is.null(start)
  if (has_times) {
    idx_gov <- governing_dose_indices(time.dose, start = start, end = end)
    idx <- idx_gov[!is.na(route[idx_gov])]
    if (length(idx) == 0L) {
      return("extravascular")
    }
  } else {
    idx <- which(!is.na(route))
  }
  dur <-
    if (!is.null(duration) && length(duration) == length(route)) {
      duration[idx]
    } else if (!is.null(duration) && length(duration) == 1L) {
      duration
    } else {
      NULL
    }
  t_gov <- if (has_times) time.dose[idx] else NULL
  ret <-
    dose_route_for_intervals(
      route = route[idx],
      duration = dur,
      time.dose = t_gov,
      last_sample_time = last_sample_time
    )
  # c0 is not calculated when an interval holds more than one dose, so the
  # C0-back-extrapolated bolus inputs would give NA; fall back to the
  # plain-basis class (continuous infusion if any held IV dose is one, else
  # infusion).  The interval holds the governing dose(s) and every later dose
  # before `end`; a dose without a route, or without a time when times are
  # given, cannot be placed and is not counted.
  if (identical(ret, "iv_bolus") && length(route) > 1L) {
    held <-
      if (has_times) {
        gov_time <- time.dose[idx[1L]]
        later <-
          if (!is.null(end) && length(end) == 1L && !is.na(end)) {
            at_gov <-
              if (is.finite(gov_time)) {
                time_same(time.dose, gov_time) %in% TRUE
              } else {
                FALSE
              }
            at_end <-
              if (is.finite(end)) {
                time_same(time.dose, end) %in% TRUE
              } else {
                FALSE
              }
            which(
              !is.na(route) & !is.na(time.dose) &
                time.dose > gov_time & !at_gov &
                time.dose < end & !at_end
            )
          } else {
            integer(0)
          }
        unique(c(idx, later))
      } else {
        idx
      }
    if (length(held) > 1L) {
      ret <- "iv_infusion"
      dur_all <-
        if (is.null(duration)) {
          NULL
        } else if (length(duration) == length(route)) {
          duration
        } else if (length(duration) == 1L) {
          rep(duration, length(route))
        } else {
          NULL
        }
      if (!is.null(dur_all)) {
        iv_inf_idx <-
          held[
            tolower(as.character(route[held])) %in% "intravascular" &
              !is.na(dur_all[held]) &
              dur_all[held] > 0
          ]
        for (k in iv_inf_idx) {
          rk <-
            dose_route_for_intervals(
              route = route[k],
              duration = dur_all[k],
              time.dose = if (has_times) time.dose[k] else NULL,
              last_sample_time = last_sample_time
            )
          if (identical(rk, "iv_continuous_infusion")) {
            ret <- rk
            break
          }
        }
      }
    }
  }
  ret
}

# Resolve the route for one interval built by choose.auc.intervals() from the
# governing dose's recorded route and duration (upgrading an infusion lasting
# through the interval's last sample to `"iv_continuous_infusion"`).
interval_route_for_build <- function(route, time.conc, time_dosing,
                                     duration.dosing, start, end,
                                     route.dosing = NULL) {
  if (is.null(route.dosing)) {
    if (!(route %in% c("iv_bolus", "iv_infusion")) ||
        (is.null(duration.dosing) && identical(route, "iv_infusion"))) {
      return(route)
    }
    # Without recorded dose routes, every dose takes the intravenous `route`
    route.dosing <- rep("intravascular", length(time_dosing))
  }
  gov <- governing_dose_indices(time_dosing, start = start, end = end)
  if (length(gov) == 0L) {
    return(route)
  }
  last_t <- interval_last_sample_time(time.conc, start = start, end = end)
  governing_route(
    route = route.dosing,
    duration = duration.dosing,
    time.dose = time_dosing,
    start = start,
    end = end,
    last_sample_time = last_t
  )
}

# Row count of a nested dose table (0L when NULL).
data_dose_nrow <- function(dd) {
  if (is.null(dd)) 0L else nrow(dd)
}

# Match rows of `x` to rows of `y` on `by` with left-join semantics.  Uses
# pknca_join_keyed() directly when `y` has unique keys on `by`, nests `y` onto
# unique keys before pknca_join_keyed() when `y` is finer than `by`, and pairs
# directly without a join when `by` is empty.
match_governing_groups <- function(x, y, by) {
  extra_cols <- setdiff(names(y), names(x))
  if (length(by) == 0L) {
    if (nrow(y) == 1L) {
      for (col in extra_cols) {
        x[[col]] <- rep(y[[col]], nrow(x))
      }
      return(x)
    }
    x_idx <- rep(seq_len(nrow(x)), each = nrow(y))
    y_idx <- rep(seq_len(nrow(y)), times = nrow(x))
    out <- x[x_idx, , drop = FALSE]
    rownames(out) <- NULL
    for (col in extra_cols) {
      out[[col]] <- y[[col]][y_idx]
    }
    return(out)
  }
  if (!anyDuplicated(y[, by, drop = FALSE])) {
    return(
      pknca_join_keyed(
        x = x,
        y = y,
        by = by,
        relationship = "many-to-one",
        type = "left"
      )
    )
  }
  nest_col <- pknca_unique_names(c(names(x), names(y)), ".pknca_match")[[1L]]
  y_nested <- tidyr::nest(y, data_results = !dplyr::all_of(by))
  names(y_nested)[names(y_nested) == "data_results"] <- nest_col
  joined <- pknca_join_keyed(
    x = x,
    y = y_nested,
    by = by,
    relationship = "many-to-one",
    type = "left"
  )
  tidyr::unnest(joined, cols = dplyr::all_of(nest_col), keep_empty = TRUE)
}

# Fallback for sparse dose mismatch during non-fatal interval validation.
prepare_dose_mismatch_fallback <- function(e, o_dose) {
  prepare_PKNCAdose_general(o_dose)
}

# Prepare nested dose groups via prepare_PKNCAdose(), optionally falling back
# to per-subject dose groups when sparse subjects disagree during validation.
prepare_dose_for_governing <- function(o_dose, sparse, subject_col,
                                       allow_sparse_mismatch = FALSE) {
  if (!sparse || !allow_sparse_mismatch) {
    return(prepare_PKNCAdose(
      o_dose, sparse = sparse, subject_col = subject_col
    ))
  }
  tryCatch(
    prepare_PKNCAdose(o_dose, sparse = TRUE, subject_col = subject_col),
    pknca_error_sparse_dose_mismatch = purrr::partial(
      prepare_dose_mismatch_fallback,
      o_dose = o_dose
    )
  )
}

# Evaluate governing dose presence, prior-dose time, and route class for each
# row of the interval-dose(-conc) joined table.
resolve_joined_governing_doses <- function(joined, has_dose_time, need_route,
                                           na_bounds_as_na) {
  n_joined <- nrow(joined)
  j_has_dose <- rep(FALSE, n_joined)
  j_time <- rep(NA_real_, n_joined)
  j_class <- if (need_route) rep("extravascular", n_joined) else NULL
  start_num <- if (has_dose_time) pknca_interval_bound_number(joined$start)
  end_num <- if (has_dose_time) pknca_interval_bound_number(joined$end)
  has_conc_col <- "data_conc" %in% names(joined)

  n_d <- vapply(joined$data_dose, FUN = data_dose_nrow, FUN.VALUE = integer(1))
  fast <- rep(FALSE, n_joined)
  if (has_dose_time && (!need_route || !has_conc_col) && any(n_d > 0L)) {
    # One-step path for intervals with one dose exactly at `start`, no other
    # dose at or near `start` or inside `(start, end)`, and finite start.
    has_d <- which(n_d > 0L)
    all_dd <- dplyr::bind_rows(joined$data_dose[has_d])
    row_of_dose <- rep(has_d, times = n_d[has_d])
    dt_all <- pknca_interval_bound_number(all_dd$time)
    s_d <- start_num[row_of_dose]
    e_d <- end_num[row_of_dose]
    at_s <- !is.na(dt_all) & !is.na(s_d) & dt_all == s_d
    near_s <- !at_s & !is.na(dt_all) & is.finite(s_d) &
      abs(dt_all - s_d) <= time_tolerance(dt_all, s_d)
    in_open <- !is.na(dt_all) & !is.na(s_d) & !is.na(e_d) &
      dt_all > s_d & dt_all < e_d
    fast <-
      is.finite(start_num) & !is.na(end_num) &
      tabulate(row_of_dose[at_s], n_joined) == 1L &
      tabulate(row_of_dose[is.na(dt_all) | near_s | in_open], n_joined) == 0L
    if (any(fast)) {
      j_has_dose[fast] <- TRUE
      j_time[fast] <- start_num[fast]
      if (need_route) {
        d_idx <- which(at_s & fast[row_of_dose])
        is_iv <- tolower(as.character(all_dd$route[d_idx])) %in% "intravascular"
        dur_d <- all_dd[["duration"]]
        is_inf <-
          if (is.null(dur_d)) {
            rep(FALSE, length(d_idx))
          } else {
            !is.na(dur_d[d_idx]) & dur_d[d_idx] > 0
          }
        j_class[row_of_dose[d_idx][is_iv]] <-
          ifelse(is_inf[is_iv], "iv_infusion", "iv_bolus")
      }
    }
  }

  for (j in which(n_d > 0L & !fast)) {
    dd <- joined$data_dose[[j]]
    if (has_dose_time) {
      dt <- pknca_interval_bound_number(dd$time)
    }
    j_has_dose[j] <- TRUE
    start_j <- if (has_dose_time) start_num[j] else NULL
    end_j <- if (has_dose_time) end_num[j] else Inf
    if (has_dose_time &&
        (is.na(start_j) || (na_bounds_as_na && is.na(end_j)))) {
      if (need_route && na_bounds_as_na) {
        j_class[j] <- NA_character_
      }
      next
    }
    if (has_dose_time) {
      gov <- governing_dose_indices(
        dose_time = dt, start = start_j, end = end_j
      )
      if (length(gov) == 0L) {
        next
      }
      gov_time <- dt[gov[1L]]
      if (gov_time <= start_j ||
          (is.finite(start_j) && time_same(gov_time, start_j))) {
        j_time[j] <- gov_time
      }
    }
    if (need_route) {
      dur <- dd[["duration"]]
      last_t <- NULL
      if (has_conc_col && has_dose_time &&
          !is.null(dur) && any(!is.na(dur) & dur > 0)) {
        dc <- joined$data_conc[[j]]
        if (!is.null(dc) && nrow(dc) > 0L) {
          last_t <- interval_last_sample_time(
            time = pknca_interval_bound_number(dc$time),
            start = start_j,
            end = end_j
          )
        }
      }
      j_class[j] <- governing_route(
        route = dd$route,
        duration = dur,
        time.dose = if (has_dose_time) dt else NULL,
        start = start_j,
        end = end_j,
        last_sample_time = last_t
      )
    }
  }
  list(has_dose = j_has_dose, time = j_time, route_class = j_class)
}

# Batch-resolve governing dose presence, prior-dose time, route, and route
# class for each row of an intervals or results data.frame by reusing pk.nca()'s
# conversion, nesting, group-join, and governing_route() path.
resolve_interval_governing_doses <- function(
  intervals, o_dose, o_conc = NULL, groups = NULL, has_dose_time = NULL,
  need_route = TRUE, quiet = FALSE, na_bounds_as_na = FALSE
) {
  checkmate::assert_data_frame(intervals)
  checkmate::assert_character(groups, any.missing = FALSE, null.ok = TRUE)
  checkmate::assert_flag(has_dose_time, null.ok = TRUE)
  checkmate::assert_flag(need_route)
  checkmate::assert_flag(quiet)
  checkmate::assert_flag(na_bounds_as_na)

  n_rows <- nrow(intervals)
  out <- data.frame(
    has_dose = rep(FALSE, n_rows),
    time = rep(NA_real_, n_rows),
    stringsAsFactors = FALSE
  )
  if (need_route) {
    out$route <- rep("extravascular", n_rows)
    out$route_class <- rep("extravascular", n_rows)
  }
  if (n_rows == 0L || is.null(o_dose) || identical(o_dose, NA)) {
    return(out)
  }

  for (col_slot in c("route", "duration")) {
    col <- o_dose$columns[[col_slot]]
    if (length(col) == 1L && !(col %in% names(o_dose$data))) {
      o_dose$columns[[col_slot]] <- NULL
    }
  }
  if (need_route && length(o_dose$columns$route) != 1L) {
    return(out)
  }

  if (is.null(has_dose_time)) {
    has_dose_time <-
      length(o_dose$columns$time) == 1L &&
      all(c("start", "end") %in% names(intervals))
  }
  dose_raw <- as.data.frame(o_dose)
  keep_dose <- is.na(normalize_exclude(o_dose))
  if (has_dose_time) {
    keep_dose <- keep_dose & !is.na(dose_raw[[o_dose$columns$time]])
  }
  if (!any(keep_dose)) {
    return(out)
  }

  has_infusion <- FALSE
  if (need_route) {
    r_kept <- tolower(as.character(dose_raw[[o_dose$columns$route]][keep_dose]))
    is_iv <- !is.na(r_kept) & r_kept == "intravascular"
    d_col <- o_dose$columns$duration
    d_kept <- if (length(d_col) == 1L) as.numeric(dose_raw[[d_col]][keep_dose])
    has_infusion <- !is.null(d_kept) && any(is_iv & !is.na(d_kept) & d_kept > 0)
    if (!any(is_iv) && na_bounds_as_na &&
        (!has_dose_time ||
         (!anyNA(intervals$start) && !anyNA(intervals$end)))) {
      return(out)
    }
  }

  has_conc <- !is.null(o_conc) && !identical(o_conc, NA)
  conc_groups <- if (has_conc) pknca_conc_group_cols(o_conc) else character(0)
  dose_groups <- unlist(o_dose$columns$groups, use.names = FALSE)
  use_dose_groups <- if (is.null(groups)) dose_groups else groups
  grp_cols <- intersect(
    unique(c(use_dose_groups, conc_groups)),
    names(intervals)
  )
  key_str <-
    if (has_dose_time) {
      pknca_interval_window_key(intervals, grp_cols)
    } else {
      pknca_interval_group_key(intervals, grp_cols)
    }
  first_idx <- which(!duplicated(key_str))
  row_map <- match(key_str, key_str[first_idx])
  iv_cols <- c(grp_cols, if (has_dose_time) c("start", "end"))
  iv_key <- as.data.frame(intervals)[first_idx, iv_cols, drop = FALSE]
  rownames(iv_key) <- NULL
  n_keys <- nrow(iv_key)
  existing_cols <- c(
    names(iv_key),
    names(dose_raw),
    if (has_conc) names(as.data.frame(o_conc))
  )
  row_col <- pknca_unique_names(existing_cols, ".pknca_row")[[1L]]
  iv_key[[row_col]] <- seq_len(n_keys)

  if (has_conc) {
    tmp_num <- pknca_datetime_convert(
      structure(
        list(conc = o_conc, dose = o_dose, intervals = iv_key),
        class = "PKNCAdata"
      ),
      warn = FALSE
    )
    o_conc <- tmp_num$conc
    o_dose <- tmp_num$dose
    iv_key <- tmp_num$intervals
  }

  sparse <- has_conc && is_sparse_pk(o_conc)
  subject_col <-
    if (sparse) conc_original_subject_col(o_conc) else character(0)
  conc_dose <- prepare_dose_for_governing(
    o_dose, sparse = sparse, subject_col = subject_col,
    allow_sparse_mismatch = quiet
  )
  if (has_conc && need_route && has_dose_time && has_infusion) {
    n_conc <- prepare_PKNCAconc(o_conc)
    if (nrow(n_conc) > 0L) {
      dose_grp_cols <- setdiff(names(conc_dose), "data_dose")
      conc_grp_cols <- setdiff(
        names(n_conc), c("data_conc", "data_sparse_conc")
      )
      n_conc_slim <- n_conc[, c(conc_grp_cols, "data_conc"), drop = FALSE]
      conc_dose <- match_governing_groups(
        conc_dose, n_conc_slim, intersect(dose_grp_cols, conc_grp_cols)
      )
    }
  }

  cd_groups <- setdiff(
    names(conc_dose),
    c("data_conc", "data_sparse_conc", "data_dose")
  )
  cd_data_cols <- intersect(c("data_dose", "data_conc"), names(conc_dose))
  by_iv <- intersect(cd_groups, names(iv_key))
  joined <- match_governing_groups(
    iv_key,
    conc_dose[, c(by_iv, cd_data_cols), drop = FALSE],
    by_iv
  )

  resolved <-
    if (quiet) {
      suppressWarnings(
        resolve_joined_governing_doses(
          joined, has_dose_time, need_route, na_bounds_as_na
        ),
        classes = "pknca_warning_multiple_dose_routes"
      )
    } else {
      resolve_joined_governing_doses(
        joined, has_dose_time, need_route, na_bounds_as_na
      )
    }

  row_ids <- joined[[row_col]]
  if (identical(row_ids, seq_len(n_keys))) {
    key_has_dose <- resolved$has_dose
    key_time <- resolved$time
    key_class <- resolved$route_class
  } else {
    key_has_dose <- rep(FALSE, n_keys)
    key_time <- rep(NA_real_, n_keys)
    key_class <- if (need_route) rep("extravascular", n_keys) else NULL
    split_idx <- split(seq_len(nrow(joined)), row_ids)
    for (nm in names(split_idx)) {
      k <- as.integer(nm)
      idx <- split_idx[[nm]]
      key_has_dose[k] <- any(resolved$has_dose[idx])
      t_vals <- resolved$time[idx]
      if (!anyNA(t_vals) && all(time_same(t_vals, t_vals[1L]) %in% TRUE)) {
        key_time[k] <- t_vals[1L]
      }
      if (need_route) {
        u_cls <- unique(resolved$route_class[idx])
        key_class[k] <- if (length(u_cls) == 1L) u_cls else NA_character_
      }
    }
  }

  out$has_dose <- key_has_dose[row_map]
  out$time <- key_time[row_map]
  if (need_route) {
    out$route_class <- key_class[row_map]
    out$route <- pknca_match_route(key_class)$dose_route[row_map]
  }
  out
}

# Single-row template for legacy_interval_table(), cached in the registry
# cache so it is built once per state of the parameter registry.
legacy_interval_template <- function() {
  all_intervals <- get.interval.cols()
  cached <-
    interval_cols_cache_get("legacy_interval_template", all_intervals)
  if (!is.null(cached)) {
    return(cached)
  }
  value <-
    check.interval.specification(
      data.frame(start = 0, end = 1, auclast = TRUE, cmax = TRUE, tmax = TRUE)
    )
  interval_cols_cache_set("legacy_interval_template", value, all_intervals)
  value
}

# The parameters PKNCA chose for an automatically generated interval before
# `pknca_interval_table()` was used, reachable through the
# `auto.interval.method` option so that an analysis written against them can
# still be reproduced.  The single-dose case is the `single.dose.aucs` option
# and is handled by the caller, because it describes the whole analysis rather
# than one interval.
legacy_interval_table <- function(start, end) {
  if (length(start) == 0L || length(end) == 0L) {
    rlang::abort(
      "interval specification has no rows",
      class = "pknca_error_interval_no_rows"
    )
  }
  n <- max(length(start), length(end))
  ret <-
    pknca_interval_replicate_template(
      legacy_interval_template(),
      interval_starts = rep(start, length.out = n),
      interval_ends = rep(end, length.out = n)
    )
  assert_interval_start_end_no_na(ret)
  assert_interval_start_end_type(ret)
  assert_interval_spec_bounds(ret)
  ret
}

# An interval specification with the right columns and classes but no rows
empty_interval_specification <- function() {
  check.interval.specification(data.frame(start=0, end=1, auclast=TRUE))[-1, ]
}

# The share of an interval that may pass with no samples in it before the
# interval is read as a washout rather than as a dosing interval.  A routine
# steady-state profile leaves a long stretch before the trough -- samples at 0,
# 1, 2, 4, 8, and 24 hours leave two thirds of the interval empty -- while two
# treatment periods leave far more:  a two week washout sampled for three days
# leaves nearly four fifths of it.
interval_washout_fraction <- 0.75

# Do the samples carry on to the end of the interval, or do they stop partway
# and leave a washout before the next dose?
#
# Two treatment periods in one group have a dose at the start of each and a
# predose sample before the second, which looks like a dosing interval from its
# boundaries alone.  What tells them apart is the stretch with no samples in it.
# The trough that ends a dosing interval is not counted as filling that stretch,
# because the predose sample of the next period is exactly the sample a washout
# also has.
interval_samples_reach_end <- function(time.conc, start, end) {
  inside <-
    time.conc[
      time.conc > start & time.conc < end &
        !time_same(time.conc, start) & !time_same(time.conc, end)
    ]
  if (length(inside) == 0) {
    return(FALSE)
  }
  (end - max(inside)) <=
    interval_washout_fraction * (end - start) + time_tolerance(end)
}

#' Choose intervals to compute AUCs from time and dosing information
#'
#' Intervals are selected by the following metrics:
#' \enumerate{
#'   \item If there are no dose times, no intervals are generated and a
#'         `"pknca_warning_no_dose_times_for_group"` warning is given.
#'   \item If only one dose is administered and any sample follows it, the
#'         interval runs from the dose to infinity with the parameters
#'         [pknca_interval_table()] gives for a single dose (`auclast`, `cmax`,
#'         `tmax`, `count.conc`, `half.life`, `aucinf.obs`, `aucpext.inf.obs`,
#'         and `cl.inf.obs`, plus `ceoi` for an IV infusion; for an IV bolus,
#'         the C0-back-extrapolated counterparts `aucivlast`, `aucivinf.obs`,
#'         `aucivpext.inf.obs`, `aucivpbext.inf.obs`, and `cl.iv.inf.obs`, plus
#'         `c0` on its own row with no imputation whenever the interval carries
#'         imputation; imputed with `"start_predose_conc0"`).  When
#'         `single.dose.aucs` is set by the user (passed as the argument, in
#'         `options`, or set via [PKNCA.options()] to a value other than the
#'         default), those intervals are used as given instead, shifted to the
#'         dose time with no automatic imputation added, across all routes and
#'         sparse designs alike.
#'   \item If more than one dose is administered, an interval is generated
#'         between any two consecutive doses that have samples at both dose
#'         times and at least one sample between them.  It is a dosing interval
#'         when the samples run up to the next dose, and a single-dose profile
#'         bounded by the next dose when they stop partway and leave a washout.
#'         For a dosing interval, the first recorded dose gets `"first_dose"`
#'         parameters (`cmax`, `tmax`, `count.conc`, and `aucint.inf.obs`, plus
#'         `ceoi` for an IV infusion; for an IV bolus, `aucivint.inf.obs` in
#'         place of `aucint.inf.obs` and `c0` on its own row with no
#'         imputation; no `ctrough` or `half.life`)
#'         with `"start_predose_conc0"` imputation.  Even when recording starts
#'         mid-regimen so the first recorded dose is not the regimen's first
#'         dose, its interval is still treated as a first dose:
#'         `"start_predose_conc0"` carries any predose sample to the dose time,
#'         and `ctrough` and `half.life` are not requested.  A later dosing
#'         interval before the last dose gets `"multiple"` parameters (adding
#'         `ctrough` and `half.life`, with `ceoi` for an IV infusion, or
#'         `aucivint.inf.obs` and `c0` on its own unimputed row for an IV
#'         bolus) with `"start_cmin"` imputation.
#'   \item For the final dose, the dosing interval (\eqn{\tau}) is found with
#'         [find.tau()].  An interval one \eqn{\tau} long is generated when a
#'         sample was taken at its end, with the parameters for a dose at steady
#'         state (adding `cl.int.inf.obs`, or `cl.ivint.inf.obs` for an IV
#'         bolus, to the multiple-dose set, with `"start_predose"` imputation
#'         and `c0` on its own unimputed row for an IV bolus).
#'         It starts at the first dose of the last complete cycle, which
#'         is the last dose itself unless the regimen gives more than one dose
#'         per \eqn{\tau}, so that the interval never contains a dose that was
#'         not recorded.
#'   \item If samples continue beyond \eqn{\tau} after the last dose, the
#'         half-life is calculated from the last dose onward.  If the last dose
#'         has samples after it but gets neither of these, its profile is
#'         calculated to infinity as a single dose.
#'  }
#'
#' When [find.dose.regimen()] finds a change of regimen in the dose times (more
#' than one segment) and the design is not sparse, the intervals follow the
#' segments instead:
#' \itemize{
#'   \item One steady-state interval for each segment, when a sample ends it.
#'         An earlier segment's interval is its last complete cycle, from the
#'         cycle's first dose to the recorded dose one period later (the dose
#'         that starts the next segment, unless a dose was missed before it), so
#'         it never contains a later dose.  The last segment's interval is its
#'         last cycle, one period at the segment's own period.  Like the
#'         interval after the last dose, a steady-state interval needs only a
#'         sample at its end, so it may have as few as two samples.
#'   \item The interval after the first dose, as above.
#'   \item The interval after any other dose only when the dose is sampled
#'         densely:  at least `dense.samples` samples (3 by default) strictly
#'         within one period of its segment after the dose.  A sample counts by
#'         its nominal time when it has one (`time.conc.nominal`), from the
#'         dose's nominal time when that is given (`time.dosing.nominal`), so
#'         that a sample drawn a little late counts where it was scheduled; a
#'         sample without a nominal time counts by its actual time.  Samples at
#'         the same time count once, and samples without a concentration
#'         (`conc` is `NA`) do not count; samples below the limit of
#'         quantification do.  Nominal times must share the actual times'
#'         origin (time since the first dose, for example).  When they restart
#'         instead, as times since the latest dose do, the actual times are
#'         used with a `"pknca_warning_intervals_nominal_restart"` warning.
#'   \item The last dose gets the intervals above at the period of the last
#'         segment, even when an earlier segment has more doses.
#' }
#' A `"pknca_warning_intervals_by_segment"` warning names the segments and the
#' intervals chosen.  It is also a `"pknca_warning_tau_regimen_change"` warning,
#' which it replaces.
#'
#' \eqn{\tau} is matched to the nominal dosing intervals of
#' [find.dose.regimen()] in the time unit `timeu`, taken to be hours when it is
#' not given:  dose times recorded a little early or late give the nominal
#' interval, and an interval that matches none of them, such as dosing every
#' hour, gives a `"pknca_warning_tau_not_nominal"` warning.  With `timeu = NA`
#' (a unit PKNCA cannot use), \eqn{\tau} is found from the dose times alone.
#'
#' Times are matched within a tolerance rather than exactly, so a sample drawn a
#' little before its nominal time still bounds the interval it belongs to.  The
#' window is the `auto.interval.tolerance` option as a fraction of the
#' interval's length, and it only reaches backward:  a sample drawn after a
#' boundary belongs to what follows that boundary, so a concentration drawn
#' after a dose cannot stand in for the predose sample.
#'
#' Setting the `auto.interval.method` option to `"legacy"` calculates the
#' parameter lists PKNCA used before [pknca_interval_table()] was available:
#' the `single.dose.aucs` option for single-dose data (including its default 0
#' to 24 and 0 to `Inf` table; setting `PKNCA.options(single.dose.aucs = )` to
#' the exact default value cannot be told apart from leaving it unset, so use
#' `auto.interval.method = "legacy"` to select that default table), and
#' AUClast, Cmax, and Tmax for each interval of multiple-dose data.  The
#' intervals themselves are found the same way either way.  Passing `route`,
#' `impute`, `duration.dosing`, or `route.dosing` directly to
#' `choose.auc.intervals()` together with `auto.interval.method = "legacy"`
#' stops with `pknca_error_legacy_interval_args`.
#'
#' @inheritParams PKNCA.choose.option
#' @param time.conc Time of concentration measurement
#' @param time.dosing Time of dosing
#' @param single.dose.aucs The AUC specification for single dosing.  When
#'   given (or set in `options`, or set via [PKNCA.options()] to a value other
#'   than the default), single-dose data use these intervals as given, shifted
#'   to the dose time with no automatic imputation added, across all routes and
#'   sparse designs.
#' @param route How the drug was given, as one of [pknca_routes()].
#' @param timeu The time unit of `time.conc` and `time.dosing`; `NULL` when it is
#'   not known, which is taken to be hours; or `NA` when it cannot be used (see
#'   [find.dose.regimen()]).  [PKNCAdata()] gives the time unit of its
#'   concentration data.
#' @param time.conc.nominal,time.dosing.nominal Nominal times of the samples
#'   and of the doses, on the same scale as `time.conc` and `time.dosing` and
#'   the same length, or `NULL`.  They are used, and checked to be numeric, only
#'   to judge whether a dose is sampled densely after a change of regimen.
#'   [PKNCAdata()] gives the `time.nominal` columns of [PKNCAconc()] and
#'   [PKNCAdose()].
#' @param dense.samples The fewest samples within one dosing period after a
#'   dose that make it sampled densely, which gives it an interval after a
#'   change of regimen
#' @param conc The concentrations at `time.conc`, or `NULL`.  Used only to leave
#'   samples without a concentration out of the dense-sampling count.
#' @param sparse Is this a sparse sampling design?  Used to keep
#'   single-regimen interval selection on regimen changes and forwarded to
#'   [pknca_interval_table()] (where sparse and dense designs share the same
#'   parameters and default imputation).
#' @param impute Imputation passed to [pknca_interval_table()] when building
#'   intervals.  `NULL` (the default) writes each interval's context default;
#'   `NA` or `""` leaves imputation unset; a method string writes that method.
#' @param duration.dosing Optional numeric vector of dose durations (length 1
#'   or the length of `time.dosing`).  When given for an intravascular route,
#'   each interval whose governing infusion lasts at least through the last
#'   sample in the interval (`time.dosing + duration.dosing >= last sample`)
#'   uses `"iv_continuous_infusion"` (no `ceoi`).
#' @param route.dosing Optional character (or factor) vector of recorded dose
#'   routes (length 1 or the length of `time.dosing`, `"extravascular"` or
#'   `"intravascular"` as recorded by [PKNCAdose()]).  When given, each
#'   interval's route is resolved from its governing dose's route and duration
#'   rather than from `route` alone.  When omitted, every dose is taken to
#'   have the route given by `route`.
#' @returns A data frame with columns for `start`, `end`, and the parameters to
#'   calculate.  See [check.interval.specification()] for column definitions.
#'   The data frame may have zero rows if no intervals could be found.
#' @family Interval specifications
#' @family Interval determination
#' @seealso [pknca_interval_table()], [pk.calc.auc()], [pk.calc.half.life()],
#'   [PKNCA.options()]
#' @examples
#' # A single dose gives one profile to infinity
#' choose.auc.intervals(c(0, 1, 2, 4, 8, 24), 0)[, c("start", "end")]
#'
#' # Daily dosing with a dense profile on the first and last day
#' choose.auc.intervals(
#'   c(0, 1, 2, 4, 8, 12, 24, 48, 72, 96, 120, 144, 145, 146, 148, 152, 156, 168, 192),
#'   seq(0, 144, by = 24)
#' )[, c("start", "end")]
#' @export
choose.auc.intervals <- function(time.conc, time.dosing,
                                 options=list(),
                                 single.dose.aucs=NULL,
                                 route="extravascular",
                                 sparse=FALSE,
                                 timeu=NULL,
                                 time.conc.nominal=NULL,
                                 time.dosing.nominal=NULL,
                                 dense.samples=3,
                                 conc=NULL,
                                 impute=NULL,
                                 duration.dosing=NULL,
                                 route.dosing=NULL) {
  # Check inputs
  single_dose_aucs_given <-
    !is.null(single.dose.aucs) ||
    if (inherits(options, "pknca_options_merged")) {
      "single.dose.aucs" %in% attr(options, "pknca_user_options", exact = TRUE)
    } else {
      is.list(options) && "single.dose.aucs" %in% names(options)
    }
  single.dose.aucs <- PKNCA.choose.option(
    name = "single.dose.aucs",
    value = single.dose.aucs,
    options = options
  )
  tolerance_fraction <-
    PKNCA.choose.option(name="auto.interval.tolerance", value=NULL, options=options)
  method <-
    PKNCA.choose.option(name="auto.interval.method", value=NULL, options=options)
  if (identical(method, "legacy")) {
    ignored_args <- c(
      if (!missing(route)) "route",
      if (!is.null(impute)) "impute",
      if (!is.null(duration.dosing)) "duration.dosing",
      if (!is.null(route.dosing)) "route.dosing"
    )
    if (length(ignored_args) > 0L) {
      is_single_arg <- length(ignored_args) == 1L
      arg_label <- if (is_single_arg) "Argument" else "Arguments"
      pronoun <- if (is_single_arg) "it" else "them"
      rlang::abort(
        sprintf(
          paste(
            "%s %s cannot be used when `auto.interval.method` is \"legacy\";",
            "use `auto.interval.method = \"builder\"` (the default) or omit",
            "%s."
          ),
          arg_label,
          paste0("`", ignored_args, "`", collapse = ", "),
          pronoun
        ),
        class = "pknca_error_legacy_interval_args"
      )
    }
  }
  route <- match.arg(route, choices=pknca_routes())
  checkmate::assert_flag(sparse)
  checkmate::assert_count(dense.samples, positive=TRUE)
  if (!is.null(impute)) {
    checkmate::assert_string(impute, na.ok = TRUE)
  }
  checkmate::assert_numeric(duration.dosing, null.ok = TRUE)
  if (is.factor(route.dosing)) {
    route.dosing <- as.character(route.dosing)
  }
  checkmate::assert_character(route.dosing, null.ok = TRUE)
  if (anyNA(time.conc)) {
    rlang::abort("time.conc may not have any NA values", class = "pknca_error_timeconc_na")
  }

  if (anyNA(time.dosing)) {
    rlang::abort("time.dosing may not have any NA values", class = "pknca_error_timedosing_na")
  }
  # The samples as given, for judging dense sampling after a change of regimen
  samples_given <- list(time=as.numeric(time.conc), nominal=time.conc.nominal, conc=conc)
  time_dosing_given <- as.numeric(time.dosing)
  duration_dosing_given <- NULL
  if (!is.null(duration.dosing) && length(time_dosing_given) > 0L) {
    if (length(duration.dosing) == 1L) {
      duration_dosing_given <-
        rep(as.numeric(duration.dosing), length(time_dosing_given))
    } else if (length(duration.dosing) == length(time_dosing_given)) {
      duration_dosing_given <- as.numeric(duration.dosing)
    } else {
      rlang::abort(
        sprintf(
          paste0(
            "`duration.dosing` must have length 1 or %d ",
            "(the length of `time.dosing`), not %d"
          ),
          length(time_dosing_given), length(duration.dosing)
        ),
        class = "pknca_error_duration_dosing_length"
      )
    }
  }
  route_dosing_given <- NULL
  if (!is.null(route.dosing) && length(time_dosing_given) > 0L) {
    if (length(route.dosing) == 1L) {
      route_dosing_given <- rep(route.dosing, length(time_dosing_given))
    } else if (length(route.dosing) == length(time_dosing_given)) {
      route_dosing_given <- route.dosing
    } else {
      rlang::abort(
        sprintf(
          paste0(
            "`route.dosing` must have length 1 or %d ",
            "(the length of `time.dosing`), not %d"
          ),
          length(time_dosing_given), length(route.dosing)
        ),
        class = "pknca_error_route_dosing_length"
      )
    }
  }
  time.dosing <- interval_dose_times(time_dosing_given)$time
  time.conc <- sort_unique_time(as.numeric(time.conc))
  if (length(time.dosing) == 0) {
    rlang::warn(
      "No dose times are available, so no intervals can be generated",
      class = "pknca_warning_no_dose_times_for_group"
    )
    return(empty_interval_specification())
  }
  # Every interval needs a sample within it, so a group with no samples after
  # its first dose has nothing to calculate
  if (!any(time.conc > min(time.dosing) & !time_same(time.conc, min(time.dosing)))) {
    return(empty_interval_specification())
  }
  build <- function(start, end, dosing) {
    if (identical(method, "legacy")) {
      return(legacy_interval_table(start=start, end=end))
    }
    ivl_route <-
      interval_route_for_build(
        route = route,
        time.conc = time.conc,
        time_dosing = time_dosing_given,
        duration.dosing = duration_dosing_given,
        start = start,
        end = end,
        route.dosing = route_dosing_given
      )
    pknca_interval_table(
      start=start, end=end, dosing=dosing, route=ivl_route, sparse=sparse,
      tier="common", impute=impute
    )
  }
  if (length(time.dosing) == 1) {
    if (identical(method, "legacy") ||
        single_dose_aucs_given ||
        !is_default_single_dose_aucs(single.dose.aucs)) {
      # `single.dose.aucs` describes the whole single-dose analysis, offset by
      # the dose time so that a dose at a time other than zero still has those
      # intervals relative to itself.
      ret <-
        if (interval_spec_has_current_cols(single.dose.aucs)) {
          single.dose.aucs
        } else {
          check.interval.specification(single.dose.aucs)
        }
      ret$start <- ret$start + time.dosing
      ret$end <- ret$end + time.dosing
      return(ret)
    }
    return(build(start=time.dosing, end=Inf, dosing="single"))
  }

  found <- interval_dose_regimen(time.dosing, options=options, timeu=timeu)
  if (!sparse && nrow(found$regimen) > 1) {
    density <-
      interval_density_inputs(
        samples_given=samples_given, time_dosing_given=time_dosing_given,
        time_dosing_nominal=time.dosing.nominal
      )
    return(
      choose_intervals_by_segment(
        time.conc=time.conc, time.dosing=time.dosing, density=density,
        regimen=found$regimen, build=build,
        tolerance_fraction=tolerance_fraction, dense.samples=dense.samples
      )
    )
  }
  if (!is.null(found$change_warning)) {
    rlang::cnd_signal(found$change_warning)
  }
  pieces <- list()
  for (n in seq_len(length(time.dosing) - 1)) {
    pieces <-
      c(pieces, list(interval_between_doses(time.conc, time.dosing, n, build, tolerance_fraction)))
  }
  last_dose <-
    interval_last_dose(
      time.conc=time.conc, time.dosing=time.dosing, cycle_doses=time.dosing,
      tau=regimen_tau(found$regimen),
      offsets=found$regimen$offsets[[regimen_primary(found$regimen)]],
      build=build, tolerance_fraction=tolerance_fraction
    )
  if (last_dose$no_tau) {
    rlang::warn(
      "The dosing interval could not be determined from the dose times, so no interval was generated for one dosing interval after the last dose",
      class = "pknca_warning_no_tau_for_intervals"
    )
  }
  all_pieces <-
    Filter(is_nonempty_interval_piece, c(pieces, last_dose$pieces))
  if (length(all_pieces) == 0L) {
    return(empty_interval_specification())
  }
  if (length(all_pieces) == 1L) {
    return(all_pieces[[1L]])
  }
  dplyr::bind_rows(all_pieces)
}

# Sorted, unique dose times (see sort_unique_time()), with the nominal time of
# each when the nominal times are given (NULL otherwise)
interval_dose_times <- function(time, nominal = NULL) {
  dose_order <- order(time)
  sorted <- time[dose_order]
  keep <- c(TRUE, !time_same(sorted[-1], sorted[-length(sorted)]))[seq_along(sorted)]
  list(
    time = sorted[keep],
    nominal = if (is.null(nominal)) NULL else nominal[dose_order][keep]
  )
}

# The regimen of the dose times, holding back its warning that the regimen
# changes:  choose_intervals_by_segment() gives that warning with the
# intervals it chose, and the other paths give it as it is
interval_dose_regimen <- function(time.dosing, options, timeu) {
  held <- new.env(parent = emptyenv())
  held$change <- NULL
  regimen <-
    withCallingHandlers(
      find.dose.regimen(time.dosing, options = options, timeu = timeu),
      pknca_warning_tau_regimen_change = function(cnd) interval_hold_warning(cnd, held)
    )
  list(regimen = regimen, change_warning = held$change)
}

# Keep a warning in `held` and muffle it
interval_hold_warning <- function(cnd, held) {
  held$change <- cnd
  rlang::cnd_muffle(cnd)
}

# The interval between dose `n` and the next one, when samples bound it at both
# doses and fall between them; an empty list otherwise.  It is a dosing
# interval when the samples run up to the next dose (the first dose's, when `n`
# is 1) and a single-dose profile when they stop partway and leave a washout.
interval_between_doses <- function(time.conc, time.dosing, n, build, tolerance_fraction) {
  start <- time.dosing[n]
  end <- time.dosing[n + 1]
  window <- tolerance_fraction * (end - start)
  has_sample_between <-
    any(
      time.conc > start & time.conc < end &
        !time_same(time.conc, start) & !time_same(time.conc, end)
    )
  if (!(time_has_boundary_sample(start, time.conc, window) &&
        time_has_boundary_sample(end, time.conc, window) &&
        has_sample_between)) {
    return(list())
  }
  dosing <-
    if (!interval_samples_reach_end(time.conc, start, end)) {
      "single"
    } else if (n == 1) {
      "first_dose"
    } else {
      "multiple"
    }
  build(start=start, end=end, dosing=dosing)
}

# The intervals for the last dose:  the whole of the last complete dosing cycle
# of `cycle_doses` when a sample ends it, the half-life when samples carry on
# past it, and the whole profile when neither applies but samples were taken
# after it.  `no_tau` says that samples followed the last dose but no tau was
# found.
interval_last_dose <- function(time.conc, time.dosing, cycle_doses, tau, offsets, build, tolerance_fraction) {
  pieces <- list()
  last_dose <- max(time.dosing)
  samples_after_last_dose <-
    any(time.conc > last_dose & !time_same(time.conc, last_dose))
  last_dose_interval <- FALSE
  no_tau <- FALSE
  if (!is.na(tau) && tau > 0) {
    # No dose follows the last cycle, so it ends one period after it starts
    cycle_start <- last_cycle_start(cycle_doses, tau, offsets)
    interval_end <- cycle_start + tau
    window <- tolerance_fraction * tau
    if (time_has_boundary_sample(interval_end, time.conc, window)) {
      pieces <-
        c(pieces, list(build(start=cycle_start, end=interval_end, dosing="steady_state")))
      last_dose_interval <- TRUE
    }
    # A sample within the window of the end of the interval is the sample that
    # ends it, not one beyond it
    if (any(time.conc > interval_end & !time_same(time.conc, interval_end) &
            (time.conc - interval_end) > window)) {
      pieces <-
        c(
          pieces,
          list(check.interval.specification(
            data.frame(start=last_dose, end=Inf, half.life=TRUE)
          ))
        )
      last_dose_interval <- TRUE
    }
  } else if (samples_after_last_dose) {
    no_tau <- TRUE
  }
  if (!last_dose_interval && samples_after_last_dose) {
    pieces <- c(pieces, list(build(start=last_dose, end=Inf, dosing="single")))
  }
  list(pieces = pieces, no_tau = no_tau)
}

# Is a dose followed by at least `dense.samples` samples within one `tau`?  Each
# sample counts by its nominal time when it has one, from the dose's nominal
# time when that is given, so that a sample drawn a little late is still
# counted where it was scheduled; a sample without a nominal time counts by its
# actual time from the actual dose time.  Samples at the same time since the
# dose count once.
interval_dense_after_dose <- function(dose, dose_nominal, tau, samples, dense.samples) {
  by_nominal <- !is.na(samples$nominal)
  reference <- if (is.null(dose_nominal) || is.na(dose_nominal)) dose else dose_nominal
  since_dose <- ifelse(by_nominal, samples$nominal - reference, samples$time - dose)
  since_dose <- sort_unique_time(since_dose)
  inside <-
    since_dose > 0 & since_dose < tau &
    !time_same(since_dose, 0) & !time_same(since_dose, tau)
  sum(inside) >= dense.samples
}

# Check a vector given to choose.auc.intervals() for judging dense sampling,
# when it is used:  numeric, with one value for each time
interval_check_input <- function(x, n_expected, name, description, class_stem) {
  if (is.null(x)) {
    return(invisible(NULL))
  }
  # checkmate counts a vector of only missing values as numeric, as an all-NA
  # column read from a file often is logical
  if (!checkmate::test_numeric(x)) {
    rlang::abort(
      sprintf(
        "`%s` (%s) must be numeric to judge dense sampling after a change of regimen; it is %s",
        name, description, class(x)[1]
      ),
      class = paste0(class_stem, "_type")
    )
  }
  if (length(x) != n_expected) {
    rlang::abort(
      sprintf(
        "`%s` must have one value for each time (%d), not %d",
        name, n_expected, length(x)
      ),
      class = paste0(class_stem, "_length")
    )
  }
  invisible(NULL)
}

# Do nominal sample times restart, falling back to the start of the schedule
# while the actual times increase, as times since the latest dose do?
interval_nominal_restarts <- function(actual, nominal) {
  restarts <-
    pknca_nominal_restart_keys(
      data = data.frame(actual = actual, nominal = nominal),
      id_cols = character(),
      actual_col = "actual",
      nominal_col = "nominal"
    )
  length(restarts) > 0L
}

# Do nominal dose times fail to increase while the actual dose times do?  Each
# dose has its own scheduled time, so a nominal time that repeats or falls (all
# doses at nominal 0, for example) is not on the actual times' scale.
interval_dose_nominal_restarts <- function(actual, nominal) {
  keep <- !is.na(nominal)
  nominal <- nominal[keep]
  n_time <- length(nominal)
  n_time >= 2 && any(nominal[-1] <= nominal[-n_time])
}

# The samples and dose nominal times used to judge dense sampling:  samples with
# a concentration (BLQ included), each counted by its nominal time when it has
# one and by its actual time otherwise.  Nominal times that restart, as times
# since the latest dose do, are not on the actual times' scale, so with a
# warning only the actual times are used.
interval_density_inputs <- function(samples_given, time_dosing_given, time_dosing_nominal) {
  n_sample <- length(samples_given$time)
  interval_check_input(
    samples_given$nominal, n_sample, "time.conc.nominal",
    "the time.nominal column of PKNCAconc(), from PKNCAdata()",
    "pknca_error_intervals_nominal"
  )
  interval_check_input(
    time_dosing_nominal, length(time_dosing_given), "time.dosing.nominal",
    "the time.nominal column of PKNCAdose(), from PKNCAdata()",
    "pknca_error_intervals_nominal"
  )
  interval_check_input(
    samples_given$conc, n_sample, "conc", "the concentrations",
    "pknca_error_intervals_conc"
  )
  usable <- if (is.null(samples_given$conc)) rep(TRUE, n_sample) else !is.na(samples_given$conc)
  sample_nominal <-
    if (is.null(samples_given$nominal)) rep(NA_real_, n_sample) else as.numeric(samples_given$nominal)
  dose_nominal <-
    interval_dose_times(
      time_dosing_given,
      if (is.null(time_dosing_nominal)) NULL else as.numeric(time_dosing_nominal)
    )$nominal
  doses <- interval_dose_times(time_dosing_given)$time
  if (interval_nominal_restarts(samples_given$time, sample_nominal) ||
      (!is.null(dose_nominal) && interval_dose_nominal_restarts(doses, dose_nominal))) {
    rlang::warn(
      paste(
        "The nominal times restart (fall back to the start of the schedule while the actual times increase), as times since the latest dose do,",
        "so dense sampling is judged from the actual times.  Nominal times must share the actual times' origin."
      ),
      class = c("pknca_warning_intervals_nominal_restart", "pknca_warning_dose_regimen")
    )
    sample_nominal <- rep(NA_real_, n_sample)
    dose_nominal <- NULL
  }
  list(
    samples = data.frame(time = samples_given$time[usable], nominal = sample_nominal[usable]),
    dose_nominal = dose_nominal
  )
}

# The dose times of segment `segment` of a regimen table.  A dose where the
# regimen changes starts the next segment, so it belongs to an earlier segment
# only as the end of its last cycle.
interval_segment_doses <- function(time.dosing, regimen, segment) {
  from <- time.dosing > regimen$start[segment] | time_same(time.dosing, regimen$start[segment])
  if (segment == nrow(regimen)) {
    return(time.dosing[from])
  }
  before <- time.dosing < regimen$end[segment] & !time_same(time.dosing, regimen$end[segment])
  time.dosing[from & before]
}

# The steady-state cycle of a segment that a later segment follows:  the last
# complete cycle of its doses whose next cycle starts with a recorded dose one
# period later (within interval_cycle_tolerance), which for the last cycle is
# the dose that starts the next segment.  It runs from the cycle's first dose to
# that dose, so it never contains a later dose.  NULL when no cycle qualifies;
# a missed dose before the next segment leaves the gap to that segment without
# a steady-state interval, and the cycle before the gap is used.
interval_segment_cycle <- function(segment_doses, boundary, period, offsets) {
  cycles <- dose_cycles(segment_doses, period, offsets)
  following <- c(segment_doses, boundary)
  for (cycle in sort(unique(cycles$index), decreasing = TRUE)) {
    member <- cycles$index == cycle
    in_cycle <- segment_doses[member]
    # A cycle before the last may have later doses after it, which are the
    # cycles that follow it, so only its own places are checked
    if (!cycle_doses_fit(in_cycle, rep(TRUE, length(in_cycle)), cycles$position[member], length(offsets), complete = TRUE)) {
      next
    }
    cycle_start <- min(in_cycle)
    after <- following[following > max(in_cycle) & !time_same(following, max(in_cycle))]
    next_start <- min(after)
    if (abs(next_start - cycle_start - period) <= interval_cycle_tolerance * period) {
      return(c(start = cycle_start, end = next_start))
    }
  }
  NULL
}

# The segment of a regimen table that the spacing after dose `n` belongs to
interval_segment_of_spacing <- function(time.dosing, regimen, n) {
  after_start <- time.dosing[n] > regimen$start | time_same(time.dosing[n], regimen$start)
  before_end <- time.dosing[n + 1] < regimen$end | time_same(time.dosing[n + 1], regimen$end)
  which(after_start & before_end)[1]
}

# Intervals after a change of regimen:  one steady-state interval for each
# segment of the regimen (the last complete cycle of the segment, at its own
# period), the interval after the first dose, and the interval after any other
# dose that is sampled densely.  The last segment's period sets the intervals
# for the last dose even when an earlier segment has more doses.  A warning
# names the segments and the intervals chosen.
choose_intervals_by_segment <- function(time.conc, time.dosing, density, regimen, build,
                                        tolerance_fraction, dense.samples) {
  n_segment <- nrow(regimen)
  steady_state <- list()
  for (segment in seq_len(n_segment - 1L)) {
    period <- regimen$interval[segment]
    cycle <-
      interval_segment_cycle(
        segment_doses = interval_segment_doses(time.dosing, regimen, segment),
        boundary = regimen$end[segment], period = period,
        offsets = regimen$offsets[[segment]]
      )
    if (!is.null(cycle) &&
        time_has_boundary_sample(cycle[["end"]], time.conc, tolerance_fraction * period)) {
      steady_state <-
        c(steady_state, list(build(start=cycle[["start"]], end=cycle[["end"]], dosing="steady_state")))
    }
  }
  last_dose <-
    interval_last_dose(
      time.conc=time.conc, time.dosing=time.dosing,
      cycle_doses=interval_segment_doses(time.dosing, regimen, n_segment),
      tau=regimen$interval[n_segment], offsets=regimen$offsets[[n_segment]],
      build=build, tolerance_fraction=tolerance_fraction
    )
  chosen <- c(steady_state, last_dose$pieces)
  between <- list()
  for (n in seq_len(length(time.dosing) - 1L)) {
    period <- regimen$interval[interval_segment_of_spacing(time.dosing, regimen, n)]
    if (n > 1 &&
        !interval_dense_after_dose(
          dose=time.dosing[n], dose_nominal=density$dose_nominal[n], tau=period,
          samples=density$samples, dense.samples=dense.samples
        )) {
      next
    }
    between <- c(between, list(interval_between_doses(time.conc, time.dosing, n, build, tolerance_fraction)))
  }
  ret <- combine_segment_intervals(between = between, chosen = chosen)
  if (nrow(ret) == 0) {
    interval_warn_by_segment(regimen, ret)
    return(ret)
  }
  interval_warn_by_segment(regimen, ret)
  check.interval.specification(ret)
}

# Is an interval piece a non-empty data.frame?
is_nonempty_interval_piece <- function(x) {
  is.data.frame(x) && nrow(x) > 0L
}

# Merge rows of an interval table that share every non-parameter column
# (start, end, impute, and any grouping columns) by OR-ing their logical
# parameter requests.  Rows with different imputation methods for the same
# (start, end) stay separate.  Each row takes the long-form row number of the
# first row with its key, so interval_wider() puts their requests in one row.
merge_interval_rows <- function(intervals) {
  if (nrow(intervals) < 2L) {
    return(intervals)
  }
  key_cols <- setdiff(names(intervals), interval_param_cols(intervals))
  row_keys <-
    pknca_interval_window_key(intervals, setdiff(key_cols, c("start", "end")))
  if (!anyDuplicated(row_keys)) {
    return(intervals)
  }
  long <- interval_longer(intervals)
  if (nrow(long) == 0L) {
    return(intervals[!duplicated(row_keys), , drop = FALSE])
  }
  first_row <- match(row_keys, row_keys)
  long[[pknca_interval_row_col]] <- first_row[long[[pknca_interval_row_col]]]
  interval_wider(unique(long), template = intervals)
}

# Combine dosing-interval tables (`between`) with segment steady-state and
# last-dose interval tables (`chosen`).  Each piece is a data.frame for one
# (start, end) window, possibly split across rows by imputation (for example,
# an unimputed `c0` row beside an imputed primary row).  When a dosing
# interval in `between` shares (start, end) with a steady-state interval in
# `chosen`, `chosen` supersedes it in full; any remaining rows with the same
# row identity (start, end, impute) are merged by OR-ing their parameter
# requests.  Superseding by window relies on each piece being a whole
# interval table from pknca_interval_table(), with all of its split rows.
combine_segment_intervals <- function(between, chosen) {
  between <- Filter(is_nonempty_interval_piece, between)
  chosen <- Filter(is_nonempty_interval_piece, chosen)
  between_df <-
    if (length(between) > 0L) dplyr::bind_rows(between) else data.frame()
  chosen_df <-
    if (length(chosen) > 0L) dplyr::bind_rows(chosen) else data.frame()
  if (nrow(between_df) > 0L && nrow(chosen_df) > 0L) {
    between_keys <- pknca_interval_window_key(between_df, character(0))
    chosen_keys <- pknca_interval_window_key(chosen_df, character(0))
    between_df <- between_df[!(between_keys %in% chosen_keys), , drop = FALSE]
  }
  parts <- list()
  if (nrow(between_df) > 0L) {
    parts <- c(parts, list(between_df))
  }
  if (nrow(chosen_df) > 0L) {
    parts <- c(parts, list(chosen_df))
  }
  if (length(parts) == 0L) {
    return(empty_interval_specification())
  }
  ret <- merge_interval_rows(dplyr::bind_rows(parts))
  ret <- ret[order(ret$start, ret$end), , drop = FALSE]
  rownames(ret) <- NULL
  ret
}

# The warning that a change of regimen chose the intervals by segment, naming
# the segments and the intervals.  It is also a regimen-change warning, which
# it replaces.
interval_warn_by_segment <- function(regimen, intervals) {
  chosen <-
    if (nrow(intervals) == 0) {
      "none"
    } else {
      bounds <- unique(intervals[, c("start", "end"), drop = FALSE])
      paste(
        paste(
          format(bounds$start, trim = TRUE),
          "to",
          format(bounds$end, trim = TRUE)
        ),
        collapse = "; "
      )
    }
  rlang::warn(
    paste0(
      "The dosing regimen changes within the dose times, so intervals are chosen for each segment of it:\n",
      regimen_table_text(regimen),
      "\nIntervals chosen: ", chosen
    ),
    class = c(
      "pknca_warning_intervals_by_segment", "pknca_warning_tau_regimen_change",
      "pknca_warning_dose_regimen"
    )
  )
}

#' Determine the dosing interval (tau) to use for a calculation interval
#'
#' A `tau` column in the interval specification takes precedence over
#' detection so that designs where only the steady-state dose is present in the
#' dosing data (nothing repeats, so nothing can be detected) can still be
#' calculated.  Otherwise `tau` is detected from the group's dose times with
#' [find.tau()], which gives a `"pknca_warning_tau_irregular_dosing"` warning
#' when the doses are spaced as though one was missed.
#'
#' @inheritParams PKNCA.choose.option
#' @param interval One row of an interval definition (see
#'   [check.interval.specification()])
#' @param timeu The time unit of `time.dose` (see [choose.auc.intervals()])
#' @param time.dose The dose times for the whole group (not just the interval;
#'   an interval one `tau` long contains a single dose, so nothing repeats
#'   within it)
#' @returns The dosing interval, or `NA_real_` when it cannot be determined
#' @family Interval determination
#' @keywords Internal
resolve_dose_tau <- function(interval, time.dose, options=list(), timeu=NULL) {
  tau_manual <- interval[["tau"]]
  if (!is.null(tau_manual) && !is.na(tau_manual[1])) {
    return(assert_dosetau(as.numeric(tau_manual[1])))
  }
  ret <- find.tau(time.dose, options=options, timeu=timeu)
  # find.tau() gives 0 for a single dose time and NA when no interval repeats.
  # Neither is a dosing interval, and a tau of 0 would silently reduce a
  # multiple-dose parameter to its single-dose equivalent rather than failing.
  if (is.na(ret) || ret <= 0) {
    rlang::warn(
      "Cannot determine tau from the dose times; add a 'tau' column to the intervals to calculate multiple-dose parameters",
      class = c("pknca_warning_tau_undetermined", "pknca_warning_dose_regimen")
    )
    return(NA_real_)
  }
  as.numeric(ret)
}
