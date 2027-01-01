#' Times relative to an event (typically dosing)
#'
#' @param time_event A vector of times for events
#' @param time_obs A vector of times for observations
#' @param units Time unit for `POSIXt` and `difftime` inputs: one of `"secs"`,
#'   `"sec"`, `"s"`, `"mins"`, `"min"`, `"minute"`, `"minutes"`, `"hours"`,
#'   `"hour"`, `"hr"`, `"h"`, `"days"`, `"day"`, `"weeks"`, `"week"`, or `"wk"`
#'   (`"auto"` is not allowed). Works with or without the `units` package
#'   (version 1.1-0 or later) installed. Defaults to `NULL`. Not used for
#'   numeric inputs (validated if given, but numeric times are not converted).
#' @returns A data.frame with columns for:
#' \describe{
#'   \item{event_number_before}{The index of `time_event` that is the last one
#'     at or before `time_obs` (`time_event <= time_obs`), or `NA` if none.
#'     For duplicated events equal to `time_obs`, this is the last matching
#'     index.}
#'   \item{event_number_after}{The index of `time_event` that is the first one
#'     at or after `time_obs` (`time_event >= time_obs`), or `NA` if none.
#'     For duplicated events equal to `time_obs`, this is the first matching
#'     index.}
#'   \item{time_after_event}{The time `time_obs` is after the event at
#'     `event_number_before` (`time_obs - time_event[event_number_before]`,
#'     non-negative; `0` when `time_obs == time_event`, or `NA` if no event is
#'     at or before `time_obs`).}
#'   \item{time_before_event}{The time `time_obs` is before the event at
#'     `event_number_after` (`time_obs - time_event[event_number_after]`,
#'     non-positive, i.e., negative before the event; `0` when
#'     `time_obs == time_event`, or `NA` if no event is at or after
#'     `time_obs`).}
#'   \item{time_after_first}{The time after the first event (negative, zero,
#'     or positive; `NA` if no non-missing events are provided).}
#' }
#'
#' When `time_obs` equals an event time, both `time_after_event` and
#' `time_before_event` are `0`; otherwise, they are calculated relative to the
#' event index in `event_number_before` and `event_number_after`,
#' respectively.
#' @export
time_calc <- function(time_event, time_obs, units=NULL) {
  UseMethod("time_calc")
}

#' @export
time_calc.numeric <- function(time_event, time_obs, units=NULL) {
  assert_time_calc_units(units, allow_null = TRUE)
  if (length(time_event) == 0) {
    rlang::warn("No events provided", class = "pknca_warning_time_calc_no_events")
    time_event <- NA_real_
  } else if (is.unsorted(stats::na.omit(time_event))) {
    rlang::abort("`time_event` must be sorted.", class = "pknca_error_time_calc_unsorted")
  }
  if (!is.numeric(time_obs)) {
    rlang::abort(
      "Both `time_event` and `time_obs` must be the same class (numeric).",
      class = "pknca_error_time_calc_class_mismatch_numeric"
    )
  }
  ret <-
    data.frame(
      event_number_before=
        vapply(
          X = time_obs,
          FUN = function(x)
            max_zero_len(
              which(time_event <= x),
              zero_length=NA_integer_
            ),
          FUN.VALUE = 1L
        ),
      event_number_after=
        vapply(
          X = time_obs,
          FUN = function(x)
            min_zero_len(
              which(time_event >= x),
              zero_length = NA_integer_
            ),
          FUN.VALUE = 1L
        )
    )
  ret$time_after_event <-
    time_obs - time_event[ret$event_number_before]
  ret$time_before_event <-
    time_obs - time_event[ret$event_number_after]
  ret$time_after_first <-
    if (all(is.na(time_event))) {
      rep(NA_real_, length(time_obs))
    } else {
      time_obs - min(time_event, na.rm=TRUE)
    }
  ret
}

#' @export
time_calc.POSIXt <- function(time_event, time_obs, units = NULL) {
  if (is.null(units)) {
    rlang::abort(
      "`units` must be provided.",
      class = "pknca_error_time_calc_posixt_missing_units"
    )
  }
  assert_time_calc_units(units, allow_null = FALSE)
  if (!inherits(time_obs, "POSIXt")) {
    rlang::abort(
      "Both `time_event` and `time_obs` must be the same class (POSIXt).",
      class = "pknca_error_time_calc_class_mismatch_posix"
    )
  }
  first_event <-
    if (all(is.na(time_event))) {
      as.POSIXct(NA_real_, origin = "1970-01-01", tz = "UTC")
    } else {
      min(time_event, na.rm = TRUE)
    }
  # Keep seconds when `units` is installed so `pknca_difftime_to_unit()`
  # divides once; without `units`, use the mapped unit to match `difftime()`.
  difftime_unit <-
    if (pknca_has_package("units")) {
      "secs"
    } else {
      pknca_difftime_unit(units)
    }
  time_calc(
    time_event = difftime(time_event, first_event, units = difftime_unit),
    time_obs = difftime(time_obs, first_event, units = difftime_unit),
    units = units
  )
}

#' @export
time_calc.difftime <- function(time_event, time_obs, units = NULL) {
  if (is.null(units)) {
    rlang::abort(
      "`units` must be provided.",
      class = "pknca_error_time_calc_difftime_missing_units"
    )
  }
  assert_time_calc_units(units, allow_null = FALSE)
  if (!inherits(time_obs, "difftime")) {
    rlang::abort(
      "Both `time_event` and `time_obs` must be the same class (difftime).",
      class = "pknca_error_time_calc_class_mismatch_difftime"
    )
  }
  time_calc(
    time_event = pknca_difftime_to_unit(time_event, unit = units),
    time_obs = pknca_difftime_to_unit(time_obs, unit = units)
  )
}
