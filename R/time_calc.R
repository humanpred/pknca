#' Times relative to an event (typically dosing)
#'
#' @param time_event A vector of times for events
#' @param time_obs A vector of times for observations
#' @param units Time unit for `POSIXt` and `difftime` inputs: one of `"secs"`,
#'   `"mins"`, `"hours"`, `"days"`, or `"weeks"` (`"auto"` is not allowed).
#'   Defaults to `NULL` (for numeric inputs).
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

#' Validate the `units` argument for [time_calc()]
#'
#' @param units Candidate unit value
#' @param allow_null Is `NULL` accepted?
#' @returns `units`, invisibly, or aborts with `pknca_error_time_calc_units`
#' @keywords Internal
#' @noRd
assert_time_calc_units <- function(units, allow_null = TRUE) {
  valid_units <- c("secs", "mins", "hours", "days", "weeks")
  if (allow_null && is.null(units)) {
    return(invisible(units))
  }
  if (!checkmate::test_choice(units, choices = valid_units)) {
    choices_txt <- paste0("\"", valid_units, "\"", collapse = ", ")
    msg <-
      if (allow_null) {
        sprintf("`units` must be `NULL` or one of %s.", choices_txt)
      } else {
        sprintf("`units` must be one of %s.", choices_txt)
      }
    rlang::abort(msg, class = "pknca_error_time_calc_units")
  }
  invisible(units)
}

#' @export
time_calc.numeric <- function(time_event, time_obs, units=NULL) {
  assert_time_calc_units(units, allow_null = TRUE)
  if (length(time_event) == 0) {
    rlang::warn("No events provided", class = "pknca_warning_time_calc_no_events")
    time_event <- NA_real_
  } else if (any(order(stats::na.omit(time_event)) != seq_along(stats::na.omit(time_event)))) {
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
time_calc.POSIXt <- function(time_event, time_obs, units=NULL) {
  if (is.null(units)) {
    rlang::abort("`units` must be provided.", class = "pknca_error_time_calc_posixt_missing_units")
  }
  assert_time_calc_units(units, allow_null = FALSE)
  if (!("POSIXt" %in% class(time_obs))) {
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
  time_calc(
    time_event=difftime(time_event, first_event, units=units),
    time_obs=difftime(time_obs, first_event, units=units),
    units=units
  )
}

#' @export
time_calc.difftime <- function(time_event, time_obs, units=NULL) {
  if (is.null(units)) {
    rlang::abort("`units` must be provided.", class = "pknca_error_time_calc_difftime_missing_units")
  }
  assert_time_calc_units(units, allow_null = FALSE)
  if (!("difftime" %in% class(time_obs))) {
    rlang::abort(
      "Both `time_event` and `time_obs` must be the same class (difftime).",
      class = "pknca_error_time_calc_class_mismatch_difftime"
    )
  }
  time_calc(
    time_event=as.numeric(time_event, units=units),
    time_obs=as.numeric(time_obs, units=units)
  )
}
