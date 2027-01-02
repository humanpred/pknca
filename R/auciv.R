#' Calculate AUXC (AUC or AUMC) for IV dosing with C0 back-extrapolation
#'
#' Calculates AUC or AUMC for intravenous dosing, with optional back-extrapolation
#' to C0.
#'
#' @details
#' When `time.dose` is supplied (as in [pk.nca()]), `pk.calc.auxciv()` follows
#' the same dosing-aware rule as [pk.calc.auxciv.int()]:
#' \itemize{
#'   \item After an IV bolus, the profile is back-extrapolated to \eqn{C_0}.
#'   \item At an IV infusion, nothing is back-extrapolated and the plain AUXC
#'     is returned; when no sample was taken at the start of the infusion, the
#'     start concentration is determined by the same rule as
#'     [pk.calc.auxciv.int()].
#'   \item With several doses in the interval, the profile is back-extrapolated
#'     after each IV bolus while infusions in between add nothing.  The piece
#'     before a later IV bolus needs a concentration directly before that bolus
#'     (a post-bolus sample at the bolus time does not count) unless that piece
#'     ends in BLQ, in which case the concentration before the bolus is `0`.
#'     Without one, every `auc.type` extrapolates to the bolus with `lambda.z`,
#'     and returns `NA` without a half-life.  When there is no concentration
#'     between an earlier dose and a later IV bolus (not even a BLQ sample),
#'     `NA` is returned with `"No concentration between the dose at <time> and
#'     the IV bolus dose at <bolus>"`.
#'   \item When there is no dose in `[start, end)` (`"No IV dose in the
#'     interval"`) or the first dose in `[start, end)` is not an IV dose
#'     (`"The first dose in the interval is not an IV dose"`), `NA` is returned
#'     with that reason.  Any part of the interval before the first dose is
#'     integrated as the plain AUXC does; without an earlier dose, the
#'     concentration before the first bolus is `0` when nothing was measured
#'     (no gap and no half-life needed), whereas with an earlier dose the
#'     pre-bolus gap rule applies.
#' }
#'
#' Supplying `start`, `end`, `route`, or `duration.dose` without `time.dose`
#' stops with `pknca_error_auciv_missing_time_dose`.  Supplying a non-`NA` `c0`
#' together with `time.dose` stops with `pknca_error_auciv_c0_with_time_dose`.
#' With `time.dose`, only `method`, `conc.blq`, and `conc.na` are accepted in
#' `...` (taking precedence over `options`); any other argument stops with
#' `pknca_error_unknown_argument`.
#'
#' When called directly with `c0` and without `time.dose`, `pk.calc.auxciv()`
#' treats the profile as a single IV bolus at time 0 and adjusts `auxc` by the
#' difference between `fun_auxc_last` on the profile from `time = 0` with `c0`
#' at `time = 0` and on the same profile without `c0` (the measured
#' concentration at `time = 0`, or `0` when all samples are after `time = 0`
#' and `auxc` is not `NA`).  Segments that `c0` does not change cancel, while
#' integration methods that depend on \eqn{T_{\max}} (such as `"lin-log"`)
#' reflect the profile with `c0` in place.
#'
#' When all samples are after `time = 0` and `auxc` is `NA`, `c0` is prepended
#' at `time = 0` and the AUXC is calculated directly with `fun_auxc` using
#' `auc.type` (and `lambda.z`, plus `clast` when given, for `"AUCinf"`); when
#' `auc.type` is `NULL`, `NA` is returned with an exclusion reason.  When
#' `time = 0` is present with no sample after it, `NA` is returned with an
#' exclusion reason.
#'
#' @inheritParams pk.calc.auxc
#' @inheritParams PKNCA.choose.option
#' @param c0 The concentration at time 0, typically calculated using
#'   [pk.calc.c0()]
#' @param auxc The AUXC calculated using `conc` and `time` without `c0`
#'   (it may be calculated using any method); adjusted by the difference
#'   between the profiles with and without `c0`, or replaced by `fun_auxc`
#'   when `time = 0` is absent, `auxc` is `NA`, and `auc.type` is given
#' @param fun_auxc_last Function to calculate the AUClast-type AUXC over the
#'   profiles with and without `c0` (e.g., `pk.calc.auc.last` or
#'   `pk.calc.aumc.last`)
#' @param fun_auxc Function to calculate the AUXC from `c0` and the measured
#'   data when `time = 0` is absent and `auxc` is `NA` (e.g., `pk.calc.auc` or
#'   `pk.calc.aumc`)
#' @param auc.type The type of AUXC for `fun_auxc` to calculate when
#'   `time = 0` is absent and `auxc` is `NA` (ignored otherwise).  `NULL` (the
#'   default) returns `NA` in that case.
#' @param clast The last concentration above the limit of quantification,
#'   passed to `fun_auxc` when `time = 0` is absent, `auxc` is `NA`,
#'   `auc.type` is `"AUCinf"`, and `clast` is given (`clast.obs` gives
#'   AUCinf,obs and `clast.pred` gives AUCinf,pred; when omitted or `NA`,
#'   `fun_auxc` uses the observed Clast)
#'
#' @param start,end Optional start and end times of the interval (only with
#'   `time.dose`; supplying `start`, `end`, `route`, or `duration.dose` without
#'   `time.dose` is an error).  When `time.dose` is supplied, `pk.calc.auxciv()`
#'   follows the dosing-aware rule of [pk.calc.auxciv.int()] (back-extrapolating
#'   after each IV bolus in `[start, end)`, returning the plain AUXC for an
#'   infusion, and returning `NA` when there is no dose in `[start, end)` or
#'   the first dose in `[start, end)` is not an IV dose).  When `time.dose` is
#'   omitted (`NULL`), `c0` is used directly for a single IV bolus at time 0.
#' @param time.dose,route,duration.dose Optional dosing times, routes, and
#'   durations (as in [pk.calc.auxciv.int()])
#' @param conc.measured,time.measured Optional unimputed concentrations and
#'   times (as in [pk.calc.auxciv.int()])
#' @param fun_auxcint Interval AUXC function ([pk.calc.aucint()] or
#'   [pk.calc.aumcint()]); required when `time.dose` is supplied
#' @param auxc_name The name of `auxc` in an error message:  the argument as
#'   the calling function names it (`auc` or `aumc`)
#'
#' @return The AUXC calculated using `c0`
#'
#' @family AUC calculations
#' @family AUMC calculations
#' @export
pk.calc.auxciv <- function(conc, time, c0 = NA, auxc, fun_auxc_last, fun_auxc,
                           auc.type = NULL, lambda.z = NA, clast = NA,
                           start = NULL, end = NULL, time.dose = NULL,
                           route = NULL, duration.dose = NULL,
                           conc.measured = conc, time.measured = time,
                           fun_auxcint = NULL,
                           ..., options = list(), check = TRUE,
                           auxc_name = "auxc") {
  call <- rlang::caller_env()
  if (auxciv_is_dosing_mode(start, end, time.dose, route, duration.dose,
                            call = call)) {
    if (!is.null(c0) && !(length(c0) == 1L && is.na(c0))) {
      rlang::abort(
        paste0(
          "`c0` cannot be supplied with `time.dose` because C0 is ",
          "calculated from the doses."
        ),
        class = "pknca_error_auciv_c0_with_time_dose",
        call = call
      )
    }
    dots <- assert_unknown_dots(
      paste0("pk.calc.", auxc_name, "iv"),
      ...,
      allowed = c("method", "conc.blq", "conc.na"),
      call = call
    )
    opt_map <- c(method = "auc.method", conc.blq = "conc.blq",
                 conc.na = "conc.na")
    for (nm in intersect(names(dots), names(opt_map))) {
      opt_nm <- opt_map[[nm]]
      options[[opt_nm]] <- PKNCA.choose.option(
        name = opt_nm, value = dots[[nm]], options = options
      )
    }
    return(auxciv_run_dosing(
      conc = conc, time = time,
      start = start %||% 0, end = end %||% Inf,
      time.dose = time.dose, route = route, duration.dose = duration.dose,
      conc.measured = conc.measured, time.measured = time.measured,
      fun_auxcint = fun_auxcint,
      options = options, auc.type = auc.type %||% "AUClast",
      lambda.z = lambda.z, clast = clast,
      is_interval = FALSE, call = call
    ))
  }
  if (check) {
    assert_conc_time(conc = conc, time = time)
    dots <- list(...)
    data <- clean.conc.blq(
      conc, time,
      conc.blq = dots[["conc.blq"]], conc.na = dots[["conc.na"]],
      options = options, check = FALSE
    )
  } else {
    data <- data.frame(conc = conc, time = time)
    if (anyNA(data$conc)) {
      data <- data[!is.na(data$conc), , drop = FALSE]
    }
  }
  if (nrow(data) == 0) {
    return(structure(NA_real_, exclude = "No data for AUC calculation"))
  }
  # The errors name the argument of the calling function (pk.calc.auciv() or
  # pk.calc.aumciv()).  Each value is checked where it is used.
  abort_invalid(
    length(c0) != 1, "c0", "Must be one number (or NA)",
    class = "pknca_error_c0_invalid", call = call
  )
  if (is.na(c0)) {
    return(structure(NA_real_, exclude = "c0 is not calculated"))
  }
  idx_zero <- match(0, data$time)
  if (!is.na(idx_zero)) {
    no_after_zero <- idx_zero >= nrow(data)
    abort_invalid_auxciv_values(
      c0 = c0,
      auxc = if (no_after_zero && missing(auxc)) NA_real_ else auxc,
      auxc_name = auxc_name, call = call
    )
    if (no_after_zero) {
      return(structure(
        NA_real_,
        exclude =
          "AUC cannot be calculated with only one measured concentration"
      ))
    }
    if (is.atomic(auxc) && length(auxc) == 1L && is.na(auxc)) {
      return(auxciv_na_result(
        auxc = auxc, method = list(...)[["method"]], options = options
      ))
    }
    after <- seq.int(idx_zero + 1L, nrow(data))
    conc_orig <- data$conc[c(idx_zero, after)]
    conc_c0 <- c(c0, data$conc[after])
    time_c0 <- c(0, data$time[after])
  } else if (data$time[1] < 0) {
    return(structure(NA_real_, exclude = "No time 0 in data"))
  } else {
    if (length(auxc) == 1L && is.na(auxc)) {
      if (is.null(auc.type)) {
        return(structure(NA_real_, exclude = "No time 0 in data"))
      }
      abort_invalid_auxciv_values(
        c0 = c0, auxc = auxc, auxc_name = auxc_name, call = call
      )
      auxc_args <- list(
        conc = c(c0, data$conc), time = c(0, data$time), auc.type = auc.type,
        ..., options = options, check = FALSE
      )
      if (identical(auc.type, "AUCinf")) {
        auxc_args$lambda.z <- lambda.z
        if (!(length(clast) == 1L && is.na(clast))) auxc_args$clast <- clast
      }
      ret <- do.call(fun_auxc, auxc_args)
      if (!is.na(ret)) {
        # auxc is NA here, and its reason for exclusion does not apply to a
        # value that was calculated from c0.
        attr(ret, "exclude") <- "DO NOT EXCLUDE"
      }
      return(ret)
    }
    abort_invalid_auxciv_values(
      c0 = c0, auxc = auxc, auxc_name = auxc_name, call = call
    )
    conc_orig <- c(0, data$conc)
    conc_c0 <- c(c0, data$conc)
    time_c0 <- c(0, data$time)
  }
  auxc_first <- fun_auxc_last(
    conc = conc_orig, time = time_c0, ..., options = options, check = FALSE
  )
  auxc_second <- fun_auxc_last(
    conc = conc_c0, time = time_c0, ..., options = options, check = FALSE
  )
  auxc + auxc_second - auxc_first
}

# Build the NA return for pk.calc.auxciv() when time = 0 is present and the
# given auxc is NA.  Keeps an exclusion reason (and fallback flag) already on
# auxc, uses a fallback reason otherwise, and attaches the AUC method without
# computing the two AUClast profiles.
auxciv_na_result <- function(auxc, method, options) {
  excl <- attr(auxc, "exclude", exact = TRUE)
  if (length(split_exclude_reasons(excl)) == 0L) {
    ret <- na_fallback_exclude("AUC is not calculated")
  } else {
    ret <- structure(NA_real_, exclude = excl)
    if (isTRUE(attr(auxc, "exclude_fallback", exact = TRUE))) {
      attr(ret, "exclude_fallback") <- TRUE
    }
  }
  auc_method <- PKNCA.choose.option(
    name = "auc.method", value = method, options = options
  )
  method_attr <- attr(auxc, "method", exact = TRUE)
  if (is.null(method_attr)) {
    method_attr <- paste0("AUC: ", auc_method)
  }
  attr(ret, "method") <- method_attr
  ret
}


#' @describeIn pk.calc.auxciv Calculate AUC for intravenous dosing with C0 back-extrapolation
#' @param auc The AUC calculated using `conc` and `time` without `c0`
#'   (unused when `time.dose` is supplied)
#' @export
pk.calc.auciv <- function(conc, time, c0 = NA, auc, auc.type = NULL,
                          lambda.z = NA, clast = NA,
                          start = NULL, end = NULL, time.dose = NULL,
                          route = NULL, duration.dose = NULL,
                          conc.measured = conc, time.measured = time,
                          ..., options = list(), check = TRUE) {
  pk.calc.auxciv(
    conc = conc, time = time, c0 = c0, auxc = auc,
    fun_auxc_last = pk.calc.auc.last, fun_auxc = pk.calc.auc,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast,
    start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    fun_auxcint = pk.calc.aucint,
    ..., options = options, check = check, auxc_name = "auc"
  )
}

pknca_concept(pk.calc.auciv) <- "auc"

#' Calculate AUXC (AUC or AUMC) over an interval for IV dosing with C0
#' back-extrapolation
#'
#' @details The first dose inside `[start, end)` must be an IV dose (whether or
#'   not it is at `start`).  The profile is integrated over `[start, end]` with
#'   \eqn{C_0} at each IV bolus in `[start, end)` (splitting at each interior
#'   bolus while weighting AUMC by the time since `start`).  \eqn{C_0} is
#'   calculated with the methods of [pk.calc.c0()] from
#'   the unimputed concentrations (`conc.measured`) from each bolus dose time
#'   to the end of the interval or the next dose.  As for [pk.calc.c0()] and
#'   `aucivlast`, a nonzero concentration measured at the dose time is
#'   \eqn{C_0} when it is above the first concentration after the dose; at or
#'   below it, it is the trough measured before the dose.  A post-bolus sample
#'   at a later IV bolus (strictly above both the previous measured sample and
#'   that dose's next measured sample in the same profile, or strictly above
#'   the next when there is no previous sample; BLQ counts as 0 and missing
#'   values are skipped regardless of `conc.blq` and `conc.na`) belongs only to
#'   the later dose and is excluded from the earlier dose's \eqn{C_0} and AUXC;
#'   a sample at or below a higher previous sample is kept as predose.
#'
#'   An interval whose first dose in `[start, end)` is an IV infusion with no
#'   IV boluses in `[start, end)` has nothing to back-extrapolate, so the
#'   profile is integrated directly without \eqn{C_0}.  An interval with no
#'   dose in `[start, end)` gives `NA` with `"No IV dose in the interval"`, and
#'   one whose first dose in `[start, end)` is not an IV dose gives `NA` with
#'   `"The first dose in the interval is not an IV dose"`.  Any part of the
#'   interval before the first dose is integrated as the plain AUXC does;
#'   without an earlier dose the concentration there and directly before the
#'   first bolus is `0` when nothing was measured (no gap and no half-life
#'   needed), whereas with an earlier dose the pre-bolus gap rule applies.
#'   Infusions after an initial bolus add nothing.  When a later IV bolus falls
#'   inside the interval, the piece before it needs a concentration directly
#'   before that bolus (not a post-bolus sample) unless that piece ends in BLQ,
#'   in which case the concentration before the bolus is `0`; without one,
#'   every `auc.type` extrapolates to the bolus with `lambda.z`, and returns
#'   `NA` without a half-life.  When there is no concentration between an
#'   earlier dose and a later IV bolus (not even a BLQ sample), `NA` is
#'   returned with `"No concentration between the dose at <time> and the IV
#'   bolus dose at <bolus>"`.
#'
#' @param conc,time All concentrations and their times for the group
#' @param conc.measured,time.measured The concentrations and times of the
#'   group before imputation (the same as `conc` and `time` without it), to
#'   tell a measured concentration at the dose time from an imputed one
#' @param start,end The start and end of the interval
#' @param time.dose,route,duration.dose The dose times, routes, and durations
#'   for the group (`route` and `duration.dose` default to `"extravascular"`
#'   and `0`, as for [pk.calc.aucint()], and `NULL` gives those defaults; a
#'   bolus must be given as `"intravascular"` with a duration of zero)
#' @param fun_auxcint The AUXCint function ([pk.calc.aucint()] or
#'   [pk.calc.aumcint()]) used to integrate the profile over `[start, end]`
#' @param auc.type,lambda.z,clast The AUC type and, for `"AUCinf"` (or
#'   extrapolation to an interior IV bolus), the half-life inputs
#' @inheritParams PKNCA.choose.option
#' @return The AUXC over the interval with C0 back-extrapolated
#' @family AUC calculations
#' @family AUMC calculations
#' @export
pk.calc.auxciv.int <- function(conc, time, start, end, time.dose,
                               route = "extravascular", duration.dose = 0,
                               conc.measured = conc, time.measured = time,
                               fun_auxcint, options = list(),
                               auc.type = "AUClast", lambda.z = NA,
                               clast = NA) {
  if (missing(fun_auxcint)) {
    fun_auxcint <- NULL
  }
  auxciv_run_dosing(
    conc = conc, time = time, start = start, end = end,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    fun_auxcint = fun_auxcint, options = options,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast,
    is_interval = TRUE, call = rlang::caller_env()
  )
}

# Return TRUE when `time.dose` is supplied (dosing-aware mode), FALSE when none
# of the dosing/interval arguments is supplied, and abort if any of `start`,
# `end`, `route`, or `duration.dose` is supplied without `time.dose`.
auxciv_is_dosing_mode <- function(start, end, time.dose, route, duration.dose,
                                  call = rlang::caller_env()) {
  if (!is.null(time.dose)) {
    return(TRUE)
  }
  given <- c(
    if (!is.null(start)) "start",
    if (!is.null(end)) "end",
    if (!is.null(route)) "route",
    if (!is.null(duration.dose)) "duration.dose"
  )
  if (length(given) > 0L) {
    rlang::abort(
      sprintf(
        "`%s` cannot be supplied without `time.dose`.",
        paste(given, collapse = "`, `")
      ),
      class = "pknca_error_auciv_missing_time_dose",
      call = call
    )
  }
  FALSE
}

# Exclusion reason when a piece before an interior IV bolus lacks a measured
# concentration directly before that bolus and no half-life is available to
# extrapolate to it (shared by dense and sparse).
auxciv_missing_prebolus_reason <- function(bolus_time) {
  sprintf(
    paste0(
      "No concentration directly before the IV bolus dose at %g, ",
      "and no half-life to extrapolate to it"
    ),
    bolus_time
  )
}

# Does a piece `[t_lo, t_hi)` before an interior IV bolus end in BLQ?  Checks
# both the cleaned piece (last sample after `t_lo` is 0) and any trailing BLQ
# samples dropped by `conc.blq` before `t_hi` (excluding post-bolus at `t_hi`).
auxciv_piece_ends_blq <- function(p_times, p_conc, t_lo, t_hi,
                                  raw_times = NULL, raw_conc = NULL,
                                  hi_is_pb = FALSE) {
  if (any(p_times > t_lo) && isTRUE(p_conc[length(p_conc)] == 0)) {
    return(TRUE)
  }
  if (is.null(raw_times) || is.null(raw_conc)) {
    return(FALSE)
  }
  last_t <- if (length(p_times) > 0L) max(p_times) else t_lo
  in_tail <-
    raw_times > last_t &
    (if (hi_is_pb) raw_times < t_hi else raw_times <= t_hi) &
    !is.na(raw_conc)
  any(in_tail) && all(raw_conc[in_tail] == 0)
}

# Decide how to close a piece ending at an interior IV bolus `t_hi` (shared by
# dense and sparse IV AUXC calculations):
# - `"zero"`: the piece has no positive concentrations and contributes `0`;
# - `"ok"`: nothing is missing (a pre-bolus sample is present, the piece ends
#   in BLQ, or no earlier dose precedes `t_hi` so `0` is appended at `t_hi`
#   when `append_zero` is `TRUE`);
# - `"extrapolate"`: no pre-bolus sample and not BLQ, with positive `lambda.z`;
# - `"na"`: cannot close the gap, with `exclude` and `used_hl`.
auxciv_prebolus_gap <- function(p_times, p_conc, t_hi, dose_times,
                                hi_is_pb, lambda.z,
                                raw_times = NULL, raw_conc = NULL,
                                time_offset = 0,
                                has_positive_before = FALSE) {
  has_prebolus <- !hi_is_pb && any(p_times == t_hi)
  earlier_doses <- dose_times[!is.na(dose_times) & dose_times < t_hi]
  if (length(earlier_doses) == 0L) {
    if (length(p_conc) == 0L || all(p_conc %in% c(0, NA))) {
      return(list(status = "zero", ends_blq = FALSE, append_zero = FALSE))
    }
    ends_blq <- !has_prebolus || isTRUE(p_conc[length(p_conc)] == 0)
    return(list(
      status = "ok", ends_blq = ends_blq, append_zero = !has_prebolus
    ))
  }
  prev_dose <- max(earlier_doses)
  prof_mask <- p_times > prev_dose & p_times <= t_hi
  prof_times <- p_times[prof_mask]
  prof_conc <- p_conc[prof_mask]
  ends_blq <- auxciv_piece_ends_blq(
    p_times = prof_times, p_conc = prof_conc,
    t_lo = prev_dose, t_hi = t_hi,
    raw_times = raw_times, raw_conc = raw_conc, hi_is_pb = hi_is_pb
  )
  if (!has_prebolus && !ends_blq) {
    if (length(prof_times) == 0L) {
      return(list(
        status = "na",
        exclude = sprintf(
          "No concentration between the dose at %g and the IV bolus dose at %g",
          prev_dose + time_offset,
          t_hi + time_offset
        ),
        used_hl = FALSE
      ))
    }
    if (length(lambda.z) == 1L &&
        (is.na(lambda.z) || (is.numeric(lambda.z) && lambda.z <= 0))) {
      return(list(
        status = "na",
        exclude = auxciv_missing_prebolus_reason(t_hi + time_offset),
        used_hl = TRUE
      ))
    }
    return(list(status = "extrapolate", ends_blq = FALSE, append_zero = FALSE))
  }
  if (ends_blq && !has_positive_before &&
      (length(p_conc) == 0L || all(p_conc %in% c(0, NA)))) {
    return(list(status = "zero", ends_blq = TRUE, append_zero = FALSE))
  }
  list(status = "ok", ends_blq = ends_blq, append_zero = FALSE)
}

# Validate and classify IV doses in `[start, end)` for dense and sparse IV
# AUC/AUMC calculations.  Returns either `status = "na"` with an exclusion
# reason, or `status = "ok"` with the normalized dosing vectors and the sorted
# unique times of IV bolus doses in `[start, end)`.
auxciv_classify_doses <- function(start, end, time.dose, route, duration.dose,
                                  snap = FALSE) {
  if (length(time.dose) == 0L || all(is.na(time.dose))) {
    return(list(status = "na", exclude = "dose time is missing"))
  }
  if (is.null(route)) route <- "extravascular"
  if (is.null(duration.dose)) duration.dose <- 0
  blq_iv_bolus_times(time.dose, route, duration.dose)
  if (snap) {
    time.dose <- snap_time(time.dose, c(start, end))
  }
  if (length(route) == 1L) route <- rep(route, length(time.dose))
  if (length(duration.dose) == 1L) {
    duration.dose <- rep(duration.dose, length(time.dose))
  }
  in_interval <- !is.na(time.dose) & time.dose >= start & time.dose < end
  if (!any(in_interval)) {
    return(list(status = "na", exclude = "No IV dose in the interval"))
  }
  first_dose_time <- min(time.dose[in_interval])
  first_is_iv <-
    any(in_interval & time.dose == first_dose_time & route %in% "intravascular")
  if (!first_is_iv) {
    return(list(
      status = "na",
      exclude = "The first dose in the interval is not an IV dose"
    ))
  }
  iv_in_interval <- in_interval & route %in% "intravascular"
  if (any(iv_in_interval & is.na(duration.dose))) {
    return(list(status = "na", exclude = "dose duration is missing"))
  }
  bolus_times <- sort(unique(time.dose[iv_in_interval & duration.dose %in% 0]))
  list(
    status = "ok",
    bolus_times = bolus_times,
    time.dose = time.dose,
    route = route,
    duration.dose = duration.dose
  )
}

# Back-extrapolate C0 for every IV bolus in `bolus_times` from unimputed
# concentrations between each bolus and the next dose or `end`.  Returns a list
# with `status = "ok"` and `values`, or `status = "na"` and `result`.
auxciv_bolus_c0s <- function(bolus_times, data, post_bolus_times,
                             conc.measured, time.measured, time.dose,
                             end, options) {
  c0_vals <- numeric(length(bolus_times))
  for (b_idx in seq_along(bolus_times)) {
    t_b <- bolus_times[b_idx]
    next_dose <- min(c(time.dose[!is.na(time.dose) & time.dose > t_b], Inf))
    c0_end <- min(end, next_dose)
    next_is_pb <- is.finite(next_dose) && next_dose %in% post_bolus_times
    mask_after <-
      data$time > t_b &
      data$time <= c0_end &
      !(next_is_pb & data$time == next_dose)
    if (!any(mask_after)) {
      return(list(
        status = "na",
        result = structure(
          NA_real_,
          exclude = "No concentration after the IV bolus dose in the interval"
        )
      ))
    }
    mask_c0 <-
      (time.measured >= t_b &
        time.measured <= c0_end &
        !(next_is_pb & time.measured == next_dose)) %in% TRUE
    c0_b <- pk.calc.c0(
      conc = conc.measured[mask_c0], time = time.measured[mask_c0],
      time.dose = t_b, check = FALSE, options = options
    )
    if (is.na(c0_b)) {
      return(list(
        status = "na",
        result = structure(NA_real_, exclude = "c0 is not calculated")
      ))
    }
    c0_vals[b_idx] <- c0_b
  }
  list(status = "ok", values = c0_vals)
}

# Shared dosing-aware engine for `pk.calc.auxciv.int()` (`is_interval = TRUE`)
# and `pk.calc.auxciv()` (`is_interval = FALSE`).  Computes the C0-adjusted
# profile once, then marks unused half-life inputs and formats `method` once.
auxciv_run_dosing <- function(conc, time, start, end, time.dose,
                              route = "extravascular", duration.dose = 0,
                              conc.measured = conc, time.measured = time,
                              fun_auxcint, options = list(),
                              auc.type = "AUClast", lambda.z = NA, clast = NA,
                              is_interval = TRUE, call = rlang::caller_env()) {
  abort_check(
    checkmate::check_function(fun_auxcint),
    .var.name = "fun_auxcint",
    class = "pknca_error_auxciv_fun_invalid",
    call = call
  )
  out <- auxciv_compute_dosing(
    conc = conc, time = time, start = start, end = end,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    fun_auxcint = fun_auxcint, options = options, auc.type = auc.type,
    lambda.z = lambda.z, clast = clast, is_interval = is_interval
  )
  res <- out$value
  hl_used <- isTRUE(out$hl_used)
  if (!hl_used) {
    unused <- if (identical(auc.type, "AUCinf")) {
      c("lambda.z", "clast")
    } else {
      "lambda.z"
    }
    attr(res, "exclude_unused_args") <- unique(c(
      attr(res, "exclude_unused_args", exact = TRUE), unused
    ))
  }
  if (!is_interval && isTRUE(out$integrated)) {
    auc_label <- paste0(
      "AUC: ", PKNCA.choose.option(name = "auc.method", options = options)
    )
    attr(res, "method") <-
      if (!is.na(res) && hl_used && !identical(auc.type, "AUCinf")) {
        c(
          auc_label,
          paste0(pknca_extrap_method_prefix, pknca_extrap_method_halflife)
        )
      } else {
        auc_label
      }
  }
  res
}

# Core dosing-mode calculation for `auxciv_run_dosing()`: classifies doses,
# cleans the profile window, back-extrapolates C0 for any IV boluses in
# `[start, end)`, and integrates the resulting profile (infusions simply have
# no boluses to insert).  Returns `list(value, hl_used, integrated)`.
auxciv_compute_dosing <- function(conc, time, start, end, time.dose, route,
                                  duration.dose, conc.measured, time.measured,
                                  fun_auxcint, options, auc.type, lambda.z,
                                  clast, is_interval) {
  needs_snap <- is.null(attr(options, "pknca_post_bolus_times", exact = TRUE))
  cls <- auxciv_classify_doses(
    start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose, snap = needs_snap
  )
  if (!identical(cls$status, "ok")) {
    return(list(
      value = structure(NA_real_, exclude = cls$exclude),
      hl_used = FALSE,
      integrated = FALSE
    ))
  }
  bolus_times <- cls$bolus_times
  time.dose <- cls$time.dose
  route <- cls$route
  duration.dose <- cls$duration.dose
  if (needs_snap) {
    targets <- c(start, end, time.dose)
    same_measured <- identical(time.measured, time)
    time <- snap_time(time, targets)
    time.measured <-
      if (same_measured) time else snap_time(time.measured, targets)
    pb_raw <- post_bolus_sample_mask(
      conc.measured, time.measured, time.dose, route, duration.dose,
      include_first = TRUE, snap = FALSE
    )
    attr(options, "pknca_post_bolus_times") <- unique(time.measured[pb_raw])
  }
  win <- auxcint_clean_window(
    conc = conc, time = time, interval = c(start, end),
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    options = options, check = TRUE, dose_aware = TRUE
  )
  if (win$no_data_before_dose) {
    win <- list(
      data = clean_conc_blq_df(numeric(0), numeric(0)),
      post_bolus = logical(0), post_bolus_times = numeric(0),
      time.dose = time.dose, route = route, duration.dose = duration.dose
    )
  } else if (!is_interval && is.finite(end)) {
    # Non-interval calls trim samples and doses after finite `end` (and any
    # post-bolus sample at `end`) to match auclast/aucall/aucinf.*.
    keep <- win$data$time < end | (win$data$time == end & !win$post_bolus)
    win$data <- win$data[keep, , drop = FALSE]
    win$post_bolus <- win$post_bolus[keep]
    d_keep <- !is.na(win$time.dose) & win$time.dose < end
    d_trim <- auxcint_slice_dose_args(
      win$time.dose, win$route, win$duration.dose, d_keep
    )
    win$time.dose <- d_trim$time.dose
    win$route <- d_trim$route
    win$duration.dose <- d_trim$duration.dose
  }
  data <- win$data
  if (!is_interval && nrow(data) > 0L &&
      !any(data$time > start) && (start %in% data$time)) {
    return(list(
      value = structure(
        NA_real_,
        exclude =
          "AUC cannot be calculated with only one measured concentration"
      ),
      hl_used = FALSE,
      integrated = TRUE
    ))
  }
  c0_vals <- numeric(0)
  if (length(bolus_times) > 0L) {
    c0_res <- auxciv_bolus_c0s(
      bolus_times = bolus_times, data = data,
      post_bolus_times = win$post_bolus_times,
      conc.measured = conc.measured, time.measured = time.measured,
      time.dose = time.dose, end = end, options = options
    )
    if (!identical(c0_res$status, "ok")) {
      return(list(value = c0_res$result, hl_used = FALSE, integrated = FALSE))
    }
    c0_vals <- c0_res$values
  }
  int_res <- auxciv_integrate_boluses(
    data = data, post_bolus = win$post_bolus,
    post_bolus_times = win$post_bolus_times,
    conc.measured = conc.measured, time.measured = time.measured,
    start = start, int_end = if (is_interval) end else Inf,
    bolus_times = bolus_times, c0_vals = c0_vals,
    time.dose = win$time.dose, route = win$route,
    duration.dose = win$duration.dose,
    fun_auxcint = fun_auxcint,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast,
    options = options
  )
  list(value = int_res$value, hl_used = int_res$hl_used, integrated = TRUE)
}

# Integrate the C0-adjusted profile across `[start, int_end]`, splitting at
# every interior IV bolus in `(start, int_end)` while keeping `time_origin =
# start` for AUMC weighting.  Returns `list(value, hl_used)`.
auxciv_integrate_boluses <- function(data, post_bolus, post_bolus_times,
                                     conc.measured, time.measured,
                                     start, int_end, bolus_times, c0_vals,
                                     time.dose, route, duration.dose,
                                     fun_auxcint, auc.type,
                                     lambda.z, clast, options) {
  inner <- bolus_times[bolus_times > start]
  bounds <- c(start, inner, int_end)
  n_pieces <- length(bounds) - 1L
  pieces <- vector("list", n_pieces)
  for (k in seq_len(n_pieces)) {
    sub_start <- bounds[k]
    sub_end <- bounds[k + 1L]
    is_last <- k == n_pieces
    bolus_idx <- match(sub_start, bolus_times)
    starts_at_bolus <- !is.na(bolus_idx)
    keep_hi <-
      if (is_last) {
        rep(TRUE, nrow(data))
      } else {
        data$time < sub_end | (data$time == sub_end & !post_bolus)
      }
    if (starts_at_bolus) {
      keep <- data$time > sub_start & keep_hi
      sub_conc <- c(c0_vals[bolus_idx], data$conc[keep])
      sub_time <- c(sub_start, data$time[keep])
    } else {
      sub_conc <- data$conc[keep_hi]
      sub_time <- data$time[keep_hi]
    }
    ends_blq <- FALSE
    needs_gap_extrap <- FALSE
    if (!is_last) {
      p_mask <- sub_time >= sub_start & sub_time <= sub_end
      gap <- auxciv_prebolus_gap(
        p_times = sub_time[p_mask], p_conc = sub_conc[p_mask],
        t_hi = sub_end, dose_times = time.dose,
        hi_is_pb = sub_end %in% post_bolus_times, lambda.z = lambda.z,
        raw_times = time.measured, raw_conc = conc.measured,
        has_positive_before = any(
          sub_conc[sub_time < sub_start] > 0, na.rm = TRUE
        )
      )
      if (identical(gap$status, "zero")) {
        pieces[[k]] <- 0
        next
      }
      if (identical(gap$status, "na")) {
        return(list(
          value = structure(
            NA_real_,
            exclude = gap$exclude,
            exclude_unused_args = if (gap$used_hl) "clast" else NULL
          ),
          hl_used = gap$used_hl
        ))
      }
      if (isTRUE(gap$append_zero)) {
        sub_conc <- c(sub_conc, 0)
        sub_time <- c(sub_time, sub_end)
      }
      ends_blq <- isTRUE(gap$ends_blq)
      needs_gap_extrap <- identical(gap$status, "extrapolate")
    }
    d_mask <-
      if (starts_at_bolus) {
        time.dose >= sub_start
      } else {
        rep(TRUE, length(time.dose))
      }
    if (!is_last) {
      d_mask <- d_mask & time.dose <= sub_end
    }
    sub_doses <- auxcint_slice_dose_args(
      time.dose, route, duration.dose, d_mask
    )
    # Pieces before a later bolus follow one rule for every auc.type:
    # extrapolate a gap to the bolus with lambda.z, keep a trailing BLQ
    # segment when positive concentrations follow, and otherwise integrate to
    # the measured pre-bolus sample.
    piece_auc_type <-
      if (needs_gap_extrap) {
        "AUCinf"
      } else if (!is_last &&
                 any(data$conc[data$time > sub_end] > 0, na.rm = TRUE) &&
                 (identical(auc.type, "AUClast") || ends_blq)) {
        "AUCall"
      } else {
        auc.type
      }
    int_args <- list(
      conc = sub_conc, time = sub_time, start = sub_start, end = sub_end,
      time.dose = sub_doses$time.dose, route = sub_doses$route,
      duration.dose = sub_doses$duration.dose, options = options,
      check = FALSE, .time_origin = start, auc.type = piece_auc_type
    )
    if (identical(piece_auc_type, "AUCinf")) {
      int_args$lambda.z <- lambda.z
      if (is_last && !(length(clast) == 1L && is.na(clast))) {
        int_args$clast <- clast
      }
    }
    pieces[[k]] <- auxciv_int_call(fun_auxcint, int_args)
    if (n_pieces == 1L || is.na(pieces[[k]])) {
      val <- pieces[[k]]
      return(list(
        value = val,
        hl_used = auxcint_piece_used_hl(val) ||
          isTRUE(attr(val, "exclude_fallback", exact = TRUE))
      ))
    }
  }
  ret <- sum(vapply(X = pieces, FUN = as.numeric, FUN.VALUE = 0))
  used_hl <- any(vapply(pieces, auxcint_piece_used_hl, FUN.VALUE = TRUE))
  any_extrap <- any(vapply(
    pieces, auxcint_piece_extrapolated, FUN.VALUE = TRUE
  ))
  method <- PKNCA.choose.option(name = "auc.method", options = options)
  val <- auxcint_attach_attrs(
    ret, method = method, dose_aware = TRUE, auc.type = auc.type,
    used_hl = used_hl, extrapolates = any_extrap
  )
  list(value = val, hl_used = used_hl)
}

auxciv_int_call <- function(fun, args) {
  withCallingHandlers(
    do.call(fun, args),
    pknca_warning_interp_extrap_conc_dose = rlang::cnd_muffle
  )
}

#' @describeIn pk.calc.auxciv.int Calculate AUC over an interval for IV dosing
#'   with C0 back-extrapolation
#' @export
pk.calc.auciv.int <- function(conc, time, start, end, time.dose,
                              route = "extravascular", duration.dose = 0,
                              conc.measured = conc, time.measured = time,
                              options = list(), auc.type = "AUClast",
                              lambda.z = NA, clast = NA) {
  auxciv_run_dosing(
    conc = conc, time = time, start = start, end = end,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    fun_auxcint = pk.calc.aucint, options = options,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast,
    is_interval = TRUE, call = rlang::caller_env()
  )
}

pknca_concept(pk.calc.auciv.int) <- "auc"

#' @describeIn pk.calc.auxciv.int Calculate AUMC over an interval for IV dosing
#'   with C0 back-extrapolation
#' @export
pk.calc.aumciv.int <- function(conc, time, start, end, time.dose,
                               route = "extravascular", duration.dose = 0,
                               conc.measured = conc, time.measured = time,
                               options = list(), auc.type = "AUClast",
                               lambda.z = NA, clast = NA) {
  auxciv_run_dosing(
    conc = conc, time = time, start = start, end = end,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    fun_auxcint = pk.calc.aumcint, options = options,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast,
    is_interval = TRUE, call = rlang::caller_env()
  )
}

pknca_concept(pk.calc.aumciv.int) <- "aumc"

# Determine the infusion start concentration for sparse IV estimators,
# following the dense rule: 0 only when there is no dose before `start_val`
# (and no predose sample); otherwise average replicated measured values with
# `sparse_mean_profile()` and interpolate/extrapolate with
# `interp.extrap.conc.dose()`.
sparse_iv_start_conc <- function(conc, time, start_val, rel_boluses, cls,
                                 conc.measured, time.measured, extrapolate,
                                 auc.type, lambda.z, conc.blq, options) {
  if (any(rel_boluses == 0)) {
    return(list(start_conc = NA_real_, start_exclude = NULL))
  }
  has_meas <- !is.null(conc.measured) && !is.null(time.measured)
  meas_c <- if (has_meas) conc.measured else conc
  meas_t <- if (has_meas) time.measured else time + start_val
  if (length(meas_c) == 0L || all(is.na(meas_c))) {
    return(list(start_conc = NA_real_, start_exclude = NULL))
  }
  meas_mean <- sparse_mean_profile(
    data.frame(conc = meas_c, time = meas_t, subject = seq_along(meas_c))
  )
  has_prior_dose <- any(!is.na(cls$time.dose) & cls$time.dose < start_val)
  if (!has_prior_dose && !any(meas_mean$time <= start_val)) {
    return(list(start_conc = 0, start_exclude = NULL))
  }
  use_hl_start <- extrapolate || (has_prior_dose && any(rel_boluses > 0))
  start_lz <- if (use_hl_start) lambda.z else NA_real_
  interp_val <- auxciv_int_call(
    interp.extrap.conc.dose,
    list(
      conc = meas_mean$conc, time = meas_mean$time, time.out = start_val,
      time.dose = cls$time.dose, route.dose = cls$route,
      duration.dose = cls$duration.dose, out.after = FALSE,
      method = "linear",
      auc.type = if (use_hl_start) "AUCinf" else auc.type,
      lambda.z = start_lz, conc.blq = conc.blq, options = options
    )
  )
  if (is.na(interp_val)) {
    return(list(
      start_conc = NA_real_,
      start_exclude = auxcint_missing_interp_message(start_val, start_lz)
    ))
  }
  list(start_conc = as.numeric(interp_val), start_exclude = NULL)
}

# Shared dosing-aware dispatch for the sparse IV AUC/AUMC estimators.  Without
# `time.dose`, behaves as a single IV bolus at time 0; with `time.dose`,
# follows the same rule as `pk.calc.auxciv.int()`.
sparse_auxciv_result <- function(conc, time, subject, lambda.z = NA,
                                 lambda.z.time.first = NA,
                                 lambda.z.time.last = NA,
                                 lambda.z.n.points = NA,
                                 moment, extrapolate, auc.type = "AUClast",
                                 name, start = NULL, end = NULL,
                                 time.dose = NULL, route = NULL,
                                 duration.dose = NULL,
                                 conc.measured = NULL, time.measured = NULL,
                                 ..., options = list(),
                                 call = rlang::caller_env()) {
  bolus_times <- 0
  dose_times <- 0
  start_conc <- NA_real_
  start_exclude <- NULL
  time_offset <- 0
  exclude <- NULL
  if (auxciv_is_dosing_mode(start, end, time.dose, route, duration.dose,
                            call = call)) {
    dots <- sparse_check_dots(..., call = call)
    start_val <- start %||% 0
    end_val <- end %||% Inf
    cls <- auxciv_classify_doses(
      start = start_val, end = end_val, time.dose = time.dose,
      route = route, duration.dose = duration.dose, snap = TRUE
    )
    if (!identical(cls$status, "ok")) {
      bolus_times <- numeric(0)
      dose_times <- numeric(0)
      exclude <- cls$exclude
    } else {
      bolus_times <- cls$bolus_times - start_val
      dose_times <- cls$time.dose[!is.na(cls$time.dose)] - start_val
      start_info <- sparse_iv_start_conc(
        conc = conc, time = time, start_val = start_val,
        rel_boluses = bolus_times, cls = cls,
        conc.measured = conc.measured, time.measured = time.measured,
        extrapolate = extrapolate, auc.type = auc.type, lambda.z = lambda.z,
        conc.blq = dots$conc.blq, options = options
      )
      start_conc <- start_info$start_conc
      start_exclude <- start_info$start_exclude
      time_offset <- start_val
    }
  }
  sparse_auxc_result(
    conc = conc, time = time, subject = subject, lambda.z = lambda.z,
    lambda.z.time.first = lambda.z.time.first,
    lambda.z.time.last = lambda.z.time.last,
    lambda.z.n.points = lambda.z.n.points,
    moment = moment, extrapolate = extrapolate, auc.type = auc.type,
    bolus_times = bolus_times, dose_times = dose_times,
    start_conc = start_conc, start_exclude = start_exclude,
    time_offset = time_offset, name = name, ..., options = options,
    exclude = exclude, call = call
  )
}

#' Sparse AUC and AUMC for IV dosing with C0 back-extrapolation
#'
#' These are the `FUN_sparse` of `aucivlast`, `aucivall`, `aucivinf.obs`,
#' `aumcivlast`, `aumcivall`, and `aumcivinf.obs`:  with sparse PK after an IV
#' bolus and no concentration at time 0, \eqn{C_0} is
#' back-extrapolated from the mean profile with the methods of [pk.calc.c0()]
#' (log-linear from the first two means when the profile declines), and the
#' area from time 0 to the first sample is added to the sparse AUC (see
#' [pk.calc.auclast_sparse()], [pk.calc.sparse_auc()] for AUCall, and
#' [pk.calc.aucinf.obs_sparse()]).  \eqn{C_0} is
#' a function of the means, so its uncertainty is added to the standard error
#' with the delta method.  With the linear trapezoidal rule, the AUMC from time
#' 0 to the first sample does not depend on \eqn{C_0}.  As for [pk.calc.c0()],
#' a nonzero mean concentration at time 0 is used as \eqn{C_0} when it is
#' above the next mean; a zero there, measured or imputed (as by the
#' `start_conc0` imputation), or a trough at or below the next mean, is not.
#' When `time.dose` is supplied (as in [pk.nca()]), the estimators calculate
#' when the first dose inside `[start, end)` is an IV dose (whether or not it
#' is at `start`), returning `NA` otherwise (`"No IV dose in the interval"` or
#' `"The first dose in the interval is not an IV dose"`).  An IV infusion
#' returns the plain sparse AUC/AUMC without back-extrapolation (using `0` at
#' the interval start only when there is no dose before the interval start, and
#' the dense interpolation rule otherwise), and intervals with multiple doses
#' back-extrapolate after each IV bolus while infusions add nothing.  Any part
#' of the interval before the first dose is integrated as the plain AUC does;
#' without an earlier dose, the concentration before the first bolus is `0`
#' when nothing was measured (no gap and no half-life needed).  With an earlier
#' dose, and without a concentration directly before a later IV bolus (not a
#' post-bolus sample, unless the preceding piece ends in BLQ), all six
#' estimators extrapolate to the bolus with `lambda.z` (including that term in
#' the standard error), and return `NA` without a half-life.  When there is no
#' concentration between an earlier dose and a later IV bolus (not even a BLQ
#' sample), `NA` is returned with `"No concentration between the dose at <time>
#' and the IV bolus dose at <bolus>"`.
#'
#' @inheritParams pk.calc.aucinf.obs_sparse
#' @param start,end,time.dose,route,duration.dose,conc.measured,time.measured
#'   Optional dosing and interval inputs; when `time.dose` is supplied, follow
#'   the same IV bolus / infusion / multi-dose rule as [pk.calc.auxciv.int()]
#'   (supplying `start`, `end`, `route`, or `duration.dose` without `time.dose`
#'   is an error).  When `time.dose` is omitted (`NULL`), a single IV bolus at
#'   time 0 is assumed.
#' @returns A data.frame with the point estimate, its standard error, and the
#'   degrees of freedom, named for the parameter (for example, `aucivlast`,
#'   `aucivlast_se`, and `aucivlast_df`)
#' @details The sparse variance theory is defined for the linear trapezoidal
#'   rule only, so these use the linear trapezoidal rule on the BLQ-cleaned
#'   mean profile and ignore the `auc.method` option; [pk.nca()] says so when
#'   the option is set to anything else.
#' @family Sparse Methods
#' @export
pk.calc.aucivlast_sparse <- function(conc, time, subject, lambda.z = NA,
                                     lambda.z.time.first = NA,
                                     lambda.z.time.last = NA,
                                     lambda.z.n.points = NA,
                                     start = NULL, end = NULL, time.dose = NULL,
                                     route = NULL, duration.dose = NULL,
                                     conc.measured = NULL, time.measured = NULL,
                                     ..., options = list()) {
  sparse_auxciv_result(
    conc = conc, time = time, subject = subject, lambda.z = lambda.z,
    lambda.z.time.first = lambda.z.time.first,
    lambda.z.time.last = lambda.z.time.last,
    lambda.z.n.points = lambda.z.n.points, moment = FALSE, extrapolate = FALSE,
    name = "aucivlast", start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose, conc.measured = conc.measured,
    time.measured = time.measured, ..., options = options
  )
}

#' @describeIn pk.calc.aucivlast_sparse Sparse AUCall for IV dosing
#' @export
pk.calc.aucivall_sparse <- function(conc, time, subject, lambda.z = NA,
                                    lambda.z.time.first = NA,
                                    lambda.z.time.last = NA,
                                    lambda.z.n.points = NA,
                                    start = NULL, end = NULL, time.dose = NULL,
                                    route = NULL, duration.dose = NULL,
                                    conc.measured = NULL, time.measured = NULL,
                                    ..., options = list()) {
  sparse_auxciv_result(
    conc = conc, time = time, subject = subject, lambda.z = lambda.z,
    lambda.z.time.first = lambda.z.time.first,
    lambda.z.time.last = lambda.z.time.last,
    lambda.z.n.points = lambda.z.n.points, moment = FALSE, extrapolate = FALSE,
    auc.type = "AUCall", name = "aucivall", start = start, end = end,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    ..., options = options
  )
}

#' @describeIn pk.calc.aucivlast_sparse Sparse AUCinf,obs for IV dosing
#' @export
pk.calc.aucivinf.obs_sparse <- function(conc, time, subject, lambda.z,
                                        lambda.z.time.first, lambda.z.time.last,
                                        lambda.z.n.points, start = NULL,
                                        end = NULL, time.dose = NULL,
                                        route = NULL, duration.dose = NULL,
                                        conc.measured = NULL,
                                        time.measured = NULL,
                                        ..., options = list()) {
  sparse_auxciv_result(
    conc = conc, time = time, subject = subject, lambda.z = lambda.z,
    lambda.z.time.first = lambda.z.time.first,
    lambda.z.time.last = lambda.z.time.last,
    lambda.z.n.points = lambda.z.n.points, moment = FALSE, extrapolate = TRUE,
    name = "aucivinf.obs", start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose, conc.measured = conc.measured,
    time.measured = time.measured, ..., options = options
  )
}


# Shared formalsmap entries and companion helper for IV AUC/AUMC registrations.
auxciv_dosing_formalsmap <- list(
  conc = "conc.group", time = "time.group",
  time.dose = "time.dose.group", route = "route.group",
  duration.dose = "duration.dose.group",
  conc.measured = "conc.group.measured",
  time.measured = "time.group.measured"
)

auxciv_sparse_formalsmap <- list(
  time.dose = "time.dose.group", route = "route.group",
  duration.dose = "duration.dose.group",
  conc.measured = "conc.group.measured",
  time.measured = "time.group.measured"
)

add_auciv_sparse_companions <- function(name, unit_type, pretty_base, desc_base,
                                        se_code, df_code, se_note) {
  cdisc_base <- gsub(",", " ", desc_base, fixed = TRUE)
  add.interval.col(
    name = paste0(name, "_se"), FUN = NA, unit_type = unit_type,
    pretty_name = paste(pretty_base, "(IV dosing) standard error"),
    desc = paste("SE of", desc_base, "IV (sparse PK only)"), depends = name,
    pptestcd_cdisc = se_code,
    pptest_cdisc = paste("Sparse", cdisc_base, "IV standard error"),
    formula_note = se_note
  )
  add.interval.col(
    name = paste0(name, "_df"), FUN = NA, unit_type = "count",
    pretty_name = paste(pretty_base, "(IV dosing) degrees of freedom"),
    desc = paste("DF for", desc_base, "IV (sparse PK only)"), depends = name,
    pptestcd_cdisc = df_code,
    pptest_cdisc = paste("Sparse", cdisc_base, "IV degrees of freedom"),
    formula = paste0(
      "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}",
      "{tr\\left(\\left(M\\Omega\\right)^2\\right)}$"
    ),
    formula_note = paste0(
      "Satterthwaite approximation for any sampling design ",
      "(Nedelman and Jia 1998, eq. 6)"
    )
  )
}

auxciv_se_note_auc <- paste0(
  "With sparse PK, the trapezoidal weights plus the delta-method gradient of ",
  "the back-extrapolated C0"
)
auxciv_se_note_aumc <- paste0(
  "With sparse PK, the trapezoidal weights on the moment means (C0 does not ",
  "change the AUMC with the linear trapezoidal rule)"
)
auxciv_se_note_inf_tail <- paste0(
  ", the extrapolation weight at tlast, and the delta-method gradient for ",
  "lambda.z when the sparse_lambda_z_se option is \"delta\""
)

add_auciv_col <- function(name, kind, is_int, auc_type, plain_dep,
                          pretty_name, desc, cdisc_cd, cdisc_txt,
                          clast_param = NULL, fun_sparse = NULL,
                          formula = NULL, tier = "uncommon") {
  fun <- paste0("pk.calc.", kind, "iv", if (is_int) ".int" else "")
  depends <- if (is_int && identical(auc_type, "AUCinf")) {
    plain_dep
  } else if (!is_int && identical(auc_type, "AUCinf")) {
    c(plain_dep, "lambda.z", clast_param)
  } else {
    c(plain_dep, "lambda.z")
  }
  fm_tail <- if (!is_int) {
    list(c0 = NULL, auc.type = I(auc_type), clast = clast_param)
  } else if (identical(auc_type, "AUClast")) {
    list(lambda.z = "lambda.z")
  } else if (identical(auc_type, "AUCall")) {
    list(auc.type = I("AUCall"), lambda.z = "lambda.z")
  } else {
    list(auc.type = I("AUCinf"), lambda.z = "lambda.z", clast = clast_param)
  }
  base_fm <- if (is_int) {
    auxciv_dosing_formalsmap
  } else {
    c(stats::setNames(list(NULL), kind), auxciv_dosing_formalsmap)
  }
  args <- list(
    name = name, FUN = fun, unit_type = kind, pretty_name = pretty_name,
    depends = depends, desc = desc, sparse = FALSE,
    formalsmap = c(base_fm, fm_tail),
    selection = list(route = "iv_bolus"),
    pptestcd_cdisc = cdisc_cd, pptest_cdisc = cdisc_txt, tier = tier
  )
  if (!is.null(fun_sparse)) {
    args$FUN_sparse <- fun_sparse
    args$formalsmap_sparse <- auxciv_sparse_formalsmap
  }
  if (!is.null(formula)) {
    args$formula <- formula
  }
  do.call(add.interval.col, args)
}

add_auciv_col(
  "aucivlast", "auc", FALSE, "AUClast", "auclast", "AUClast (IV dosing)",
  "AUClast, IV back-extrap C0", "AUCLST", "AUC to Last Nonzero Conc",
  fun_sparse = "pk.calc.aucivlast_sparse", tier = "common",
  formula = paste0(
    "$AUC_{\\text{iv,last}} = AUC_{\\text{last}}",
    " + AUC_{\\text{last}}(C_0) - AUC_{\\text{last}}(C(0))$"
  )
)

add_auciv_sparse_companions(
  "aucivlast", "auc", "AUClast", "AUClast", "AUCIVLSE", "AUCIVLDF",
  auxciv_se_note_auc
)

add_auciv_col(
  "aucivall", "auc", FALSE, "AUCall", "aucall", "AUCall (IV dosing)",
  "AUCall, IV back-extrap C0", "AUCALL", "AUC All",
  fun_sparse = "pk.calc.aucivall_sparse",
  formula = paste0(
    "$AUC_{\\text{iv,all}} = AUC_{\\text{all}}",
    " + AUC_{\\text{last}}(C_0) - AUC_{\\text{last}}(C(0))$"
  )
)

add_auciv_sparse_companions(
  "aucivall", "auc", "AUCall", "AUCall", "AUCIVASE", "AUCIVADF",
  auxciv_se_note_auc
)

add_auciv_col(
  "aucivint.last", "auc", TRUE, "AUClast", "aucint.last",
  "AUCint,last (IV dosing)", "AUCint,last, IV back-extrap C0",
  "AUCINT", "AUC from T1 to T2",
  formula = paste0(
    "$AUC_{\\text{iv,int,last}} = AUC_{\\text{int,last}}",
    " + AUC_{\\text{int,last}}(C_0)",
    " - AUC_{\\text{int,last}}(C_{\\text{start}})$"
  )
)

add_auciv_col(
  "aucivint.all", "auc", TRUE, "AUCall", "aucint.all",
  "AUCint,all (IV dosing)", "AUCint,all, IV back-extrap C0",
  "AUCINT", "AUC from T1 to T2",
  formula = paste0(
    "$AUC_{\\text{iv,int,all}} = AUC_{\\text{int,all}}",
    " + AUC_{\\text{int,all}}(C_0) - AUC_{\\text{int,all}}(C_{\\text{start}})$"
  )
)

add_auciv_col(
  "aucivint.inf.obs", "auc", TRUE, "AUCinf", "aucint.inf.obs",
  "AUCint,inf,obs (IV dosing)", "AUCint,inf,obs, IV back-extrap C0",
  "AUCINT", "AUC from T1 to T2", clast_param = "clast.obs", tier = "common",
  formula = paste0(
    "$AUC_{\\text{iv,int,}\\infty\\text{,obs}} =",
    " AUC_{\\text{int,}\\infty\\text{,obs}}",
    " + AUC_{\\text{int,}\\infty\\text{,obs}}(C_0)",
    " - AUC_{\\text{int,}\\infty\\text{,obs}}(C_{\\text{start}})$"
  )
)

add_auciv_col(
  "aucivint.inf.pred", "auc", TRUE, "AUCinf", "aucint.inf.pred",
  "AUCint,inf,pred (IV dosing)", "AUCint,inf,pred, IV back-extrap C0",
  "AUCINT", "AUC from T1 to T2", clast_param = "clast.pred",
  formula = paste0(
    "$AUC_{\\text{iv,int,}\\infty\\text{,pred}} =",
    " AUC_{\\text{int,}\\infty\\text{,pred}}",
    " + AUC_{\\text{int,}\\infty\\text{,pred}}(C_0)",
    " - AUC_{\\text{int,}\\infty\\text{,pred}}(C_{\\text{start}})$"
  )
)

add_auciv_col(
  "aucivinf.obs", "auc", FALSE, "AUCinf", "aucinf.obs",
  "AUCinf,obs (IV dosing)", "AUCinf,obs, IV back-extrap C0",
  "AUCIFO", "AUC Infinity Obs", clast_param = "clast.obs",
  fun_sparse = "pk.calc.aucivinf.obs_sparse", tier = "common",
  formula = paste0(
    "$AUC_{\\text{iv,}\\infty\\text{,obs}} = AUC_{\\infty,\\text{obs}}",
    " + AUC_{\\text{last}}(C_0) - AUC_{\\text{last}}(C(0))$"
  )
)

add_auciv_sparse_companions(
  "aucivinf.obs", "auc", "AUCinf,obs", "AUCinf,obs", "AUCIVISE", "AUCIVIDF",
  paste0(auxciv_se_note_auc, auxciv_se_note_inf_tail)
)

add_auciv_col(
  "aucivinf.pred", "auc", FALSE, "AUCinf", "aucinf.pred",
  "AUCinf,pred (IV dosing)", "AUCinf,pred, IV back-extrap C0",
  "AUCIFP", "AUC Infinity Pred", clast_param = "clast.pred",
  formula = paste0(
    "$AUC_{\\text{iv,}\\infty\\text{,pred}} = AUC_{\\infty,\\text{pred}}",
    " + AUC_{\\text{last}}(C_0) - AUC_{\\text{last}}(C(0))$"
  )
)


#' @describeIn pk.calc.auxciv Calculate the percent back-extrapolated AUC for IV
#'   administration
#' @details The calculation for back-extrapolation is `100*(1 - auc/auciv)`.  It
#'   requires a measured concentration at time 0; without one, `auc` does not
#'   describe the observed part of `auciv` (it either cannot be calculated or,
#'   for the `aucint` family, already extrapolates back to time 0 with
#'   `conc.origin`), so `NA` is returned.  In [pk.nca()], an imputed point at
#'   the interval start is not taken as measured:  `aucivpbext.*` checks the
#'   unimputed concentrations and returns `NA` without a measured concentration
#'   at the interval start.  When both `auc` and `auciv` are 0 (as on an
#'   all-zero profile), `0` is returned because nothing was back-extrapolated.
#'
#'   When `auciv` is less than `auc` by more than `sqrt(.Machine$double.eps)`
#'   times the larger of the two, the concentration at the dose time (measured,
#'   or replaced by an imputation for the interval) is above the C0 that
#'   `auciv` used, and the result is `NA` with that reason and a
#'   `pknca_warning_auciv_pbext_negative` warning; within the tolerance, the
#'   result is 0.  With the default [pk.calc.c0()] methods in [pk.nca()], a
#'   measured concentration at the dose time is C0 when it is above the next
#'   concentration and is at or below C0 otherwise, so `auciv < auc` occurs
#'   only in direct calls or if a custom imputation alters a measured
#'   concentration at the dose time to lie above C0.  Only `conc.blq` and
#'   `conc.na` are accepted in `...` (as in [pk.calc.auciv()]); any other
#'   argument signals `pknca_error_unknown_argument`.
#'
#'   When `time.dose` is supplied (as in [pk.nca()]), the dosing in
#'   `[start, end)` governs whether back-extrapolation applies (supplying
#'   `start`, `end`, `route`, or `duration.dose` without `time.dose` stops with
#'   `pknca_error_auciv_missing_time_dose`):
#'   \itemize{
#'     \item Doses for which the IV AUC is `NA` (no IV dose in the interval,
#'       non-IV first dose, or missing dose time or IV duration) return `NA`
#'       with that reason.
#'     \item No IV bolus in `[start, end)` (infusions only) returns `0` when
#'       `auciv` is calculated (or `NA` when `auciv` is `NA`).
#'     \item One dose in `[start, end)`, an IV bolus at `start`, calculates
#'       `100 * (1 - auc / auciv)` as above (requiring a measured concentration
#'       at `start`).
#'     \item Any other dosing (several doses with a bolus, or a bolus after
#'       `start`) returns `NA` with `"The percent back-extrapolated is
#'       calculated only for a single IV bolus at the start of the interval"`.
#'   }
#' @param auc The AUC calculated without C0 back-extrapolation
#' @param auciv The AUC calculated using `c0`
#' @returns `pk.calc.auciv_pbext`: The AUC percent back-extrapolated
#' @export
pk.calc.auciv_pbext <- function(conc, time, auc, auciv,
                                start = NULL, end = NULL, time.dose = NULL,
                                route = NULL, duration.dose = NULL, ...,
                                options = list(), check = TRUE) {
  call <- rlang::caller_env()
  dots <- assert_unknown_dots(
    "pk.calc.auciv_pbext",
    ...,
    allowed = c("conc.blq", "conc.na"),
    call = call
  )
  dosing_mode <- auxciv_is_dosing_mode(
    start, end, time.dose, route, duration.dose, call = call
  )
  if (check) {
    assert_conc_time(conc = conc, time = time)
  }
  if (dosing_mode) {
    start_val <- start %||% 0
    end_val <- end %||% Inf
    cls <- auxciv_classify_doses(
      start = start_val, end = end_val, time.dose = time.dose,
      route = route, duration.dose = duration.dose, snap = TRUE
    )
    if (!identical(cls$status, "ok")) {
      return(structure(
        NA_real_, exclude = cls$exclude, exclude_unused_args = "auc"
      ))
    }
    if (length(cls$bolus_times) == 0L) {
      val <- if (is.na(auciv)) NA_real_ else 0
      return(structure(val, exclude_unused_args = "auc"))
    }
    in_interval <-
      !is.na(cls$time.dose) &
      cls$time.dose >= start_val &
      cls$time.dose < end_val
    single_bolus_at_start <-
      sum(in_interval) == 1L &&
      length(cls$bolus_times) == 1L &&
      cls$bolus_times[1L] == start_val
    if (!single_bolus_at_start) {
      return(structure(
        NA_real_,
        exclude = paste0(
          "The percent back-extrapolated is calculated only for a single ",
          "IV bolus at the start of the interval"
        ),
        exclude_unused_args = c("auc", "auciv")
      ))
    }
    time <- snap_time(time, c(start_val, end_val, cls$time.dose))
    in_win <- time >= start_val & time <= end_val
    conc <- conc[in_win]
    time <- time[in_win]
  } else {
    start_val <- 0
  }
  if (check && length(conc) > 0L) {
    data <- clean.conc.blq(
      conc, time,
      conc.blq = dots[["conc.blq"]],
      conc.na = dots[["conc.na"]],
      options = options,
      check = FALSE
    )
  } else {
    data <- data.frame(conc = conc, time = time)
  }
  if (!(start_val %in% data$time)) {
    return(structure(
      NA_real_,
      exclude = paste0(
        "Percent back-extrapolated requires a measured concentration at time 0"
      )
    ))
  }
  if (!is.na(auciv) && !is.na(auc) && auc == 0 && auciv == 0) {
    # Both AUCs are zero: nothing is back-extrapolated
    return(0)
  }
  if (!is.na(auciv) && !is.na(auc) && auciv < auc) {
    if (abs(auc - auciv) <= sqrt(.Machine$double.eps) * max(abs(auc), abs(auciv))) {
      # Floating-point noise in two equal AUCs:  nothing is back-extrapolated
      return(0)
    }
    # The AUC without C0 starts from the concentration measured at the dose
    # time, and that concentration is above the C0 that auciv used
    rlang::warn(
      paste(
        "The AUC with C0 is less than the AUC without it:  the concentration",
        "at the dose time (measured, or imputed for the interval) is above C0,",
        "so the percent back-extrapolated is not calculated"
      ),
      class = "pknca_warning_auciv_pbext_negative"
    )
    return(
      structure(
        NA_real_,
        exclude = "The concentration at the dose time (measured or imputed) is above C0"
      )
    )
  }
  100*(1 - auc/auciv)
}

pknca_concept(pk.calc.auciv_pbext) <- "auc_extrapolation"

add_auciv_pbext_col <- function(suffix, hist, base_label, plain, iv,
                                cdisc_cd, cdisc_txt, formula,
                                tier = "uncommon") {
  add.interval.col(
    name = paste0("aucivpbext.", suffix),
    historical_names = paste0("aucivpbext", hist),
    FUN = "pk.calc.auciv_pbext", unit_type = "%",
    pretty_name = paste0("AUCbext (based on ", base_label, ")"),
    depends = c(plain, iv), desc = paste0("Back-extrap %, IV, ", base_label),
    sparse = FALSE,
    formalsmap = list(
      auc = plain, auciv = iv,
      conc = "conc.group.measured", time = "time.group.measured",
      time.dose = "time.dose.group", route = "route.group",
      duration.dose = "duration.dose.group"
    ),
    pptestcd_cdisc = cdisc_cd, pptest_cdisc = cdisc_txt,
    formula = formula, tier = tier
  )
}

add_auciv_pbext_col(
  "last", "last", "AUClast", "auclast", "aucivlast", "AUCIVPLT",
  "AUCbext (based on AUClast)",
  paste0("$\\%AUC_{\\text{bext,last}} = 100 \\cdot \\left(1 - ",
         "\\frac{AUC_{\\text{last}}}{AUC_{\\text{iv,last}}}\\right)$")
)
add_auciv_pbext_col(
  "all", "all", "AUCall", "aucall", "aucivall", "AUCIVPEA",
  "AUCbext (based on AUCall)",
  paste0("$\\%AUC_{\\text{bext,all}} = 100 \\cdot \\left(1 - ",
         "\\frac{AUC_{\\text{all}}}{AUC_{\\text{iv,all}}}\\right)$")
)
add_auciv_pbext_col(
  "int.last", "int.last", "AUCint,last", "aucint.last", "aucivint.last",
  "AUCIVPIL", "AUCbext (based on AUCint,last)",
  paste0("$\\%AUC_{\\text{bext,int,last}} = 100 \\cdot \\left(1 - ",
         "\\frac{AUC_{\\text{int,last}}}{AUC_{\\text{iv,int,last}}}\\right)$")
)
add_auciv_pbext_col(
  "int.all", "int.all", "AUCint,all", "aucint.all", "aucivint.all",
  "AUCIVPIA", "AUCbext (based on AUCint,all)",
  paste0("$\\%AUC_{\\text{bext,int,all}} = 100 \\cdot \\left(1 - ",
         "\\frac{AUC_{\\text{int,all}}}{AUC_{\\text{iv,int,all}}}\\right)$")
)
add_auciv_pbext_col(
  "inf.obs", "inf.obs", "AUCinf,obs", "aucinf.obs", "aucivinf.obs",
  "AUCPBEO", "AUC %Back Extrapolation Obs",
  paste0("$\\%AUC_{\\text{bext,}\\infty\\text{,obs}} = 100 \\cdot \\left(1 - ",
         "\\frac{AUC_{\\infty,\\text{obs}}}",
         "{AUC_{\\text{iv,}\\infty\\text{,obs}}}\\right)$"),
  tier = "common"
)
add_auciv_pbext_col(
  "inf.pred", "inf.pred", "AUCinf,pred", "aucinf.pred", "aucivinf.pred",
  "AUCPBEP", "AUC %Back Extrapolation Pred",
  paste0("$\\%AUC_{\\text{bext,}\\infty\\text{,pred}} = 100 \\cdot \\left(1 - ",
         "\\frac{AUC_{\\infty,\\text{pred}}}",
         "{AUC_{\\text{iv,}\\infty\\text{,pred}}}\\right)$")
)


#' @describeIn pk.calc.auxciv Calculate AUMC for intravenous dosing with C0 back-extrapolation
#' @param aumc The AUMC calculated using `conc` and `time` without `c0`
#'   (unused when `time.dose` is supplied)
#' @export
pk.calc.aumciv <- function(conc, time, c0 = NA, aumc, auc.type = NULL,
                           lambda.z = NA, clast = NA,
                           start = NULL, end = NULL, time.dose = NULL,
                           route = NULL, duration.dose = NULL,
                           conc.measured = conc, time.measured = time,
                           ..., options = list(), check = TRUE) {
  pk.calc.auxciv(
    conc = conc, time = time, c0 = c0, auxc = aumc,
    fun_auxc_last = pk.calc.aumc.last, fun_auxc = pk.calc.aumc,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast,
    start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    fun_auxcint = pk.calc.aumcint,
    ..., options = options, check = check, auxc_name = "aumc"
  )
}

pknca_concept(pk.calc.aumciv) <- "aumc"

#' @describeIn pk.calc.aucivlast_sparse Sparse AUMClast for IV dosing
#' @export
pk.calc.aumcivlast_sparse <- function(conc, time, subject, lambda.z = NA,
                                      lambda.z.time.first = NA,
                                      lambda.z.time.last = NA,
                                      lambda.z.n.points = NA,
                                      start = NULL, end = NULL,
                                      time.dose = NULL, route = NULL,
                                      duration.dose = NULL,
                                      conc.measured = NULL,
                                      time.measured = NULL,
                                      ..., options = list()) {
  sparse_auxciv_result(
    conc = conc, time = time, subject = subject, lambda.z = lambda.z,
    lambda.z.time.first = lambda.z.time.first,
    lambda.z.time.last = lambda.z.time.last,
    lambda.z.n.points = lambda.z.n.points, moment = TRUE, extrapolate = FALSE,
    name = "aumcivlast", start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose, conc.measured = conc.measured,
    time.measured = time.measured, ..., options = options
  )
}

#' @describeIn pk.calc.aucivlast_sparse Sparse AUMCall for IV dosing
#' @export
pk.calc.aumcivall_sparse <- function(conc, time, subject, lambda.z = NA,
                                     lambda.z.time.first = NA,
                                     lambda.z.time.last = NA,
                                     lambda.z.n.points = NA,
                                     start = NULL, end = NULL, time.dose = NULL,
                                     route = NULL, duration.dose = NULL,
                                     conc.measured = NULL, time.measured = NULL,
                                     ..., options = list()) {
  sparse_auxciv_result(
    conc = conc, time = time, subject = subject, lambda.z = lambda.z,
    lambda.z.time.first = lambda.z.time.first,
    lambda.z.time.last = lambda.z.time.last,
    lambda.z.n.points = lambda.z.n.points, moment = TRUE, extrapolate = FALSE,
    auc.type = "AUCall", name = "aumcivall", start = start, end = end,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    ..., options = options
  )
}

#' @describeIn pk.calc.aucivlast_sparse Sparse AUMCinf,obs for IV dosing
#' @export
pk.calc.aumcivinf.obs_sparse <- function(conc, time, subject, lambda.z,
                                         lambda.z.time.first,
                                         lambda.z.time.last, lambda.z.n.points,
                                         start = NULL, end = NULL,
                                         time.dose = NULL, route = NULL,
                                         duration.dose = NULL,
                                         conc.measured = NULL,
                                         time.measured = NULL,
                                         ..., options = list()) {
  sparse_auxciv_result(
    conc = conc, time = time, subject = subject, lambda.z = lambda.z,
    lambda.z.time.first = lambda.z.time.first,
    lambda.z.time.last = lambda.z.time.last,
    lambda.z.n.points = lambda.z.n.points, moment = TRUE, extrapolate = TRUE,
    name = "aumcivinf.obs", start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose, conc.measured = conc.measured,
    time.measured = time.measured, ..., options = options
  )
}
# Register all standard AUMC IV versions
add_auciv_col(
  "aumcivlast", "aumc", FALSE, "AUClast", "aumclast", "AUMClast (IV dosing)",
  "AUMClast, IV back-extrap C0", "AUMCLST", "AUMC to Last Nonzero Conc",
  fun_sparse = "pk.calc.aumcivlast_sparse"
)

add_auciv_sparse_companions(
  "aumcivlast", "aumc", "AUMClast", "AUMClast", "AUMIVLSE", "AUMIVLDF",
  auxciv_se_note_aumc
)

add_auciv_col(
  "aumcivall", "aumc", FALSE, "AUCall", "aumcall", "AUMCall (IV dosing)",
  "AUMCall, IV back-extrap C0", "AUMCIVA", "AUMCall (IV dosing)",
  fun_sparse = "pk.calc.aumcivall_sparse"
)

add_auciv_sparse_companions(
  "aumcivall", "aumc", "AUMCall", "AUMCall", "AUMIVASE", "AUMIVADF",
  auxciv_se_note_aumc
)

add_auciv_col(
  "aumcivint.last", "aumc", TRUE, "AUClast", "aumcint.last",
  "AUMCint,last (IV dosing)", "AUMCint,last, IV back-extrap C0",
  "AUMCIVIL", "AUMCint,last (IV dosing)"
)

add_auciv_col(
  "aumcivint.inf.pred", "aumc", TRUE, "AUCinf", "aumcint.inf.pred",
  "AUMCint,inf,pred (IV dosing)", "AUMCint,inf,pred, IV back-extrap C0",
  "AUMIVIIP", "AUMCint,inf,pred (IV dosing)", clast_param = "clast.pred"
)

add_auciv_col(
  "aumcivint.inf.obs", "aumc", TRUE, "AUCinf", "aumcint.inf.obs",
  "AUMCint,inf,obs (IV dosing)", "AUMCint,inf,obs, IV back-extrap C0",
  "AUMIVIIO", "AUMCint,inf,obs (IV dosing)", clast_param = "clast.obs"
)

add_auciv_col(
  "aumcivint.all", "aumc", TRUE, "AUCall", "aumcint.all",
  "AUMCint,all (IV dosing)", "AUMCint,all, IV back-extrap C0",
  "AUMCIVIA", "AUMCint,all (IV dosing)"
)

add_auciv_col(
  "aumcivinf.obs", "aumc", FALSE, "AUCinf", "aumcinf.obs",
  "AUMCinf,obs (IV dosing)", "AUMCinf,obs, IV back-extrap C0",
  "AUMCIFO", "AUMC Infinity Obs", clast_param = "clast.obs",
  fun_sparse = "pk.calc.aumcivinf.obs_sparse"
)

add_auciv_sparse_companions(
  "aumcivinf.obs", "aumc", "AUMCinf,obs", "AUMCinf,obs", "AUMIVISE", "AUMIVIDF",
  paste0(
    auxciv_se_note_aumc, ", plus",
    sub(", and ", " and ", sub("^,", "", auxciv_se_note_inf_tail), fixed = TRUE)
  )
)

add_auciv_col(
  "aumcivinf.pred", "aumc", FALSE, "AUCinf", "aumcinf.pred",
  "AUMCinf,pred (IV dosing)", "AUMCinf,pred, IV back-extrap C0",
  "AUMCIFP", "AUMC Infinity Pred", clast_param = "clast.pred"
)


#===============================================================================
# PKNCA.set.summary
# Ordered: base → int (last → all) → inf (obs → pred)
#===============================================================================
# Geometric summaries for AUC and AUMC IV
PKNCA.set.summary(
  name = c(
    "aucivlast", "aucivall", "aucivint.last", "aucivint.all", "aucivint.inf.obs", "aucivint.inf.pred",
    "aucivinf.obs", "aucivinf.pred",
    "aumcivlast", "aumcivall", "aumcivint.last", "aumcivint.inf.pred", "aumcivint.inf.obs", "aumcivint.all", "aumcivinf.obs", "aumcivinf.pred"
  ),
  description = "geometric mean and geometric coefficient of variation",
  point = business.geomean,
  spread = business.geocv
)

# Sparse standard errors are shown with their estimates, and the degrees of
# freedom with the arithmetic mean and standard deviation
auciv_sparse_names <- c(
  "aucivlast", "aucivall", "aucivinf.obs",
  "aumcivlast", "aumcivall", "aumcivinf.obs"
)
for (sp_nm in auciv_sparse_names) {
  PKNCA.set.summary(
    name = paste0(sp_nm, "_se"),
    description = "estimate and standard error",
    point = business.mean,
    spread = summary_spread_one_se,
    spread_for = sp_nm
  )
}
PKNCA.set.summary(
  name = paste0(auciv_sparse_names, "_df"),
  description = "arithmetic mean and standard deviation",
  point = business.mean,
  spread = business.sd
)

# Arithmetic summaries for percent back-extrapolation
PKNCA.set.summary(
  name = c(
    "aucivpbext.last", "aucivpbext.all", "aucivpbext.int.last", "aucivpbext.int.all", "aucivpbext.inf.obs", "aucivpbext.inf.pred"
  ),
  description = "arithmetic mean and standard deviation",
  point = business.mean,
  spread = business.sd
)
