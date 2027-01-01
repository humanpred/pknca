#' Calculate AUXC (AUC or AUMC) for IV dosing with C0 back-extrapolation
#'
#' Calculates AUC or AUMC for intravenous dosing, with optional back-extrapolation
#' to C0.
#'
#' @details
#' The AUXC for intravenous (IV) dosing adjusts `auxc` by the difference
#' between `fun_auxc_last` on the profile from `time = 0` with `c0` at
#' `time = 0` and on the same profile without `c0` (the measured concentration
#' at `time = 0`, or `0` when all samples are after `time = 0` and `auxc` is
#' not `NA`).  Segments that `c0` does not change cancel, while integration
#' methods that depend on \eqn{T_{\max}} (such as `"lin-log"`) reflect the
#' profile with `c0` in place.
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
#' @param auxc_name The name of `auxc` in an error message:  the argument as
#'   the calling function names it (`auc` or `aumc`)
#'
#' @return The AUXC calculated using `c0`
#'
#' @family AUC calculations
#' @family AUMC calculations
#' @export
pk.calc.auxciv <- function(conc, time, c0, auxc, fun_auxc_last, fun_auxc,
                           auc.type = NULL, lambda.z = NA, clast = NA,
                           ..., options = list(), check = TRUE,
                           auxc_name = "auxc") {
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
  call <- rlang::caller_env()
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
#' @export
pk.calc.auciv <- function(conc, time, c0, auc, auc.type = NULL,
                          lambda.z = NA, clast = NA, ..., options = list(),
                          check = TRUE) {
  pk.calc.auxciv(
    conc = conc, time = time,
    c0 = c0, auxc = auc,
    fun_auxc_last = pk.calc.auc.last,
    fun_auxc = pk.calc.auc,
    auc.type = auc.type,
    lambda.z = lambda.z,
    clast = clast,
    ...,
    options = options,
    check = check,
    auxc_name = "auc"
  )
}

pknca_concept(pk.calc.auciv) <- "auc"

#' Calculate AUXC (AUC or AUMC) over an interval for IV bolus dosing with C0
#' back-extrapolation
#'
#' @details The interval must start at an IV bolus dose.  The AUXC over the
#'   interval from the AUCint or AUMCint family (`auxc`) estimates the
#'   concentration at the start of the interval from the profile before the
#'   dose (see [pk.calc.auxcint()]), which is the trough rather than the
#'   concentration just after the bolus.  Here, `auxc` is adjusted by the
#'   difference between the interval AUXC of the profile with \eqn{C_0} at
#'   `start` and that of the profile without \eqn{C_0} over `[start, end]`, so
#'   unchanged segments and tails cancel while every segment's integration
#'   method (including \eqn{T_{\max}} for `"lin-log"`) reflects the profile
#'   with \eqn{C_0}.  \eqn{C_0} is calculated with the methods of
#'   [pk.calc.c0()] from the concentrations from the dose time to the end of the
#'   interval or the next dose (with BLQ and missing concentrations
#'   handled as the AUCint handles them).  As for [pk.calc.c0()] and
#'   `aucivlast`, a nonzero concentration measured at the dose time is
#'   \eqn{C_0} when it is above the first concentration after the dose (the
#'   AUXCint then already starts from it and is returned unchanged); at or
#'   below it, it is the trough measured before the dose.  A concentration that
#'   imputation put at the dose time is not a measurement of \eqn{C_0}:  the
#'   concentrations measured before imputation (`conc.measured`) are used.  A
#'   post-bolus sample at a later IV bolus dose (strictly above both the
#'   previous measured sample and that dose's next measured sample in the same
#'   profile, or strictly above the next when there is no previous sample; BLQ
#'   counts as 0 and missing values are skipped regardless of `conc.blq` and
#'   `conc.na`) belongs only to the later dose and is excluded from this
#'   interval's \eqn{C_0} and AUXC; a sample at or below a higher previous
#'   sample (such as from a larger earlier dose) is kept as predose.
#'
#'   An interval that starts at an IV infusion has nothing to back-extrapolate,
#'   so the AUXCint is returned unchanged; an interval that does not start at an
#'   IV dose gives `NA`.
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
  # The error names the argument of the calling function (pk.calc.auciv.int()
  # or pk.calc.aumciv.int())
  call <- rlang::caller_env()
  abort_invalid(
    length(auxc) != 1, auxc_name, "Must be one number (or NA)",
    class = "pknca_error_auxc_invalid", call = call
  )
  if (identical(auc.type, "AUCinf") && is.null(fun_auxcint)) {
    rlang::abort(
      "`fun_auxcint` (pk.calc.aucint() or pk.calc.aumcint()) must be given when `auc.type` is \"AUCinf\"",
      class = "pknca_error_auxciv_int_fun_missing"
    )
  }
  if (is.na(auxc)) {
    return(auxciv_int_na("AUCint is not calculated", auc.type))
  }
  if (length(time.dose) == 0 || all(is.na(time.dose))) {
    return(auxciv_int_na("dose time is missing", auc.type))
  }
  if (is.null(route)) route <- "extravascular"
  if (is.null(duration.dose)) duration.dose <- 0
  blq_iv_bolus_times(time.dose, route, duration.dose)
  if (is.null(attr(options, "pknca_post_bolus_times", exact = TRUE))) {
    bounds <- c(start, end)
    time.dose <- snap_time(time.dose, bounds)
    targets <- c(bounds, time.dose)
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
  if (length(route) == 1L) route <- rep(route, length(time.dose))
  if (length(duration.dose) == 1L) {
    duration.dose <- rep(duration.dose, length(time.dose))
  }
  dose_at_start <-
    !is.na(time.dose) & time.dose == start & route %in% "intravascular"
  if (any(dose_at_start & is.na(duration.dose))) {
    return(auxciv_int_na("dose duration is missing", auc.type))
  }
  if (any(dose_at_start & !(duration.dose %in% 0))) {
    # An infusion starts from the concentration before it, which the AUCint
    # already uses, so there is nothing to back-extrapolate.
    return(auxciv_int_unchanged(
      auxc, auc.type, fun_auxcint, conc, time, start, end,
      time.dose, route, duration.dose, lambda.z, clast, options, check = TRUE
    ))
  }
  if (!any(dose_at_start)) {
    return(auxciv_int_na(
      "The interval does not start at an IV bolus dose", auc.type
    ))
  }
  win <- auxcint_clean_window(
    conc = conc, time = time, interval = c(start, end),
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    options = options, check = TRUE, dose_aware = TRUE
  )
  data <- if (win$no_data_before_dose) {
    clean_conc_blq_df(numeric(0), numeric(0))
  } else {
    win$data
  }
  post_bolus_times <-
    if (win$no_data_before_dose) numeric(0) else win$post_bolus_times
  next_dose <- min(c(time.dose[!is.na(time.dose) & time.dose > start], Inf))
  c0_end <- min(end, next_dose)
  next_dose_is_post_bolus <-
    is.finite(next_dose) && next_dose %in% post_bolus_times
  mask_after <-
    data$time > start &
    data$time <= c0_end &
    !(next_dose_is_post_bolus & data$time == next_dose)
  if (!any(mask_after)) {
    return(auxciv_int_na(
      "No concentration after the IV bolus dose in the interval", auc.type
    ))
  }
  # C0 comes from unimputed concentrations (see design/iv-auc-basis.md).
  mask_c0 <-
    (time.measured >= start &
      time.measured <= c0_end &
      !(next_dose_is_post_bolus & time.measured == next_dose)) %in% TRUE
  c0 <- pk.calc.c0(
    conc = conc.measured[mask_c0], time = time.measured[mask_c0],
    time.dose = start, check = FALSE, options = options
  )
  if (is.na(c0)) {
    return(auxciv_int_na("c0 is not calculated", auc.type))
  }
  abort_invalid(
    (is.character(auxc) || (is.list(auxc) && !is.data.frame(auxc))) &&
      !all(is.na(auxc)),
    auxc_name, "Must be one number (or NA)",
    class = "pknca_error_auxc_invalid", call = call
  )
  conc_at_start <- data$conc[data$time == start]
  if (length(conc_at_start) == 1L && isTRUE(c0 == conc_at_start)) {
    # The AUXCint already starts from C0.
    return(auxciv_int_unchanged(
      auxc, auc.type, fun_auxcint, data$conc, data$time, start, end,
      win$time.dose, win$route, win$duration.dose, lambda.z, clast,
      options, check = FALSE
    ))
  }
  # Adjust `auxc` by the difference between the interval AUXC with C0 at
  # `start` and that without C0 over `[start, end]`, so unchanged segments and
  # tails cancel while Tmax-dependent methods (such as lin-log) reflect the C0
  # profile.  Metadata comes from the calculation with C0.
  mask_gt <- data$time > start
  doses_c0 <- auxcint_slice_dose_args(
    win$time.dose, win$route, win$duration.dose, win$time.dose >= start
  )
  common_args <- list(
    start = start, end = end, options = options, check = FALSE
  )
  if (!is.null(fun_auxcint)) {
    c0_fun <- fun_auxcint
    common_args$auc.type <- auc.type
    if (identical(auc.type, "AUCinf")) {
      common_args$lambda.z <- lambda.z
      if (!(length(clast) == 1L && is.na(clast))) common_args$clast <- clast
    }
  } else {
    c0_fun <- fun_auxcint_last
  }
  c0_args <- c(
    list(
      conc = c(c0, data$conc[mask_gt]), time = c(start, data$time[mask_gt]),
      time.dose = doses_c0$time.dose, route = doses_c0$route,
      duration.dose = doses_c0$duration.dose
    ),
    common_args
  )
  orig_args <- c(
    list(
      conc = data$conc, time = data$time,
      time.dose = win$time.dose, route = win$route,
      duration.dose = win$duration.dose
    ),
    common_args
  )
  res_c0 <- auxciv_int_call(c0_fun, c0_args)
  if (is.na(res_c0)) {
    return(auxciv_int_na_result(res_c0, auc.type))
  }
  res_orig <- auxciv_int_call(c0_fun, orig_args)
  if (is.na(res_orig)) {
    return(auxciv_int_na_result(res_orig, auc.type))
  }
  value <- as.numeric(auxc) + as.numeric(res_c0) - as.numeric(res_orig)
  attr(value, "exclude") <- attr(auxc, "exclude", exact = TRUE)
  res_method <- attr(res_c0, "method", exact = TRUE)
  if (identical(auc.type, "AUCinf")) {
    auxciv_int_result(
      value, auc.type = auc.type,
      halflife_enters = auxcint_piece_used_hl(res_c0),
      method = res_method
    )
  } else {
    if (!is.null(attr(auxc, "method", exact = TRUE))) {
      attr(value, "method") <- res_method
    }
    value
  }
}

auxciv_int_call <- function(fun, args) {
  withCallingHandlers(
    do.call(fun, args),
    pknca_warning_interp_extrap_conc_dose = rlang::cnd_muffle
  )
}

auxciv_int_na <- function(exclude, auc.type) {
  auxciv_int_result(structure(NA_real_, exclude = exclude), auc.type)
}

# Forward an NA result from pk.calc.auxcint() with its half-life and method
# metadata.
auxciv_int_na_result <- function(res, auc.type) {
  auxciv_int_result(
    res,
    auc.type = auc.type,
    halflife_enters = isTRUE(attr(res, "exclude_fallback", exact = TRUE)),
    method = attr(res, "method", exact = TRUE)
  )
}

# Return `auxc` unchanged (infusion or C0 == conc at `start`), reading AUCinf
# method and lambda.z use from `auxc`'s method attribute or one calculation.
auxciv_int_unchanged <- function(auxc, auc.type, fun_auxcint, conc, time,
                                 start, end, time.dose, route, duration.dose,
                                 lambda.z, clast, options, check) {
  if (!identical(auc.type, "AUCinf")) return(auxc)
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
    halflife_enters = hl_tag %in% method, method = method
  )
}

# Attach exclusion-skip and method metadata to a pk.calc.auxciv.int() result.
auxciv_int_result <- function(value, auc.type, halflife_enters = FALSE,
                              method = NULL) {
  if (identical(auc.type, "AUCinf") && !halflife_enters) {
    attr(value, "exclude_unused_args") <- c("lambda.z", "clast")
  }
  if (identical(auc.type, "AUCinf") && !is.null(method)) {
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

#' @describeIn pk.calc.auxciv.int Calculate AUC over an interval for IV bolus
#'   dosing with C0 back-extrapolation
#' @param auc The AUC over the interval from the AUCint family
#' @export
pk.calc.auciv.int <- function(conc, time, start, end, time.dose, route = "extravascular",
                              duration.dose = 0,
                              conc.measured = conc, time.measured = time,
                              auc, options = list(), auc.type = "AUClast", lambda.z = NA, clast = NA) {
  pk.calc.auxciv.int(
    conc = conc, time = time, start = start, end = end,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    auxc = auc, fun_auxcint_last = pk.calc.aucint.last, options = options,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast, fun_auxcint = pk.calc.aucint,
    auxc_name = "auc"
  )
}

pknca_concept(pk.calc.auciv.int) <- "auc"

#' @describeIn pk.calc.auxciv.int Calculate AUMC over an interval for IV bolus
#'   dosing with C0 back-extrapolation
#' @param aumc The AUMC over the interval from the AUMCint family
#' @export
pk.calc.aumciv.int <- function(conc, time, start, end, time.dose, route = "extravascular",
                               duration.dose = 0,
                               conc.measured = conc, time.measured = time,
                               aumc, options = list(), auc.type = "AUClast", lambda.z = NA, clast = NA) {
  pk.calc.auxciv.int(
    conc = conc, time = time, start = start, end = end,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    conc.measured = conc.measured, time.measured = time.measured,
    auxc = aumc, fun_auxcint_last = pk.calc.aumcint.last, options = options,
    auc.type = auc.type, lambda.z = lambda.z, clast = clast, fun_auxcint = pk.calc.aumcint,
    auxc_name = "aumc"
  )
}

pknca_concept(pk.calc.aumciv.int) <- "aumc"

#' Sparse AUC and AUMC for IV bolus dosing with C0 back-extrapolation
#'
#' These are the `FUN_sparse` of `aucivlast`, `aucivall`, `aucivinf.obs`,
#' `aumcivlast`, `aumcivall`, and `aumcivinf.obs`:  with sparse PK and no
#' concentration at time 0, \eqn{C_0} is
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
#'
#' @inheritParams pk.calc.aucinf.obs_sparse
#' @returns A data.frame with the point estimate, its standard error, and the
#'   degrees of freedom, named for the parameter (for example, `aucivlast`,
#'   `aucivlast_se`, and `aucivlast_df`)
#' @details The sparse variance theory is defined for the linear trapezoidal
#'   rule only, so these use the linear trapezoidal rule on the BLQ-cleaned
#'   mean profile and ignore the `auc.method` option; [pk.nca()] says so when
#'   the option is set to anything else.
#' @family Sparse Methods
#' @export
pk.calc.aucivlast_sparse <- function(conc, time, subject, ..., options = list()) {
  # Checked here: `...` would otherwise match the `lambda.z*` formals of
  # sparse_auxc_result() and be accepted silently
  sparse_check_dots(...)
  sparse_auxc_result(
    conc = conc, time = time, subject = subject, moment = FALSE, extrapolate = FALSE,
    iv_bolus = TRUE, name = "aucivlast", ..., options = options
  )
}

#' @describeIn pk.calc.aucivlast_sparse Sparse AUCall for IV bolus dosing
#' @export
pk.calc.aucivall_sparse <- function(conc, time, subject, ..., options = list()) {
  # Checked here: `...` would otherwise match the `lambda.z*` formals of
  # sparse_auxc_result() and be accepted silently
  sparse_check_dots(...)
  sparse_auxc_result(
    conc = conc, time = time, subject = subject, moment = FALSE, extrapolate = FALSE,
    auc.type = "AUCall", iv_bolus = TRUE, name = "aucivall",
    ..., options = options
  )
}

#' @describeIn pk.calc.aucivlast_sparse Sparse AUCinf,obs for IV bolus dosing
#' @export
pk.calc.aucivinf.obs_sparse <- function(conc, time, subject, lambda.z,
                                        lambda.z.time.first, lambda.z.time.last,
                                        lambda.z.n.points, ..., options = list()) {
  sparse_auxc_result(
    conc = conc, time = time, subject = subject, lambda.z = lambda.z,
    lambda.z.time.first = lambda.z.time.first, lambda.z.time.last = lambda.z.time.last,
    lambda.z.n.points = lambda.z.n.points, moment = FALSE, extrapolate = TRUE,
    iv_bolus = TRUE, name = "aucivinf.obs", ..., options = options
  )
}


add.interval.col(
  name = "aucivlast",
  FUN = "pk.calc.auciv",
  FUN_sparse = "pk.calc.aucivlast_sparse",
  unit_type = "auc",
  pretty_name = "AUClast (IV dosing)",
  depends = c("auclast", "c0"),
  desc = "AUClast, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(auc="auclast", auc.type=I("AUClast"), lambda.z=NULL, clast=NULL),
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
  depends = c("aucall", "c0"),
  desc = "AUCall, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(auc="aucall", auc.type=I("AUCall"), lambda.z=NULL, clast=NULL),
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
  depends = "aucint.last",
  desc = "AUCint,last, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(auc = "aucint.last", conc = "conc.group", time = "time.group", time.dose = "time.dose.group",
                    route = "route.group",
                    duration.dose = "duration.dose.group",
                    conc.measured = "conc.group.measured",
                    time.measured = "time.group.measured"),
  # The bolus at the start of the interval makes this IV bolus only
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
  depends = "aucint.all",
  desc = "AUCint,all, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(auc = "aucint.all", conc = "conc.group", time = "time.group", time.dose = "time.dose.group",
                    route = "route.group",
                    duration.dose = "duration.dose.group",
                    conc.measured = "conc.group.measured",
                    time.measured = "time.group.measured",
                    auc.type = I("AUCall")),
  # The bolus at the start of the interval makes this IV bolus only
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
  # The bolus at the start of the interval makes this IV bolus only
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
  # The bolus at the start of the interval makes this IV bolus only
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
  depends = c("aucinf.obs", "c0", "lambda.z", "clast.obs"),
  desc = "AUCinf,obs, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(auc="aucinf.obs", auc.type=I("AUCinf"), clast="clast.obs"),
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
  depends = c("aucinf.pred", "c0", "lambda.z", "clast.pred"),
  desc = "AUCinf,pred, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(auc="aucinf.pred", auc.type=I("AUCinf"), clast="clast.pred"),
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
pk.calc.aumciv <- function(conc, time, c0, aumc, auc.type = NULL,
                           lambda.z = NA, clast = NA, ..., options = list(),
                           check = TRUE) {
  pk.calc.auxciv(
    conc = conc, time = time,
    c0 = c0, auxc = aumc,
    fun_auxc_last = pk.calc.aumc.last,
    fun_auxc = pk.calc.aumc,
    auc.type = auc.type,
    lambda.z = lambda.z,
    clast = clast,
    ...,
    options = options,
    auxc_name = "aumc",
    check = check
  )
}

pknca_concept(pk.calc.aumciv) <- "aumc"

#' @describeIn pk.calc.aucivlast_sparse Sparse AUMClast for IV bolus dosing
#' @export
pk.calc.aumcivlast_sparse <- function(conc, time, subject, ..., options = list()) {
  # Checked here: `...` would otherwise match the `lambda.z*` formals of
  # sparse_auxc_result() and be accepted silently
  sparse_check_dots(...)
  sparse_auxc_result(
    conc = conc, time = time, subject = subject, moment = TRUE, extrapolate = FALSE,
    iv_bolus = TRUE, name = "aumcivlast", ..., options = options
  )
}

#' @describeIn pk.calc.aucivlast_sparse Sparse AUMCall for IV bolus dosing
#' @export
pk.calc.aumcivall_sparse <- function(conc, time, subject, ..., options = list()) {
  # Checked here: `...` would otherwise match the `lambda.z*` formals of
  # sparse_auxc_result() and be accepted silently
  sparse_check_dots(...)
  sparse_auxc_result(
    conc = conc, time = time, subject = subject, moment = TRUE, extrapolate = FALSE,
    auc.type = "AUCall", iv_bolus = TRUE, name = "aumcivall",
    ..., options = options
  )
}

#' @describeIn pk.calc.aucivlast_sparse Sparse AUMCinf,obs for IV bolus dosing
#' @export
pk.calc.aumcivinf.obs_sparse <- function(conc, time, subject, lambda.z,
                                         lambda.z.time.first, lambda.z.time.last,
                                         lambda.z.n.points, ..., options = list()) {
  sparse_auxc_result(
    conc = conc, time = time, subject = subject, lambda.z = lambda.z,
    lambda.z.time.first = lambda.z.time.first, lambda.z.time.last = lambda.z.time.last,
    lambda.z.n.points = lambda.z.n.points, moment = TRUE, extrapolate = TRUE,
    iv_bolus = TRUE, name = "aumcivinf.obs", ..., options = options
  )
}
# Register all standard AUMC IV versions
add.interval.col(
  name = "aumcivlast",
  FUN = "pk.calc.aumciv",
  FUN_sparse = "pk.calc.aumcivlast_sparse",
  unit_type = "aumc",
  pretty_name = "AUMClast (IV dosing)",
  depends = c("aumclast", "c0"),
  desc = "AUMClast, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(aumc = "aumclast", auc.type = I("AUClast"), lambda.z = NULL, clast = NULL),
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
  depends = c("aumcall", "c0"),
  desc = "AUMCall, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(aumc = "aumcall", auc.type = I("AUCall"), lambda.z = NULL, clast = NULL),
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
  depends = "aumcint.last",
  desc = "AUMCint,last, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(aumc = "aumcint.last", conc = "conc.group", time = "time.group", time.dose = "time.dose.group",
                    route = "route.group",
                    duration.dose = "duration.dose.group",
                    conc.measured = "conc.group.measured",
                    time.measured = "time.group.measured"),
  # The bolus at the start of the interval makes this IV bolus only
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
  # The bolus at the start of the interval makes this IV bolus only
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
  # The bolus at the start of the interval makes this IV bolus only
  selection = list(route = "iv_bolus"),
  pptestcd_cdisc = "AUMIVIIO",
  pptest_cdisc = "AUMCint,inf,obs (IV dosing)"
)

add.interval.col(
  name = "aumcivint.all",
  FUN = "pk.calc.aumciv.int",
  unit_type = "aumc",
  pretty_name = "AUMCint,all (IV dosing)",
  depends = "aumcint.all",
  desc = "AUMCint,all, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(aumc = "aumcint.all", conc = "conc.group", time = "time.group", time.dose = "time.dose.group",
                    route = "route.group",
                    duration.dose = "duration.dose.group",
                    conc.measured = "conc.group.measured",
                    time.measured = "time.group.measured",
                    auc.type = I("AUCall")),
  # The bolus at the start of the interval makes this IV bolus only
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
  depends = c("aumcinf.obs", "c0", "lambda.z", "clast.obs"),
  desc = "AUMCinf,obs, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(aumc = "aumcinf.obs", auc.type = I("AUCinf"), clast = "clast.obs"),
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
  depends = c("aumcinf.pred", "c0", "lambda.z", "clast.pred"),
  desc = "AUMCinf,pred, IV back-extrap C0",
  sparse = FALSE,
  formalsmap = list(aumc = "aumcinf.pred", auc.type = I("AUCinf"), clast = "clast.pred"),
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
