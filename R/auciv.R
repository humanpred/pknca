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
#'     and returns `NA` without a half-life.
#'   \item When the interval does not start at an IV dose, `NA` is returned
#'     with the reason `"The interval does not start at an IV dose"`.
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
#'   infusion, and returning `NA` when the interval does not start at an IV
#'   dose).  When `time.dose` is omitted (`NULL`), `c0` is used directly for a
#'   single IV bolus at time 0.
#' @param time.dose,route,duration.dose Optional dosing times, routes, and
#'   durations (as in [pk.calc.auxciv.int()])
#' @param conc.measured,time.measured Optional unimputed concentrations and
#'   times (as in [pk.calc.auxciv.int()])
#' @param fun_auxcint_last,fun_auxcint Optional interval AUXC functions used
#'   when dosing information is supplied (as in [pk.calc.auxciv.int()])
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
                           fun_auxcint_last = NULL, fun_auxcint = NULL,
                           ..., options = list(), check = TRUE,
                           auxc_name = "auxc") {
  auxciv_core(
    conc = conc, time = time, c0 = c0,
    auxc = if (missing(auxc)) NULL else auxc,
    auxc_missing = missing(auxc),
    fun_auxc_last = fun_auxc_last, fun_auxc = fun_auxc,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast,
    start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    fun_auxcint_last = fun_auxcint_last, fun_auxcint = fun_auxcint,
    ..., options = options, check = check, auxc_name = auxc_name,
    mark_lz_unused = !missing(lambda.z), call = rlang::caller_env()
  )
}

auxciv_core <- function(conc, time, c0 = NA, auxc, auxc_missing = FALSE,
                        fun_auxc_last, fun_auxc,
                        auc.type = NULL, lambda.z = NA, clast = NA,
                        start = NULL, end = NULL, time.dose = NULL,
                        route = NULL, duration.dose = NULL,
                        conc.measured = conc, time.measured = time,
                        fun_auxcint_last = NULL, fun_auxcint = NULL,
                        ..., options = list(), check = TRUE,
                        auxc_name = "auxc", mark_lz_unused = TRUE,
                        call = rlang::caller_env()) {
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
    options <- auxciv_apply_dots_options(dots, options)
    return(auxciv_run_dosing(
      conc = conc,
      time = time,
      start = start %||% 0,
      end = end %||% Inf,
      time.dose = time.dose,
      route = route,
      duration.dose = duration.dose,
      conc.measured = conc.measured,
      time.measured = time.measured,
      auxc = if (auxc_missing) NA_real_ else auxc,
      fun_auxcint_last = fun_auxcint_last,
      fun_auxcint = fun_auxcint,
      options = options,
      auc.type = auc.type %||% "AUClast",
      lambda.z = lambda.z,
      clast = clast,
      auxc_name = auxc_name,
      is_interval = FALSE,
      mark_lz_unused = mark_lz_unused,
      call = call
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
      auxc = if (no_after_zero && auxc_missing) NA_real_ else auxc,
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
#' @export
pk.calc.auciv <- function(conc, time, c0 = NA, auc, auc.type = NULL,
                          lambda.z = NA, clast = NA,
                          start = NULL, end = NULL, time.dose = NULL,
                          route = NULL, duration.dose = NULL,
                          conc.measured = conc, time.measured = time,
                          ..., options = list(), check = TRUE) {
  auxciv_core(
    conc = conc, time = time,
    c0 = c0, auxc = if (missing(auc)) NULL else auc,
    auxc_missing = missing(auc),
    fun_auxc_last = pk.calc.auc.last,
    fun_auxc = pk.calc.auc,
    auc.type = auc.type,
    lambda.z = lambda.z,
    clast = clast,
    start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    fun_auxcint_last = pk.calc.aucint.last,
    fun_auxcint = pk.calc.aucint,
    ...,
    options = options,
    check = check,
    auxc_name = "auc",
    mark_lz_unused = !missing(lambda.z),
    call = rlang::caller_env()
  )
}

pknca_concept(pk.calc.auciv) <- "auc"

#' Calculate AUXC (AUC or AUMC) over an interval for IV dosing with C0
#' back-extrapolation
#'
#' @details The interval must start at an IV dose.  For an IV bolus, the AUXC
#'   over the interval from the AUCint or AUMCint family (`auxc`) estimates the
#'   concentration at the start of the interval from the profile before the
#'   dose (see [pk.calc.auxcint()]), which is the trough rather than the
#'   concentration just after the bolus.  Here, `auxc` is adjusted by the
#'   difference between the interval AUXC of the profile with \eqn{C_0} at each
#'   IV bolus in `[start, end)` and that of the profile without \eqn{C_0} over
#'   `[start, end]`, so unchanged segments and tails cancel while every
#'   segment's integration method (including \eqn{T_{\max}} for `"lin-log"`)
#'   reflects the profile with \eqn{C_0}.  \eqn{C_0} is calculated with the
#'   methods of [pk.calc.c0()] from the concentrations from each bolus dose
#'   time to the end of the interval or the next dose (with BLQ and missing
#'   concentrations handled as the AUCint handles them).  As for [pk.calc.c0()]
#'   and `aucivlast`, a nonzero concentration measured at the dose time is
#'   \eqn{C_0} when it is above the first concentration after the dose (for a
#'   single bolus at `start`, the AUXCint then already starts from it and is
#'   returned unchanged); at or below it, it is the trough measured before the
#'   dose.  A concentration that imputation put at the dose time is not a
#'   measurement of \eqn{C_0}:  the concentrations measured before imputation
#'   (`conc.measured`) are used.  A post-bolus sample at a later IV bolus dose
#'   (strictly above both the previous measured sample and that dose's next
#'   measured sample in the same profile, or strictly above the next when there
#'   is no previous sample; BLQ counts as 0 and missing values are skipped
#'   regardless of `conc.blq` and `conc.na`) belongs only to the later dose and
#'   is excluded from the earlier dose's \eqn{C_0} and AUXC; a sample at or
#'   below a higher previous sample (such as from a larger earlier dose) is
#'   kept as predose.
#'
#'   An interval that starts at an IV infusion with no IV boluses in
#'   `[start, end)` has nothing to back-extrapolate, so the AUXCint is returned
#'   unchanged; an interval that does not start at an IV dose gives `NA` with
#'   the reason `"The interval does not start at an IV dose"`.  Infusions after
#'   an initial bolus add nothing.  When a later IV bolus falls inside the
#'   interval, the piece before it needs a concentration directly before that
#'   bolus (not a post-bolus sample) unless that piece ends in BLQ, in which
#'   case the concentration before the bolus is `0`; without one, every
#'   `auc.type` extrapolates to the bolus with `lambda.z`, and returns `NA`
#'   without a half-life.
#'
#'   Like the AUMCint, the AUMC is weighted by the time since `start`.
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
#' @param auxc The AUXC over the interval from the AUCint or AUMCint family
#' @param fun_auxcint_last The AUClast-type AUXCint function
#'   ([pk.calc.aucint.last()] or [pk.calc.aumcint.last()]), used as a fallback
#'   when `fun_auxcint` is `NULL`
#' @param fun_auxcint The AUXCint function ([pk.calc.aucint()] or
#'   [pk.calc.aumcint()]) used to integrate the profiles with and without
#'   \eqn{C_0} over `[start, end]` (required when `auc.type` is `"AUCinf"`)
#' @param auc.type,lambda.z,clast The AUC type of `auxc` and, for `"AUCinf"`,
#'   the half-life inputs it was calculated with
#' @inheritParams PKNCA.choose.option
#' @param auxc_name The name of `auxc` in an error message:  the argument as
#'   the calling function names it (`auc` or `aumc`)
#' @return The AUXC over the interval with C0 back-extrapolated
#' @family AUC calculations
#' @family AUMC calculations
#' @export
pk.calc.auxciv.int <- function(conc, time, start, end, time.dose, route = "extravascular",
                               duration.dose = 0,
                               conc.measured = conc, time.measured = time,
                               auxc, fun_auxcint_last, options = list(),
                               auc.type = "AUClast", lambda.z = NA, clast = NA, fun_auxcint = NULL,
                               auxc_name = "auxc") {
  call <- rlang::caller_env()
  auxciv_run_dosing(
    conc = conc, time = time, start = start, end = end,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    auxc = auxc, fun_auxcint_last = fun_auxcint_last,
    fun_auxcint = fun_auxcint, options = options,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast,
    auxc_name = auxc_name, is_interval = TRUE,
    mark_lz_unused = !missing(lambda.z), call = call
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

# Apply `method`, `conc.blq`, and `conc.na` from `...` over `options` so direct
# arguments take precedence over `options`.
auxciv_apply_dots_options <- function(dots, options) {
  if (!is.null(dots[["method"]])) {
    options$auc.method <- PKNCA.choose.option(
      name = "auc.method", value = dots[["method"]], options = options
    )
  }
  if (!is.null(dots[["conc.blq"]])) {
    options$conc.blq <- PKNCA.choose.option(
      name = "conc.blq", value = dots[["conc.blq"]], options = options
    )
  }
  if (!is.null(dots[["conc.na"]])) {
    options$conc.na <- PKNCA.choose.option(
      name = "conc.na", value = dots[["conc.na"]], options = options
    )
  }
  options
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

# Half-life arguments unused when lambda.z does not enter an IV AUXC result.
# Direct calls that omit `lambda.z` (outside AUCinf) do not attach a spurious
# `exclude_unused_args` attribute; `pk.nca()` always supplies `lambda.z`.
auxciv_unused_hl_args <- function(auc.type, mark_lz_unused = TRUE) {
  if (identical(auc.type, "AUCinf")) {
    c("lambda.z", "clast")
  } else if (mark_lz_unused) {
    "lambda.z"
  } else {
    character(0)
  }
}

# Append `unused` to the `"exclude_unused_args"` attribute of `value`.
auxciv_mark_unused <- function(value, unused) {
  if (length(unused) > 0L) {
    attr(value, "exclude_unused_args") <- unique(c(
      attr(value, "exclude_unused_args", exact = TRUE), unused
    ))
  }
  value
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
  iv_in_interval <- in_interval & route %in% "intravascular"
  dose_at_start <-
    !is.na(time.dose) & time.dose == start & route %in% "intravascular"
  if (!any(dose_at_start)) {
    return(list(
      status = "na",
      exclude = "The interval does not start at an IV dose"
    ))
  }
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

# Handle an interval starting at an IV infusion with no IV boluses in
# `[start, end)`: return `auxc` unchanged when available, or compute via
# `fun_auxcint` when `auxc` is NA (non-interval calls without a time-0 sample).
auxciv_run_infusion <- function(conc, time, start, end, int_end,
                                time.dose, route, duration.dose, auxc,
                                fun_auxcint_last, fun_auxcint, auc.type,
                                lambda.z, clast, options, is_interval,
                                auc_method_label, auxc_name,
                                mark_lz_unused = TRUE) {
  if (!is.na(auxc)) {
    if (!is_interval) {
      ret <- auxciv_with_method(auxc, auc_method_label, auc.type = auc.type)
      if (!identical(auc.type, "AUCinf")) {
        ret <- auxciv_mark_unused(
          ret, auxciv_unused_hl_args(auc.type, mark_lz_unused)
        )
      }
      return(ret)
    }
    return(auxciv_int_unchanged(
      auxc, auc.type, fun_auxcint, conc, time, start, end,
      time.dose, route, duration.dose, lambda.z, clast, options, check = TRUE,
      mark_lz_unused = mark_lz_unused
    ))
  }
  win <- auxciv_clean_window(
    conc = conc, time = time, start = start, end = end,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    options = options, is_interval = is_interval
  )
  res_plain <- auxciv_call_int(
    fun = fun_auxcint %||% fun_auxcint_last,
    use_full_fun = !is.null(fun_auxcint),
    conc = win$data$conc, time = win$data$time,
    start = start, end = int_end,
    time.dose = win$time.dose, route = win$route,
    duration.dose = win$duration.dose,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast,
    options = options, time_origin = start
  )
  if (!is.na(res_plain)) {
    attr(res_plain, "exclude") <- "DO NOT EXCLUDE"
  } else {
    unused <- c(
      auxc_name,
      if (!identical(auc.type, "AUCinf")) {
        auxciv_unused_hl_args(auc.type, mark_lz_unused)
      }
    )
    res_plain <- auxciv_mark_unused(res_plain, unused)
  }
  auxciv_with_method(res_plain, auc_method_label)
}

# Back-extrapolate C0 for every IV bolus in `bolus_times` from unimputed
# concentrations between each bolus and the next dose or `end`.  Returns
# `list(status = "ok", values = c0_vals)` or
# `list(status = "na", result = ...)`.
auxciv_bolus_c0s <- function(bolus_times, data, post_bolus_times,
                             conc.measured, time.measured, time.dose,
                             start, end, auxc, auc.type, is_interval, options,
                             auxc_name, mark_lz_unused = TRUE) {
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
      if (!is_interval && is.na(auxc) && length(bolus_times) == 1L &&
          (start %in% data$time)) {
        res_na <- auxciv_na_result(auxc, method = NULL, options = options)
        if (!identical(auc.type, "AUCinf")) {
          res_na <- auxciv_mark_unused(
            res_na, auxciv_unused_hl_args(auc.type, mark_lz_unused)
          )
        }
        return(list(status = "na", result = res_na))
      }
      return(list(
        status = "na",
        result = auxciv_dosing_na(
          "No concentration after the IV bolus dose in the interval",
          auc.type, is_interval, auxc_name = auxc_name,
          mark_lz_unused = mark_lz_unused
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
        result = auxciv_dosing_na(
          "c0 is not calculated", auc.type, is_interval,
          auxc_name = auxc_name, mark_lz_unused = mark_lz_unused
        )
      ))
    }
    c0_vals[b_idx] <- c0_b
  }
  list(status = "ok", values = c0_vals)
}

# Shared dosing-aware engine for `pk.calc.auxciv.int()` (`is_interval = TRUE`)
# and `pk.calc.auxciv()` (`is_interval = FALSE`).
auxciv_run_dosing <- function(conc, time, start, end, time.dose,
                              route = "extravascular", duration.dose = 0,
                              conc.measured = conc, time.measured = time,
                              auxc, fun_auxcint_last, fun_auxcint = NULL,
                              options = list(), auc.type = "AUClast",
                              lambda.z = NA, clast = NA, auxc_name = "auxc",
                              is_interval = TRUE, mark_lz_unused = TRUE,
                              call = rlang::caller_env()) {
  abort_invalid(
    length(auxc) != 1L ||
      ((is.character(auxc) || (is.list(auxc) && !is.data.frame(auxc))) &&
        !all(is.na(auxc))),
    auxc_name, "Must be one number (or NA)",
    class = "pknca_error_auxc_invalid", call = call
  )
  if (identical(auc.type, "AUCinf") && is.null(fun_auxcint)) {
    rlang::abort(
      paste0(
        "`fun_auxcint` (pk.calc.aucint() or pk.calc.aumcint()) must be ",
        "given when `auc.type` is \"AUCinf\""
      ),
      class = "pknca_error_auxciv_int_fun_missing"
    )
  }
  if (is_interval && is.na(auxc)) {
    return(auxciv_int_na(
      "AUCint is not calculated", auc.type, mark_lz_unused = mark_lz_unused
    ))
  }
  needs_snap <- is.null(attr(options, "pknca_post_bolus_times", exact = TRUE))
  cls <- auxciv_classify_doses(
    start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose, snap = needs_snap
  )
  if (!identical(cls$status, "ok")) {
    return(auxciv_dosing_na(
      cls$exclude, auc.type, is_interval, auxc_name = auxc_name,
      mark_lz_unused = mark_lz_unused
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

  int_end <- if (is_interval) end else Inf
  auc_method_label <-
    if (!is_interval) {
      paste0(
        "AUC: ",
        PKNCA.choose.option(name = "auc.method", options = options)
      )
    } else {
      NULL
    }
  if (length(bolus_times) == 0L) {
    return(auxciv_run_infusion(
      conc = conc, time = time, start = start, end = end, int_end = int_end,
      time.dose = time.dose, route = route, duration.dose = duration.dose,
      auxc = auxc, fun_auxcint_last = fun_auxcint_last,
      fun_auxcint = fun_auxcint, auc.type = auc.type, lambda.z = lambda.z,
      clast = clast, options = options, is_interval = is_interval,
      auc_method_label = auc_method_label, auxc_name = auxc_name,
      mark_lz_unused = mark_lz_unused
    ))
  }

  win <- auxciv_clean_window(
    conc = conc, time = time, start = start, end = end,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    options = options, is_interval = is_interval
  )
  data <- win$data
  c0_res <- auxciv_bolus_c0s(
    bolus_times = bolus_times, data = data,
    post_bolus_times = win$post_bolus_times,
    conc.measured = conc.measured, time.measured = time.measured,
    time.dose = time.dose, start = start, end = end, auxc = auxc,
    auc.type = auc.type, is_interval = is_interval, options = options,
    auxc_name = auxc_name, mark_lz_unused = mark_lz_unused
  )
  if (!identical(c0_res$status, "ok")) {
    return(c0_res$result)
  }
  c0_vals <- c0_res$values

  # Single bolus at `start` (the only dose in `[start, end)`): check whether
  # `auxc` already starts from C0.
  n_doses_in_int <- sum(
    !is.na(time.dose) & time.dose >= start & time.dose < end
  )
  single_start_bolus <-
    n_doses_in_int == 1L &&
    length(bolus_times) == 1L &&
    bolus_times[1L] == start
  if (single_start_bolus && !is.na(auxc)) {
    conc_at_start <- data$conc[data$time == start]
    if (length(conc_at_start) == 1L && isTRUE(c0_vals[1L] == conc_at_start)) {
      if (!is_interval) {
        ret <- auxciv_with_method(auxc, auc_method_label, auc.type = auc.type)
        if (!identical(auc.type, "AUCinf")) {
          ret <- auxciv_mark_unused(
            ret, auxciv_unused_hl_args(auc.type, mark_lz_unused)
          )
        }
        return(ret)
      }
      return(auxciv_int_unchanged(
        auxc, auc.type, fun_auxcint, data$conc, data$time, start, end,
        win$time.dose, win$route, win$duration.dose, lambda.z, clast,
        options, check = FALSE, mark_lz_unused = mark_lz_unused
      ))
    }
  }

  use_full_fun <- !is.null(fun_auxcint)
  c0_fun <- if (use_full_fun) fun_auxcint else fun_auxcint_last
  res_c0 <- auxciv_integrate_boluses(
    data = data, post_bolus = win$post_bolus,
    post_bolus_times = win$post_bolus_times,
    conc.measured = conc.measured, time.measured = time.measured,
    start = start, int_end = int_end,
    bolus_times = bolus_times, c0_vals = c0_vals,
    time.dose = win$time.dose, route = win$route,
    duration.dose = win$duration.dose,
    c0_fun = c0_fun, use_full_fun = use_full_fun,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast,
    options = options
  )
  if (is.na(res_c0)) {
    hl_needed <-
      isTRUE(attr(res_c0, "exclude_fallback", exact = TRUE)) ||
      isTRUE(attr(res_c0, "pknca_hl_needed", exact = TRUE))
    attr(res_c0, "pknca_hl_needed") <- NULL
    if (is_interval) {
      return(auxciv_int_na_result(
        res_c0, auc.type, hl_needed = hl_needed,
        mark_lz_unused = mark_lz_unused
      ))
    }
    unused <- c(
      auxc_name,
      if (!hl_needed) auxciv_unused_hl_args(auc.type, mark_lz_unused)
    )
    res_c0 <- auxciv_mark_unused(res_c0, unused)
    return(auxciv_with_method(res_c0, auc_method_label))
  }
  hl_enters <- auxcint_piece_used_hl(res_c0)
  if (!is_interval && (is.na(auxc) || n_doses_in_int > 1L)) {
    unused <- c(
      auxc_name,
      if (!hl_enters) auxciv_unused_hl_args(auc.type, mark_lz_unused)
    )
    res_c0 <- auxciv_mark_unused(res_c0, unused)
    if (!hl_enters) {
      attr(res_c0, "exclude") <- "DO NOT EXCLUDE"
    }
    method_out <-
      if (hl_enters && !identical(auc.type, "AUCinf")) {
        c(
          auc_method_label,
          paste0(pknca_extrap_method_prefix, pknca_extrap_method_halflife)
        )
      } else {
        auc_method_label
      }
    return(auxciv_with_method(res_c0, method_out, auc.type = auc.type))
  }
  res_orig <- auxciv_call_int(
    fun = c0_fun, use_full_fun = use_full_fun,
    conc = data$conc, time = data$time,
    start = start, end = int_end,
    time.dose = win$time.dose, route = win$route,
    duration.dose = win$duration.dose,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast,
    options = options, time_origin = start
  )
  if (is.na(res_orig)) {
    if (is_interval) {
      return(auxciv_int_na_result(
        res_orig, auc.type, mark_lz_unused = mark_lz_unused
      ))
    }
    if (!identical(auc.type, "AUCinf")) {
      res_orig <- auxciv_mark_unused(
        res_orig, auxciv_unused_hl_args(auc.type, mark_lz_unused)
      )
    }
    return(auxciv_with_method(res_orig, auc_method_label))
  }
  value <- as.numeric(auxc) + as.numeric(res_c0) - as.numeric(res_orig)
  auxc_excl <- attr(auxc, "exclude", exact = TRUE)
  res_method <- attr(res_c0, "method", exact = TRUE)
  if (is_interval) {
    if (!hl_enters || !identical(auxc_excl, "DO NOT EXCLUDE")) {
      attr(value, "exclude") <- auxc_excl
    }
    keep_method <-
      identical(auc.type, "AUCinf") ||
      hl_enters ||
      !is.null(attr(auxc, "method", exact = TRUE))
    auxciv_int_result(
      value,
      auc.type = auc.type,
      halflife_enters = hl_enters,
      method = if (keep_method) res_method else NULL,
      mark_lz_unused = mark_lz_unused
    )
  } else {
    attr(value, "exclude") <- auxc_excl
    if (!hl_enters) {
      value <- auxciv_mark_unused(
        value, auxciv_unused_hl_args(auc.type, mark_lz_unused)
      )
    }
    auxciv_with_method(value, auc_method_label, auc.type = auc.type)
  }
}

auxciv_with_method <- function(value, method_label, auc.type = NULL) {
  if (identical(auc.type, "AUCinf") && isTRUE(as.numeric(value) == 0)) {
    attr(value, "exclude") <- "DO NOT EXCLUDE"
  }
  if (!is.null(method_label)) {
    attr(value, "method") <- method_label
  }
  value
}

# Clean the concentration window for `auxciv_run_dosing()`.  Non-interval
# (`auciv*`/`aumciv*`) calls trim observations strictly after finite `end` (and
# any post-bolus sample at `end`) so they match `auclast`/`aucall`/`aucinf.*`.
auxciv_clean_window <- function(conc, time, start, end, time.dose, route,
                                duration.dose, options, is_interval) {
  win <- auxcint_clean_window(
    conc = conc, time = time, interval = c(start, end),
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    options = options, check = TRUE, dose_aware = TRUE
  )
  if (win$no_data_before_dose) {
    return(list(
      data = clean_conc_blq_df(numeric(0), numeric(0)),
      post_bolus = logical(0),
      post_bolus_times = numeric(0),
      time.dose = time.dose,
      route = route,
      duration.dose = duration.dose
    ))
  }
  if (!is_interval && is.finite(end)) {
    keep <- win$data$time < end | (win$data$time == end & !win$post_bolus)
    win$data <- win$data[keep, , drop = FALSE]
    win$post_bolus <- win$post_bolus[keep]
    d_keep <- !is.na(win$time.dose) & win$time.dose < end
    d_trimmed <- auxcint_slice_dose_args(
      win$time.dose, win$route, win$duration.dose, d_keep
    )
    win$time.dose <- d_trimmed$time.dose
    win$route <- d_trimmed$route
    win$duration.dose <- d_trimmed$duration.dose
  }
  win
}

# Invoke `pk.calc.aucint`/`pk.calc.aumcint` (or `*_last` fallback) with
# `.time_origin` and muffled interpolation warnings.
auxciv_call_int <- function(fun, use_full_fun, conc, time, start, end,
                            time.dose, route, duration.dose, auc.type,
                            lambda.z, clast, options, time_origin,
                            pass_clast = TRUE) {
  args <- list(
    conc = conc, time = time, start = start, end = end,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    options = options, check = FALSE, .time_origin = time_origin
  )
  if (use_full_fun) {
    args$auc.type <- auc.type
    if (identical(auc.type, "AUCinf")) {
      args$lambda.z <- lambda.z
      if (pass_clast && !(length(clast) == 1L && is.na(clast))) {
        args$clast <- clast
      }
    }
  }
  auxciv_int_call(fun, args)
}

# Integrate the C0-adjusted profile across `[start, int_end]`, splitting at
# every interior IV bolus in `(start, int_end)` while keeping `time_origin =
# start` for AUMC weighting.
auxciv_integrate_boluses <- function(data, post_bolus, post_bolus_times,
                                     conc.measured, time.measured,
                                     start, int_end, bolus_times, c0_vals,
                                     time.dose, route, duration.dose,
                                     c0_fun, use_full_fun, auc.type,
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
      p_times <- sub_time[p_mask]
      p_conc <- sub_conc[p_mask]
      has_prebolus <- any(p_times == sub_end)
      hi_is_pb <- sub_end %in% post_bolus_times
      ends_blq <- auxciv_piece_ends_blq(
        p_times = p_times, p_conc = p_conc, t_lo = sub_start, t_hi = sub_end,
        raw_times = time.measured, raw_conc = conc.measured,
        hi_is_pb = hi_is_pb
      )
      needs_gap_extrap <- !has_prebolus && !ends_blq
      if (needs_gap_extrap) {
        has_after <- any(p_times > sub_start)
        if (!has_after || is.na(lambda.z)) {
          return(structure(
            NA_real_,
            exclude = auxciv_missing_prebolus_reason(sub_end),
            exclude_unused_args = if (has_after) "clast" else NULL,
            pknca_hl_needed = has_after
          ))
        }
        if (!use_full_fun) {
          rlang::abort(
            paste0(
              "`fun_auxcint` (pk.calc.aucint() or pk.calc.aumcint()) must ",
              "be given when extrapolating to a later IV bolus"
            ),
            class = "pknca_error_auxciv_int_fun_missing"
          )
        }
      }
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
    pieces[[k]] <- auxciv_call_int(
      fun = c0_fun, use_full_fun = use_full_fun,
      conc = sub_conc, time = sub_time,
      start = sub_start, end = sub_end,
      time.dose = sub_doses$time.dose, route = sub_doses$route,
      duration.dose = sub_doses$duration.dose,
      auc.type = piece_auc_type, lambda.z = lambda.z, clast = clast,
      options = options, time_origin = start, pass_clast = is_last
    )
    if (n_pieces == 1L || is.na(pieces[[k]])) {
      return(pieces[[k]])
    }
  }
  ret <- sum(vapply(X = pieces, FUN = as.numeric, FUN.VALUE = 0))
  used_hl <- any(vapply(pieces, auxcint_piece_used_hl, FUN.VALUE = TRUE))
  any_extrap <- any(vapply(
    pieces, auxcint_piece_extrapolated, FUN.VALUE = TRUE
  ))
  method <- PKNCA.choose.option(name = "auc.method", options = options)
  auxcint_attach_attrs(
    ret, method = method, dose_aware = TRUE, auc.type = auc.type,
    used_hl = used_hl, extrapolates = any_extrap
  )
}

auxciv_dosing_na <- function(exclude, auc.type, is_interval,
                             auxc_name = "auxc", mark_lz_unused = TRUE) {
  if (is_interval) {
    auxciv_int_na(exclude, auc.type, mark_lz_unused = mark_lz_unused)
  } else {
    structure(
      NA_real_,
      exclude = exclude,
      exclude_unused_args = c(
        auxc_name, auxciv_unused_hl_args(auc.type, mark_lz_unused)
      )
    )
  }
}

auxciv_int_call <- function(fun, args) {
  withCallingHandlers(
    do.call(fun, args),
    pknca_warning_interp_extrap_conc_dose = rlang::cnd_muffle
  )
}

auxciv_int_na <- function(exclude, auc.type, mark_lz_unused = TRUE) {
  auxciv_int_result(
    structure(NA_real_, exclude = exclude),
    auc.type,
    mark_lz_unused = mark_lz_unused
  )
}

# Forward an NA result from pk.calc.auxcint() with its half-life and method
# metadata.
auxciv_int_na_result <- function(
  res, auc.type,
  hl_needed = isTRUE(attr(res, "exclude_fallback", exact = TRUE)),
  mark_lz_unused = TRUE
) {
  auxciv_int_result(
    res,
    auc.type = auc.type,
    halflife_enters = hl_needed,
    method = if (identical(auc.type, "AUCinf")) {
      attr(res, "method", exact = TRUE)
    } else {
      NULL
    },
    mark_lz_unused = mark_lz_unused
  )
}

# Return `auxc` unchanged (infusion or C0 == conc at `start`), reading AUCinf
# method and lambda.z use from `auxc`'s method attribute or one calculation.
auxciv_int_unchanged <- function(auxc, auc.type, fun_auxcint, conc, time,
                                 start, end, time.dose, route, duration.dose,
                                 lambda.z, clast, options, check,
                                 mark_lz_unused = TRUE) {
  if (!identical(auc.type, "AUCinf")) {
    return(auxciv_mark_unused(
      auxc, auxciv_unused_hl_args(auc.type, mark_lz_unused)
    ))
  }
  method <- attr(auxc, "method", exact = TRUE)
  if (is.null(method)) {
    method_args <- list(
      conc = conc, time = time, start = start, end = end,
      time.dose = time.dose, route = route, duration.dose = duration.dose,
      auc.type = "AUCinf", lambda.z = lambda.z,
      options = options, check = check
    )
    if (!(length(clast) == 1L && is.na(clast))) method_args$clast <- clast
    auxc_calc <- call_without_warnings(
      fun_auxcint, method_args, as_numeric = FALSE
    )
    method <- attr(auxc_calc, "method", exact = TRUE)
  }
  hl_tag <- paste0(pknca_extrap_method_prefix, pknca_extrap_method_halflife)
  auxciv_int_result(
    auxc, auc.type = auc.type,
    halflife_enters = hl_tag %in% method, method = method,
    mark_lz_unused = mark_lz_unused
  )
}

# Attach exclusion-skip and method metadata to a pk.calc.auxciv.int() result.
auxciv_int_result <- function(value, auc.type, halflife_enters = FALSE,
                              method = NULL, mark_lz_unused = TRUE) {
  if (!halflife_enters) {
    value <- auxciv_mark_unused(
      value, auxciv_unused_hl_args(auc.type, mark_lz_unused)
    )
  }
  if (!is.null(method)) {
    attr(value, "method") <- method
  }
  value
}

# `fun` called with `args`, with the warnings and messages it gives muffled
# (calculating the result gave them already).  With `as_numeric = TRUE`,
# returns a numeric value (or `NA_real_` on error); with `as_numeric = FALSE`,
# returns the raw result with its attributes (or `NULL` on error).
call_without_warnings <- function(fun, args, as_numeric = TRUE) {
  res <- suppressWarnings(suppressMessages(
    tryCatch(
      {
        val <- do.call(fun, args)
        if (as_numeric) as.numeric(val) else val
      },
      error = identity
    )
  ))
  if (inherits(res, "error")) {
    return(if (as_numeric) NA_real_ else NULL)
  }
  res
}

#' @describeIn pk.calc.auxciv.int Calculate AUC over an interval for IV dosing
#'   with C0 back-extrapolation
#' @param auc The AUC over the interval from the AUCint family
#' @export
pk.calc.auciv.int <- function(conc, time, start, end, time.dose, route = "extravascular",
                              duration.dose = 0,
                              conc.measured = conc, time.measured = time,
                              auc, options = list(), auc.type = "AUClast", lambda.z = NA, clast = NA) {
  auxciv_run_dosing(
    conc = conc, time = time, start = start, end = end,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    auxc = auc, fun_auxcint_last = pk.calc.aucint.last, options = options,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast,
    fun_auxcint = pk.calc.aucint, auxc_name = "auc",
    is_interval = TRUE, mark_lz_unused = !missing(lambda.z),
    call = rlang::caller_env()
  )
}

pknca_concept(pk.calc.auciv.int) <- "auc"

#' @describeIn pk.calc.auxciv.int Calculate AUMC over an interval for IV dosing
#'   with C0 back-extrapolation
#' @param aumc The AUMC over the interval from the AUMCint family
#' @export
pk.calc.aumciv.int <- function(conc, time, start, end, time.dose, route = "extravascular",
                               duration.dose = 0,
                               conc.measured = conc, time.measured = time,
                               aumc, options = list(), auc.type = "AUClast", lambda.z = NA, clast = NA) {
  auxciv_run_dosing(
    conc = conc, time = time, start = start, end = end,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    auxc = aumc, fun_auxcint_last = pk.calc.aumcint.last, options = options,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast,
    fun_auxcint = pk.calc.aumcint, auxc_name = "aumc",
    is_interval = TRUE, mark_lz_unused = !missing(lambda.z),
    call = rlang::caller_env()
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
  start_lz <- if (extrapolate) lambda.z else NA_real_
  interp_val <- auxciv_int_call(
    interp.extrap.conc.dose,
    list(
      conc = meas_mean$conc,
      time = meas_mean$time,
      time.out = start_val,
      time.dose = cls$time.dose,
      route.dose = cls$route,
      duration.dose = cls$duration.dose,
      out.after = FALSE,
      method = "linear",
      auc.type = if (extrapolate) "AUCinf" else auc.type,
      lambda.z = start_lz,
      conc.blq = conc.blq,
      options = options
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
                                 mark_lz_unused = TRUE,
                                 call = rlang::caller_env()) {
  if (!auxciv_is_dosing_mode(start, end, time.dose, route, duration.dose,
                             call = call)) {
    return(sparse_auxc_result(
      conc = conc, time = time, subject = subject, lambda.z = lambda.z,
      lambda.z.time.first = lambda.z.time.first,
      lambda.z.time.last = lambda.z.time.last,
      lambda.z.n.points = lambda.z.n.points,
      moment = moment, extrapolate = extrapolate, auc.type = auc.type,
      bolus_times = 0, name = name, ..., options = options,
      mark_lz_unused = mark_lz_unused
    ))
  }
  dots <- sparse_check_dots(..., call = call)
  start_val <- start %||% 0
  end_val <- end %||% Inf
  cls <- auxciv_classify_doses(
    start = start_val, end = end_val, time.dose = time.dose,
    route = route, duration.dose = duration.dose, snap = TRUE
  )
  if (!identical(cls$status, "ok")) {
    ret <- unify_sparse_result(
      data.frame(NA_real_, NA_real_, NA_real_),
      name = name,
      method = c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ")
    )
    attr(ret, "exclude") <- cls$exclude
    if (mark_lz_unused) {
      attr(ret, "exclude_unused_args") <- c(
        "lambda.z", "lambda.z.time.first", "lambda.z.time.last",
        "lambda.z.n.points"
      )
    }
    return(ret)
  }
  rel_boluses <- cls$bolus_times - start_val
  start_info <- sparse_iv_start_conc(
    conc = conc, time = time, start_val = start_val,
    rel_boluses = rel_boluses, cls = cls,
    conc.measured = conc.measured, time.measured = time.measured,
    extrapolate = extrapolate, auc.type = auc.type, lambda.z = lambda.z,
    conc.blq = dots$conc.blq, options = options
  )
  sparse_auxc_result(
    conc = conc, time = time, subject = subject, lambda.z = lambda.z,
    lambda.z.time.first = lambda.z.time.first,
    lambda.z.time.last = lambda.z.time.last,
    lambda.z.n.points = lambda.z.n.points,
    moment = moment, extrapolate = extrapolate, auc.type = auc.type,
    bolus_times = rel_boluses, start_conc = start_info$start_conc,
    start_exclude = start_info$start_exclude, time_offset = start_val,
    name = name, ..., options = options, mark_lz_unused = mark_lz_unused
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
#' When `time.dose` is supplied (as in [pk.nca()]), an IV infusion returns the
#' plain sparse AUC/AUMC without back-extrapolation (using `0` at the interval
#' start only when there is no dose before the interval start, and the dense
#' interpolation rule otherwise), intervals not starting at an IV dose return
#' `NA`, and intervals with multiple doses back-extrapolate after each IV bolus
#' while infusions add nothing.  Without a concentration directly before a
#' later IV bolus (not a post-bolus sample, unless the preceding piece ends in
#' BLQ), all six estimators extrapolate to the bolus with `lambda.z` (including
#' that term in the standard error), and return `NA` without a half-life.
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
pk.calc.aucivlast_sparse <- function(conc, time, subject,
                                     lambda.z = NA,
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
    lambda.z.n.points = lambda.z.n.points,
    moment = FALSE, extrapolate = FALSE, name = "aucivlast",
    start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    ..., options = options, mark_lz_unused = !missing(lambda.z)
  )
}

#' @describeIn pk.calc.aucivlast_sparse Sparse AUCall for IV dosing
#' @export
pk.calc.aucivall_sparse <- function(conc, time, subject,
                                    lambda.z = NA,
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
    lambda.z.n.points = lambda.z.n.points,
    moment = FALSE, extrapolate = FALSE, auc.type = "AUCall",
    name = "aucivall",
    start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    ..., options = options, mark_lz_unused = !missing(lambda.z)
  )
}

#' @describeIn pk.calc.aucivlast_sparse Sparse AUCinf,obs for IV dosing
#' @export
pk.calc.aucivinf.obs_sparse <- function(conc, time, subject, lambda.z,
                                        lambda.z.time.first,
                                        lambda.z.time.last,
                                        lambda.z.n.points,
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
    lambda.z.n.points = lambda.z.n.points,
    moment = FALSE, extrapolate = TRUE, name = "aucivinf.obs",
    start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    ..., options = options
  )
}


add.interval.col(
  name = "aucivlast",
  FUN = "pk.calc.auciv",
  FUN_sparse = "pk.calc.aucivlast_sparse",
  unit_type = "auc",
  pretty_name = "AUClast (IV dosing)",
  depends = c("auclast", "lambda.z"),
  desc = "AUClast, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(
    auc = "auclast", conc = "conc.group", time = "time.group",
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured",
    c0 = NULL, auc.type = I("AUClast"), clast = NULL
  ),
  formalsmap_sparse = list(
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured"
  ),
  selection = list(route = "iv_bolus"),
  # Shares the plain auclast CDISC code
  pptestcd_cdisc = "AUCLST",
  pptest_cdisc = "AUC to Last Nonzero Conc",
  formula = paste0(
    "$AUC_{\\text{iv,last}} = AUC_{\\text{last}}",
    " + AUC_{\\text{last}}(C_0) - AUC_{\\text{last}}(C(0))$"
  ),
  tier = "common")

add.interval.col(
  name = "aucivlast_se",
  FUN = NA,
  unit_type = "auc",
  pretty_name = "AUClast (IV dosing) standard error",
  desc = "SE of AUClast IV (sparse PK only)",
  depends = "aucivlast",
  pptestcd_cdisc = "AUCIVLSE",
  pptest_cdisc = "Sparse AUClast IV standard error",
  formula_note = "With sparse PK, the trapezoidal weights plus the delta-method gradient of the back-extrapolated C0")

add.interval.col(
  name = "aucivlast_df",
  FUN = NA,
  unit_type = "count",
  pretty_name = "AUClast (IV dosing) degrees of freedom",
  desc = "DF for AUClast IV (sparse PK only)",
  depends = "aucivlast",
  pptestcd_cdisc = "AUCIVLDF",
  pptest_cdisc = "Sparse AUClast IV degrees of freedom",
  formula = "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$",
  formula_note = "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)")

add.interval.col(
  name = "aucivall",
  FUN = "pk.calc.auciv",
  FUN_sparse = "pk.calc.aucivall_sparse",
  unit_type = "auc",
  pretty_name = "AUCall (IV dosing)",
  depends = c("aucall", "lambda.z"),
  desc = "AUCall, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(
    auc = "aucall", conc = "conc.group", time = "time.group",
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured",
    c0 = NULL, auc.type = I("AUCall"), clast = NULL
  ),
  formalsmap_sparse = list(
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured"
  ),
  selection = list(route = "iv_bolus"),
  # Shares the plain aucall CDISC code
  pptestcd_cdisc = "AUCALL",
  pptest_cdisc = "AUC All",
  formula = paste0(
    "$AUC_{\\text{iv,all}} = AUC_{\\text{all}}",
    " + AUC_{\\text{last}}(C_0) - AUC_{\\text{last}}(C(0))$"
  ))

add.interval.col(
  name = "aucivall_se",
  FUN = NA,
  unit_type = "auc",
  pretty_name = "AUCall (IV dosing) standard error",
  desc = "SE of AUCall IV (sparse PK only)",
  depends = "aucivall",
  pptestcd_cdisc = "AUCIVASE",
  pptest_cdisc = "Sparse AUCall IV standard error",
  formula_note = "With sparse PK, the trapezoidal weights plus the delta-method gradient of the back-extrapolated C0")

add.interval.col(
  name = "aucivall_df",
  FUN = NA,
  unit_type = "count",
  pretty_name = "AUCall (IV dosing) degrees of freedom",
  desc = "DF for AUCall IV (sparse PK only)",
  depends = "aucivall",
  pptestcd_cdisc = "AUCIVADF",
  pptest_cdisc = "Sparse AUCall IV degrees of freedom",
  formula = "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$",
  formula_note = "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)")

add.interval.col(
  name = "aucivint.last",
  FUN = "pk.calc.auciv.int",
  unit_type = "auc",
  pretty_name = "AUCint,last (IV dosing)",
  depends = c("aucint.last", "lambda.z"),
  desc = "AUCint,last, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(
    auc = "aucint.last", conc = "conc.group", time = "time.group",
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured",
    lambda.z = "lambda.z"
  ),
  # Selected for IV bolus default tables so infusions keep the plain family
  selection = list(route = "iv_bolus"),
  # Shares the plain aucint.last CDISC code
  pptestcd_cdisc = "AUCINT",
  pptest_cdisc = "AUC from T1 to T2",
  formula = paste0(
    "$AUC_{\\text{iv,int,last}} = AUC_{\\text{int,last}}",
    " + AUC_{\\text{int,last}}(C_0)",
    " - AUC_{\\text{int,last}}(C_{\\text{start}})$"
  ))

add.interval.col(
  name = "aucivint.all",
  FUN = "pk.calc.auciv.int",
  unit_type = "auc",
  pretty_name = "AUCint,all (IV dosing)",
  depends = c("aucint.all", "lambda.z"),
  desc = "AUCint,all, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(
    auc = "aucint.all", conc = "conc.group", time = "time.group",
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured",
    auc.type = I("AUCall"), lambda.z = "lambda.z"
  ),
  # Selected for IV bolus default tables so infusions keep the plain family
  selection = list(route = "iv_bolus"),
  # Shares the plain aucint CDISC code
  pptestcd_cdisc = "AUCINT",
  pptest_cdisc = "AUC from T1 to T2",
  formula = paste0(
    "$AUC_{\\text{iv,int,all}} = AUC_{\\text{int,all}}",
    " + AUC_{\\text{int,all}}(C_0) - AUC_{\\text{int,all}}(C_{\\text{start}})$"
  ))

add.interval.col(
  name = "aucivint.inf.obs",
  FUN = "pk.calc.auciv.int",
  unit_type = "auc",
  pretty_name = "AUCint,inf,obs (IV dosing)",
  depends = "aucint.inf.obs",
  desc = "AUCint,inf,obs, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(auc = "aucint.inf.obs", conc = "conc.group", time = "time.group", time.dose = "time.dose.group",
                    route = "route.group",
                    duration.dose = "duration.dose.group",
                    conc.measured = "conc.group.measured",
                    time.measured = "time.group.measured",
                    auc.type = I("AUCinf"), lambda.z = "lambda.z", clast = "clast.obs"),
  # Selected for IV bolus default tables so infusions keep the plain family
  selection = list(route = "iv_bolus"),
  # Shares the plain aucint.inf.obs CDISC code
  pptestcd_cdisc = "AUCINT",
  pptest_cdisc = "AUC from T1 to T2",
  formula = paste0(
    "$AUC_{\\text{iv,int,}\\infty\\text{,obs}} =",
    " AUC_{\\text{int,}\\infty\\text{,obs}}",
    " + AUC_{\\text{int,}\\infty\\text{,obs}}(C_0)",
    " - AUC_{\\text{int,}\\infty\\text{,obs}}(C_{\\text{start}})$"
  ),
  tier = "common")

add.interval.col(
  name = "aucivint.inf.pred",
  FUN = "pk.calc.auciv.int",
  unit_type = "auc",
  pretty_name = "AUCint,inf,pred (IV dosing)",
  depends = "aucint.inf.pred",
  desc = "AUCint,inf,pred, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(auc = "aucint.inf.pred", conc = "conc.group", time = "time.group", time.dose = "time.dose.group",
                    route = "route.group",
                    duration.dose = "duration.dose.group",
                    conc.measured = "conc.group.measured",
                    time.measured = "time.group.measured",
                    auc.type = I("AUCinf"), lambda.z = "lambda.z", clast = "clast.pred"),
  # Selected for IV bolus default tables so infusions keep the plain family
  selection = list(route = "iv_bolus"),
  # Shares the plain aucint CDISC code
  pptestcd_cdisc = "AUCINT",
  pptest_cdisc = "AUC from T1 to T2",
  formula = paste0(
    "$AUC_{\\text{iv,int,}\\infty\\text{,pred}} =",
    " AUC_{\\text{int,}\\infty\\text{,pred}}",
    " + AUC_{\\text{int,}\\infty\\text{,pred}}(C_0)",
    " - AUC_{\\text{int,}\\infty\\text{,pred}}(C_{\\text{start}})$"
  ))

add.interval.col(
  name = "aucivinf.obs",
  FUN = "pk.calc.auciv",
  FUN_sparse = "pk.calc.aucivinf.obs_sparse",
  unit_type = "auc",
  pretty_name = "AUCinf,obs (IV dosing)",
  depends = c("aucinf.obs", "lambda.z", "clast.obs"),
  desc = "AUCinf,obs, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(
    auc = "aucinf.obs", conc = "conc.group", time = "time.group",
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured",
    c0 = NULL, auc.type = I("AUCinf"), clast = "clast.obs"
  ),
  formalsmap_sparse = list(
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured"
  ),
  selection = list(route = "iv_bolus"),
  # Shares the plain aucinf.obs CDISC code
  pptestcd_cdisc = "AUCIFO",
  pptest_cdisc = "AUC Infinity Obs",
  formula = paste0(
    "$AUC_{\\text{iv,}\\infty\\text{,obs}} = AUC_{\\infty,\\text{obs}}",
    " + AUC_{\\text{last}}(C_0) - AUC_{\\text{last}}(C(0))$"
  ),
  tier = "common")

add.interval.col(
  name = "aucivinf.obs_se",
  FUN = NA,
  unit_type = "auc",
  pretty_name = "AUCinf,obs (IV dosing) standard error",
  desc = "SE of AUCinf,obs IV (sparse PK only)",
  depends = "aucivinf.obs",
  pptestcd_cdisc = "AUCIVISE",
  pptest_cdisc = "Sparse AUCinf obs IV standard error",
  formula_note = "With sparse PK, the trapezoidal weights plus the delta-method gradient of the back-extrapolated C0, the extrapolation weight at tlast, and the delta-method gradient for lambda.z when the sparse_lambda_z_se option is \"delta\"")

add.interval.col(
  name = "aucivinf.obs_df",
  FUN = NA,
  unit_type = "count",
  pretty_name = "AUCinf,obs (IV dosing) degrees of freedom",
  desc = "DF for AUCinf,obs IV (sparse PK only)",
  depends = "aucivinf.obs",
  pptestcd_cdisc = "AUCIVIDF",
  pptest_cdisc = "Sparse AUCinf obs IV degrees of freedom",
  formula = "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$",
  formula_note = "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)")

add.interval.col(
  name = "aucivinf.pred",
  FUN = "pk.calc.auciv",
  unit_type = "auc",
  pretty_name = "AUCinf,pred (IV dosing)",
  depends = c("aucinf.pred", "lambda.z", "clast.pred"),
  desc = "AUCinf,pred, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(
    auc = "aucinf.pred", conc = "conc.group", time = "time.group",
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured",
    c0 = NULL, auc.type = I("AUCinf"), clast = "clast.pred"
  ),
  selection = list(route = "iv_bolus"),
  # Shares the plain aucinf.pred CDISC code
  pptestcd_cdisc = "AUCIFP",
  pptest_cdisc = "AUC Infinity Pred",
  formula = paste0(
    "$AUC_{\\text{iv,}\\infty\\text{,pred}} = AUC_{\\infty,\\text{pred}}",
    " + AUC_{\\text{last}}(C_0) - AUC_{\\text{last}}(C(0))$"
  ))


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
#' @param auc The AUC calculated without C0 back-extrapolation 
#' @param auciv The AUC calculated using `c0`
#' @returns `pk.calc.auciv_pbext`: The AUC percent back-extrapolated
#' @export
pk.calc.auciv_pbext <- function(conc, time, auc, auciv, ..., options = list(), check = TRUE) {
  dots <- assert_unknown_dots(
    "pk.calc.auciv_pbext",
    ...,
    allowed = c("conc.blq", "conc.na")
  )
  if (check) {
    assert_conc_time(conc = conc, time = time)
    data <-
      clean.conc.blq(
        conc, time,
        conc.blq = dots[["conc.blq"]],
        conc.na = dots[["conc.na"]],
        options = options,
        check = FALSE
      )
  } else {
    data <- data.frame(conc = conc, time = time)
  }
  if (!(0 %in% data$time)) {
    return(
      structure(
        NA_real_,
        exclude = "Percent back-extrapolated requires a measured concentration at time 0"
      )
    )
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

add.interval.col(
  name = "aucivpbext.last", historical_names = "aucivpbextlast",
  FUN = "pk.calc.auciv_pbext",
  unit_type = "%",
  pretty_name = "AUCbext (based on AUClast)",
  depends = c("auclast", "aucivlast"),
  desc = "Back-extrap %, IV, AUClast",
  sparse = FALSE,
  formalsmap = list(auc="auclast", auciv="aucivlast"),
  pptestcd_cdisc="AUCIVPLT",
  pptest_cdisc="AUCbext (based on AUClast)",
  formula = "$\\%AUC_{\\text{bext,last}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{last}}}{AUC_{\\text{iv,last}}}\\right)$")

add.interval.col(
  name = "aucivpbext.all", historical_names = "aucivpbextall",
  FUN = "pk.calc.auciv_pbext",
  unit_type = "%",
  pretty_name = "AUCbext (based on AUCall)",
  depends = c("aucall", "aucivall"),
  desc = "Back-extrap %, IV, AUCall",
  sparse = FALSE,
  formalsmap = list(auc="aucall", auciv="aucivall"),
  pptestcd_cdisc="AUCIVPEA",
  pptest_cdisc="AUCbext (based on AUCall)",
  formula = "$\\%AUC_{\\text{bext,all}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{all}}}{AUC_{\\text{iv,all}}}\\right)$")

add.interval.col(
  name = "aucivpbext.int.last", historical_names = "aucivpbextint.last",
  FUN = "pk.calc.auciv_pbext",
  unit_type = "%",
  pretty_name = "AUCbext (based on AUCint,last)",
  depends = c("aucint.last", "aucivint.last"),
  desc = "Back-extrap %, IV, AUCint,last",
  sparse = FALSE,
  formalsmap = list(auc="aucint.last", auciv="aucivint.last"),
  pptestcd_cdisc="AUCIVPIL",
  pptest_cdisc="AUCbext (based on AUCint,last)",
  formula = "$\\%AUC_{\\text{bext,int,last}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{int,last}}}{AUC_{\\text{iv,int,last}}}\\right)$")

add.interval.col(
  name = "aucivpbext.int.all", historical_names = "aucivpbextint.all",
  FUN = "pk.calc.auciv_pbext",
  unit_type = "%",
  pretty_name = "AUCbext (based on AUCint,all)",
  depends = c("aucint.all", "aucivint.all"),
  desc = "Back-extrap %, IV, AUCint,all",
  sparse = FALSE,
  formalsmap = list(auc="aucint.all", auciv="aucivint.all"),
  pptestcd_cdisc="AUCIVPIA",
  pptest_cdisc="AUCbext (based on AUCint,all)",
  formula = "$\\%AUC_{\\text{bext,int,all}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{int,all}}}{AUC_{\\text{iv,int,all}}}\\right)$")

add.interval.col(
  name = "aucivpbext.inf.obs", historical_names = "aucivpbextinf.obs",
  FUN = "pk.calc.auciv_pbext",
  unit_type = "%",
  pretty_name = "AUCbext (based on AUCinf,obs)",
  depends = c("aucinf.obs", "aucivinf.obs"),
  desc = "Back-extrap %, IV, AUCinf,obs",
  sparse = FALSE,
  formalsmap = list(auc="aucinf.obs", auciv="aucivinf.obs"),
  pptestcd_cdisc="AUCPBEO",
  pptest_cdisc="AUC %Back Extrapolation Obs",
  formula = "$\\%AUC_{\\text{bext,}\\infty\\text{,obs}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\infty,\\text{obs}}}{AUC_{\\text{iv,}\\infty\\text{,obs}}}\\right)$",
  tier = "common")

add.interval.col(
  name = "aucivpbext.inf.pred", historical_names = "aucivpbextinf.pred",
  FUN = "pk.calc.auciv_pbext",
  unit_type = "%",
  pretty_name = "AUCbext (based on AUCinf,pred)",
  depends = c("aucinf.pred", "aucivinf.pred"),
  desc = "Back-extrap %, IV, AUCinf,pred",
  sparse = FALSE,
  formalsmap = list(auc="aucinf.pred", auciv="aucivinf.pred"),
  pptestcd_cdisc="AUCPBEP",
  pptest_cdisc="AUC %Back Extrapolation Pred",
  formula = "$\\%AUC_{\\text{bext,}\\infty\\text{,pred}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\infty,\\text{pred}}}{AUC_{\\text{iv,}\\infty\\text{,pred}}}\\right)$")


#' @describeIn pk.calc.auxciv Calculate AUMC for intravenous dosing with C0 back-extrapolation
#' @param aumc The AUMC calculated using `conc` and `time` without `c0`
#' @export
pk.calc.aumciv <- function(conc, time, c0 = NA, aumc, auc.type = NULL,
                           lambda.z = NA, clast = NA,
                           start = NULL, end = NULL, time.dose = NULL,
                           route = NULL, duration.dose = NULL,
                           conc.measured = conc, time.measured = time,
                           ..., options = list(), check = TRUE) {
  auxciv_core(
    conc = conc, time = time,
    c0 = c0, auxc = if (missing(aumc)) NULL else aumc,
    auxc_missing = missing(aumc),
    fun_auxc_last = pk.calc.aumc.last,
    fun_auxc = pk.calc.aumc,
    auc.type = auc.type,
    lambda.z = lambda.z,
    clast = clast,
    start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    fun_auxcint_last = pk.calc.aumcint.last,
    fun_auxcint = pk.calc.aumcint,
    ...,
    options = options,
    auxc_name = "aumc",
    check = check,
    mark_lz_unused = !missing(lambda.z),
    call = rlang::caller_env()
  )
}

pknca_concept(pk.calc.aumciv) <- "aumc"

#' @describeIn pk.calc.aucivlast_sparse Sparse AUMClast for IV dosing
#' @export
pk.calc.aumcivlast_sparse <- function(conc, time, subject,
                                      lambda.z = NA,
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
    lambda.z.n.points = lambda.z.n.points,
    moment = TRUE, extrapolate = FALSE, name = "aumcivlast",
    start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    ..., options = options, mark_lz_unused = !missing(lambda.z)
  )
}

#' @describeIn pk.calc.aucivlast_sparse Sparse AUMCall for IV dosing
#' @export
pk.calc.aumcivall_sparse <- function(conc, time, subject,
                                     lambda.z = NA,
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
    lambda.z.n.points = lambda.z.n.points,
    moment = TRUE, extrapolate = FALSE, auc.type = "AUCall",
    name = "aumcivall",
    start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    ..., options = options, mark_lz_unused = !missing(lambda.z)
  )
}

#' @describeIn pk.calc.aucivlast_sparse Sparse AUMCinf,obs for IV dosing
#' @export
pk.calc.aumcivinf.obs_sparse <- function(conc, time, subject, lambda.z,
                                         lambda.z.time.first,
                                         lambda.z.time.last,
                                         lambda.z.n.points,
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
    lambda.z.n.points = lambda.z.n.points,
    moment = TRUE, extrapolate = TRUE, name = "aumcivinf.obs",
    start = start, end = end, time.dose = time.dose,
    route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    ..., options = options
  )
}
# Register all standard AUMC IV versions
add.interval.col(
  name = "aumcivlast",
  FUN = "pk.calc.aumciv",
  FUN_sparse = "pk.calc.aumcivlast_sparse",
  unit_type = "aumc",
  pretty_name = "AUMClast (IV dosing)",
  depends = c("aumclast", "lambda.z"),
  desc = "AUMClast, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(
    aumc = "aumclast", conc = "conc.group", time = "time.group",
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured",
    c0 = NULL, auc.type = I("AUClast"), clast = NULL
  ),
  formalsmap_sparse = list(
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured"
  ),
  selection = list(route = "iv_bolus"),
  # Shares the plain aumclast CDISC code
  pptestcd_cdisc = "AUMCLST",
  pptest_cdisc = "AUMC to Last Nonzero Conc"
)

add.interval.col(
  name = "aumcivlast_se",
  FUN = NA,
  unit_type = "aumc",
  pretty_name = "AUMClast (IV dosing) standard error",
  desc = "SE of AUMClast IV (sparse PK only)",
  depends = "aumcivlast",
  pptestcd_cdisc = "AUMIVLSE",
  pptest_cdisc = "Sparse AUMClast IV standard error",
  formula_note = "With sparse PK, the trapezoidal weights on the moment means (C0 does not change the AUMC with the linear trapezoidal rule)")

add.interval.col(
  name = "aumcivlast_df",
  FUN = NA,
  unit_type = "count",
  pretty_name = "AUMClast (IV dosing) degrees of freedom",
  desc = "DF for AUMClast IV (sparse PK only)",
  depends = "aumcivlast",
  pptestcd_cdisc = "AUMIVLDF",
  pptest_cdisc = "Sparse AUMClast IV degrees of freedom",
  formula = "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$",
  formula_note = "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)")

add.interval.col(
  name = "aumcivall",
  FUN = "pk.calc.aumciv",
  FUN_sparse = "pk.calc.aumcivall_sparse",
  unit_type = "aumc",
  pretty_name = "AUMCall (IV dosing)",
  depends = c("aumcall", "lambda.z"),
  desc = "AUMCall, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(
    aumc = "aumcall", conc = "conc.group", time = "time.group",
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured",
    c0 = NULL, auc.type = I("AUCall"), clast = NULL
  ),
  formalsmap_sparse = list(
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured"
  ),
  selection = list(route = "iv_bolus"),
  pptestcd_cdisc = "AUMCIVA",
  pptest_cdisc = "AUMCall (IV dosing)"
)

add.interval.col(
  name = "aumcivall_se",
  FUN = NA,
  unit_type = "aumc",
  pretty_name = "AUMCall (IV dosing) standard error",
  desc = "SE of AUMCall IV (sparse PK only)",
  depends = "aumcivall",
  pptestcd_cdisc = "AUMIVASE",
  pptest_cdisc = "Sparse AUMCall IV standard error",
  formula_note = "With sparse PK, the trapezoidal weights on the moment means (C0 does not change the AUMC with the linear trapezoidal rule)")

add.interval.col(
  name = "aumcivall_df",
  FUN = NA,
  unit_type = "count",
  pretty_name = "AUMCall (IV dosing) degrees of freedom",
  desc = "DF for AUMCall IV (sparse PK only)",
  depends = "aumcivall",
  pptestcd_cdisc = "AUMIVADF",
  pptest_cdisc = "Sparse AUMCall IV degrees of freedom",
  formula = "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$",
  formula_note = "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)")

add.interval.col(
  name = "aumcivint.last",
  FUN = "pk.calc.aumciv.int",
  unit_type = "aumc",
  pretty_name = "AUMCint,last (IV dosing)",
  depends = c("aumcint.last", "lambda.z"),
  desc = "AUMCint,last, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(
    aumc = "aumcint.last", conc = "conc.group", time = "time.group",
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured",
    lambda.z = "lambda.z"
  ),
  # Selected for IV bolus default tables so infusions keep the plain family
  selection = list(route = "iv_bolus"),
  pptestcd_cdisc = "AUMCIVIL",
  pptest_cdisc = "AUMCint,last (IV dosing)"
)

add.interval.col(
  name = "aumcivint.inf.pred",
  FUN = "pk.calc.aumciv.int",
  unit_type = "aumc",
  pretty_name = "AUMCint,inf,pred (IV dosing)",
  depends = "aumcint.inf.pred",
  desc = "AUMCint,inf,pred, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(aumc = "aumcint.inf.pred", conc = "conc.group", time = "time.group", time.dose = "time.dose.group",
                    route = "route.group",
                    duration.dose = "duration.dose.group",
                    conc.measured = "conc.group.measured",
                    time.measured = "time.group.measured",
                    auc.type = I("AUCinf"), lambda.z = "lambda.z", clast = "clast.pred"),
  # Selected for IV bolus default tables so infusions keep the plain family
  selection = list(route = "iv_bolus"),
  pptestcd_cdisc = "AUMIVIIP",
  pptest_cdisc = "AUMCint,inf,pred (IV dosing)"
)

add.interval.col(
  name = "aumcivint.inf.obs",
  FUN = "pk.calc.aumciv.int",
  unit_type = "aumc",
  pretty_name = "AUMCint,inf,obs (IV dosing)",
  depends = "aumcint.inf.obs",
  desc = "AUMCint,inf,obs, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(aumc = "aumcint.inf.obs", conc = "conc.group", time = "time.group", time.dose = "time.dose.group",
                    route = "route.group",
                    duration.dose = "duration.dose.group",
                    conc.measured = "conc.group.measured",
                    time.measured = "time.group.measured",
                    auc.type = I("AUCinf"), lambda.z = "lambda.z", clast = "clast.obs"),
  # Selected for IV bolus default tables so infusions keep the plain family
  selection = list(route = "iv_bolus"),
  pptestcd_cdisc = "AUMIVIIO",
  pptest_cdisc = "AUMCint,inf,obs (IV dosing)"
)

add.interval.col(
  name = "aumcivint.all",
  FUN = "pk.calc.aumciv.int",
  unit_type = "aumc",
  pretty_name = "AUMCint,all (IV dosing)",
  depends = c("aumcint.all", "lambda.z"),
  desc = "AUMCint,all, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(
    aumc = "aumcint.all", conc = "conc.group", time = "time.group",
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured",
    auc.type = I("AUCall"), lambda.z = "lambda.z"
  ),
  # Selected for IV bolus default tables so infusions keep the plain family
  selection = list(route = "iv_bolus"),
  pptestcd_cdisc = "AUMCIVIA",
  pptest_cdisc = "AUMCint,all (IV dosing)"
)

add.interval.col(
  name = "aumcivinf.obs",
  FUN = "pk.calc.aumciv",
  FUN_sparse = "pk.calc.aumcivinf.obs_sparse",
  unit_type = "aumc",
  pretty_name = "AUMCinf,obs (IV dosing)",
  depends = c("aumcinf.obs", "lambda.z", "clast.obs"),
  desc = "AUMCinf,obs, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(
    aumc = "aumcinf.obs", conc = "conc.group", time = "time.group",
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured",
    c0 = NULL, auc.type = I("AUCinf"), clast = "clast.obs"
  ),
  formalsmap_sparse = list(
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured"
  ),
  selection = list(route = "iv_bolus"),
  # Shares the plain aumcinf.obs CDISC code
  pptestcd_cdisc = "AUMCIFO",
  pptest_cdisc = "AUMC Infinity Obs"
)

add.interval.col(
  name = "aumcivinf.obs_se",
  FUN = NA,
  unit_type = "aumc",
  pretty_name = "AUMCinf,obs (IV dosing) standard error",
  desc = "SE of AUMCinf,obs IV (sparse PK only)",
  depends = "aumcivinf.obs",
  pptestcd_cdisc = "AUMIVISE",
  pptest_cdisc = "Sparse AUMCinf obs IV standard error",
  formula_note = "With sparse PK, the trapezoidal weights on the moment means (C0 does not change the AUMC with the linear trapezoidal rule), plus the extrapolation weight at tlast and the delta-method gradient for lambda.z when the sparse_lambda_z_se option is \"delta\"")

add.interval.col(
  name = "aumcivinf.obs_df",
  FUN = NA,
  unit_type = "count",
  pretty_name = "AUMCinf,obs (IV dosing) degrees of freedom",
  desc = "DF for AUMCinf,obs IV (sparse PK only)",
  depends = "aumcivinf.obs",
  pptestcd_cdisc = "AUMIVIDF",
  pptest_cdisc = "Sparse AUMCinf obs IV degrees of freedom",
  formula = "$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$",
  formula_note = "Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)")

add.interval.col(
  name = "aumcivinf.pred",
  FUN = "pk.calc.aumciv",
  unit_type = "aumc",
  pretty_name = "AUMCinf,pred (IV dosing)",
  depends = c("aumcinf.pred", "lambda.z", "clast.pred"),
  desc = "AUMCinf,pred, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(
    aumc = "aumcinf.pred", conc = "conc.group", time = "time.group",
    time.dose = "time.dose.group", route = "route.group",
    duration.dose = "duration.dose.group",
    conc.measured = "conc.group.measured",
    time.measured = "time.group.measured",
    c0 = NULL, auc.type = I("AUCinf"), clast = "clast.pred"
  ),
  selection = list(route = "iv_bolus"),
  # Shares the plain aumcinf.pred CDISC code
  pptestcd_cdisc = "AUMCIFP",
  pptest_cdisc = "AUMC Infinity Pred"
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
PKNCA.set.summary(
  name = "aucivlast_se",
  description = "estimate and standard error",
  point = business.mean,
  spread = summary_spread_one_se,
  spread_for = "aucivlast"
)
PKNCA.set.summary(
  name = "aucivall_se",
  description = "estimate and standard error",
  point = business.mean,
  spread = summary_spread_one_se,
  spread_for = "aucivall"
)
PKNCA.set.summary(
  name = "aucivinf.obs_se",
  description = "estimate and standard error",
  point = business.mean,
  spread = summary_spread_one_se,
  spread_for = "aucivinf.obs"
)
PKNCA.set.summary(
  name = "aumcivlast_se",
  description = "estimate and standard error",
  point = business.mean,
  spread = summary_spread_one_se,
  spread_for = "aumcivlast"
)
PKNCA.set.summary(
  name = "aumcivall_se",
  description = "estimate and standard error",
  point = business.mean,
  spread = summary_spread_one_se,
  spread_for = "aumcivall"
)
PKNCA.set.summary(
  name = "aumcivinf.obs_se",
  description = "estimate and standard error",
  point = business.mean,
  spread = summary_spread_one_se,
  spread_for = "aumcivinf.obs"
)
PKNCA.set.summary(
  name = c(
    "aucivlast_df", "aucivall_df", "aucivinf.obs_df",
    "aumcivlast_df", "aumcivall_df", "aumcivinf.obs_df"
  ),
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
