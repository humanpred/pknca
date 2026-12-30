#' Calculate AUXC (AUC or AUMC) over an interval with interpolation/extrapolation
#'
#' Calculates AUC or AUMC over a given interval, optionally interpolating or
#' extrapolating concentrations.
#'
#' @details
#' # Doses bound the profile
#'
#' When dose times are given, the concentrations used to extrapolate the
#' profile being integrated, if extrapolation is required, end at the first
#' dose at or after `end`:  a concentration measured after that dose is
#' affected by the dose and is neither integrated nor used for
#' interpolation/extrapolation into this interval.  Concentrations from before
#' the interval are used to estimate the concentration at `start`, and that
#' estimate does not interpolate across a dose either (see
#' [interp.extrap.conc.dose()]).
#'
#' Only `start` and `end` are estimated.  A dose within the interval is
#' integrated across using the concentrations measured on either side of it,
#' because the interval asks for the profiles on both sides of that dose to be
#' integrated together.  A sample measured at an IV bolus dose time that is
#' strictly above the next cleaned sample belongs only to that bolus:  an
#' interval ending at or before the bolus excludes it (so `AUCall` and `AUCinf`
#' extrapolate from the earlier dose's last sample), and when the bolus falls
#' inside the interval the segment ending at that sample contributes zero area.
#'
#' # The region after Tlast
#'
#' The region of the interval after the last measurable concentration is handled
#' the same way as the matching AUC parameter:
#'
#' \describe{
#'   \item{`AUClast`}{contributes zero.}
#'   \item{`AUCall`}{contributes the triangle from `clast` to the first
#'     below-the-limit-of-quantification measurement and zero after that.}
#'   \item{`AUCinf`}{is extrapolated with `lambda.z` (in other words, with the
#'     half-life), always using the logarithmic trapezoidal rule to align with
#'     the exponential decay that the half-life describes.  When `lambda.z` is
#'     not estimable and the interval is finite, `AUCall` is used instead.}
#' }
#'
#' When the interval ends at or before Tlast, no extrapolation happens and
#' `lambda.z` is not used at all, with one exception:  a concentration at `start`
#' that is estimated from the profile before a dose (the trough before the dose
#' that starts the interval, when it was not measured) is past the Tlast of that
#' profile, so `AUCinf` extrapolates it with `lambda.z` wherever the interval
#' ends.  The extrapolation that was used is reported in the method (`PPANMETH`)
#' column.
#'
#' # Finite interval end in interval specifications
#'
#' In an interval specification checked by [assert_intervals()] (via
#' [PKNCAdata()], [set_intervals()], or [pk.nca()]), interval AUC and AUMC
#' parameters (`aucint.*`, `aumcint.*`, `aucivint.*`, `aumcivint.*`) and
#' parameters derived from them cannot be requested on a row whose `end` is
#' `Inf` (`pknca_error_aucint_infinite_end`).  Use the matching non-interval
#' parameter (`auclast`, `aucall`, `aucinf.obs`, `aucinf.pred`, `auciv*`, and
#' so on) for an infinite interval, or give the interval a finite `end`.
#'
#' # The time origin of the AUMC
#'
#' The AUMC is weighted by the time since `start`, which is what `aumclast`
#' gives for the interval's own data in [pk.nca()] (where times are relative to
#' the start of the interval).  The AUC does not depend on the time origin.
#' [pk.calc.aumc()] weights by the times as given, so with an `interval` that
#' does not start at time 0 it differs from the AUMC over the same interval
#' here.
#'
#' @inheritParams pk.calc.auxc
#' @inheritParams assert_intervaltime_single
#' @inheritParams assert_lambdaz
#' @param clast,clast.obs,clast.pred The last concentration above the limit of
#'   quantification; this is used for AUCinf calculations. If provided as
#'   `clast.obs` (observed clast value, default), AUCinf is AUCinf,obs. If
#'   provided as `clast.pred`, AUCinf is AUCinf,pred.  If `clast` is not given,
#'   it is the observed Clast of the concentrations before the next dose after
#'   the interval, after `conc.blq` and `conc.na` are applied.
#' @param time.dose,route,duration.dose The time of doses, route of
#'   administration, and duration of dose used with interpolation and
#'   extrapolation of concentration data (see [interp.extrap.conc.dose()]).
#'   If `time.dose` is `NULL` or if every `time.dose` is `NA` (an analysis
#'   with no dosing data), [interp.extrap.conc()] is used instead and the
#'   calculation is not dose-aware.  If only some `time.dose` values are `NA`,
#'   the result is `NA` because that dose cannot be placed on the timeline.
#'   A `NULL` `route` or `duration.dose` gives the default (`"extravascular"`,
#'   `0`).
#' @param .clast_name The name of `clast` in an error message:  the argument
#'   as the calling function names it (such as `clast.obs`)
#' @param fun_linear,fun_log,fun_inf Integration functions for linear,
#'   logarithmic, and infinite extrapolation methods.
#' @param ... Additional arguments passed to `pk.calc.auxc` and
#'   `interp.extrap.conc`
#'
#' @return The AUXC for an interval of time as a number
#'
#' @family AUC calculations
#' @family AUMC calculations
#' @seealso [PKNCA.options()], [interp.extrap.conc.dose()]
#' @export
pk.calc.auxcint <- function(conc, time,
                            interval=NULL, start=NULL, end=NULL,
                            clast,
                            lambda.z=NA,
                            time.dose=NULL,
                            route="extravascular",
                            duration.dose=0,
                            auc.type=c("AUClast", "AUCinf", "AUCall"),
                            options=list(),
                            method=NULL,
                            conc.blq=NULL,
                            conc.na=NULL,
                            check=TRUE,
                            fun_linear,
                            fun_log,
                            fun_inf,
                            ...,
                            .clast_name = "clast") {
  # Check inputs
  auc.type <- match.arg(auc.type)
  method <- PKNCA.choose.option(name="auc.method", value=method, options=options)
  if (is.null(route)) {
    route <- "extravascular"
  }
  if (is.null(duration.dose)) {
    duration.dose <- 0
  }
  dose_aware <- !is.null(time.dose) && !all(is.na(time.dose))
  if (!dose_aware) {
    # No dose time is known at all, which is what an analysis without dosing
    # data gives, so the calculation simply is not dose-aware.
    time.dose <- NULL
  } else if (anyNA(time.dose)) {
    # Dose-aware interpolation cannot place a dose at an unknown time, and the
    # unknown time must not become a point to interpolate to.
    rlang::warn("time.dose is NA", class = "pknca_warning_timedose_na")
    return(structure(NA_real_, exclude = "dose time is missing"))
  }
  if (check) {
    assert_conc_time(conc, time)
  }
  interval <- assert_intervaltime_single(interval = interval, start = start, end = end)
  # The errors name the argument of the calling function (pk.calc.aucint() and
  # the others), which has the same name; lambda.z is checked where it is used
  call <- rlang::caller_env()
  if (dose_aware) {
    # A concentration measured after the dose that follows the interval is
    # affected by that dose, so it is neither integrated nor interpolated or
    # extrapolated into this interval (#508).  Dropping it here is also what
    # makes Tlast the Tlast of the profile being integrated, which is what says
    # whether the interval reaches past it.
    #
    # The dose that starts the interval is not a bound in the same way:  the
    # concentration at the start of the interval is estimated from the profile
    # before it, which interp.extrap.conc.dose() does without interpolating
    # across the dose.  A concentration measured at the same time as a dose is
    # taken to be measured before it unless it is a post-bolus sample strictly
    # above the next cleaned sample, matching interp.extrap.conc.dose().
    dose_after <- time.dose[time.dose >= interval[2]]
    window_end <- if (length(dose_after) > 0) min(dose_after) else Inf
    if (!any(time <= window_end)) {
      return(structure(
        NA_real_,
        exclude = "no concentration data before the dose after the interval"
      ))
    }
  } else if (length(conc) == 0) {
    return(structure(
      NA_real_,
      exclude = "no concentration data before the dose after the interval"
    ))
  }
  if (check) {
    cleaned <-
      clean_conc_blq_by_profile(
        conc = conc,
        time = time,
        time.dose = time.dose,
        route = route,
        duration.dose = duration.dose,
        conc.blq = conc.blq,
        conc.na = conc.na,
        options = options,
        return_post_bolus = dose_aware
      )
    if (dose_aware) {
      data <- cleaned$data
      post_bolus <- cleaned$post_bolus
    } else {
      data <- cleaned
      post_bolus <- logical(nrow(data))
    }
  } else {
    data <- data.frame(conc, time)
    post_bolus <-
      if (dose_aware) {
        post_bolus_sample_mask(
          conc = data$conc,
          time = data$time,
          time.dose = time.dose,
          route = route,
          duration.dose = duration.dose
        )
      } else {
        logical(nrow(data))
      }
  }
  dropped_post_bolus_conc <- numeric(0)
  if (dose_aware) {
    had_data <- nrow(data) > 0L
    mask_post_bolus_end <- data$time == window_end & post_bolus
    dropped_post_bolus_conc <- data$conc[mask_post_bolus_end]
    mask_window <-
      data$time < window_end | (data$time == window_end & !post_bolus)
    data <- data[mask_window, , drop = FALSE]
    post_bolus <- post_bolus[mask_window]
    if (had_data && nrow(data) == 0L) {
      return(structure(
        NA_real_,
        exclude = "no concentration data before the dose after the interval"
      ))
    }
    mask_dose <- time.dose <= window_end
    if (length(route) == length(time.dose)) {
      route <- route[mask_dose]
    }
    if (length(duration.dose) == length(time.dose)) {
      duration.dose <- duration.dose[mask_dose]
    }
    time.dose <- time.dose[mask_dose]
  }
  if (nrow(data) == 0 || all(is.na(data$conc))) {
    return(structure(NA_real_, exclude = "No data for AUC calculation"))
  }
  if (missing(clast)) {
    # Clast is that of the concentrations Tlast is found from, after conc.blq
    # and conc.na are applied
    clast <- pk.calc.clast.obs(conc = data$conc, time = data$time, check = FALSE)
  }
  if (all(data$conc %in% 0)) {
    return(structure(0, exclude = "DO NOT EXCLUDE"))
  }
  tlast <- pk.calc.tlast(conc = data$conc, time = data$time, check = FALSE)
  # Does the interval reach past the last measurable concentration?  That region
  # is the only one where the type of extrapolation, and with it lambda.z, can
  # matter.
  extrapolates <- is.infinite(interval[2]) || interval[2] > tlast
  auc_type_calc <- auc.type
  # Whether the half-life extrapolated the region after Tlast, and whether it
  # extrapolated the concentration at `start` (see below)
  lambda_z_used <- FALSE
  lambda_z_used_start <- FALSE
  if (auc.type %in% "AUCinf") {
    if (!extrapolates) {
      # The interval is interpolated throughout, so the half-life never enters
      # the result and neither does an exclusion of it (#270).  AUClast and
      # AUCinf integrate identically when nothing after tlast is in the
      # interval.  The concentration at `start` is the exception, handled
      # where it is estimated below.
      auc_type_calc <- "AUClast"
    } else if (is.na(abort_invalid_aucint_lambdaz(lambda.z, call))) {
      if (is.infinite(interval[2])) {
        # Without a half-life there is no finite tail to fall back to
        return(structure(NA_real_, exclude = "the half-life is NA"))
      }
      # With no estimable half-life, the tail of the interval is the AUCall
      # triangle instead (#508)
      auc_type_calc <- "AUCall"
    } else {
      lambda_z_used <- TRUE
    }
  }
  if (auc_type_calc %in% "AUCinf") {
    # After tlast the half-life describes the profile, so the measurements there
    # (all below the limit of quantification) are replaced by the extrapolated
    # concentrations, the same way pk.calc.auxc() ignores everything after tlast
    # for AUCinf.
    mask_tlast <- data$time <= tlast
    data <- data[mask_tlast, , drop = FALSE]
    post_bolus <- post_bolus[mask_tlast]
  } else if (auc_type_calc %in% "AUCall" && tlast >= max(data$time)) {
    # AUCall draws its triangle from clast to the first measurement below the
    # limit of quantification.  With nothing measured after tlast there is no
    # triangle to draw and AUCall is AUClast, so the concentration estimated at
    # the end of the interval must not become the point it is drawn to.
    auc_type_calc <- "AUClast"
  }
  # Only the ends of the interval are estimated.  A dose within the interval is
  # integrated across with the concentrations measured on either side of it:
  # the interval asks for the profiles on both sides of that dose to be
  # integrated together, and estimating a concentration at the dose would put a
  # value that was never measured in the middle of the interval.
  missing_times <-
    if (is.infinite(interval[2])) {
      setdiff(interval[1], data$time)
    } else {
      setdiff(interval, data$time)
    }
  # Handle the potential double-calculation (before/after tlast) with AUCinf/AUMCinf
  conc_clast <- NULL
  time_clast <- NULL
  if (auc_type_calc %in% "AUCinf") {
    clast_obs <- pk.calc.clast.obs(conc=data$conc, time=data$time, check=FALSE)
    # `clast` is checked here, where it is first used
    abort_invalid(
      length(clast) != 1 || is.character(clast) || is.list(clast), .clast_name, "Must be one number (or NA)",
      class = "pknca_error_clast_invalid", call = call
    )
    if (
      identical(.clast_name, "clast.obs") &&
        length(dropped_post_bolus_conc) > 0L &&
        !is.na(clast) &&
        clast %in% dropped_post_bolus_conc
    ) {
      # An interval-level clast.obs from pk.nca() can come from the excluded
      # post-bolus sample at the interval end; extrapolate from the earlier
      # dose's own observed Clast instead.
      clast <- clast_obs
    }
    all_times <- c(data$time, missing_times)
    time_after_tlast <- all_times[all_times > tlast & all_times <= interval[2]]
    if (is.na(clast)) {
      rlang::abort("Please report a bug. clast is NA and the half-life is not NA", class = "pknca_error_internal_clast_na")  # nocov
    } else if (clast != clast_obs && length(time_after_tlast) > 0) {
      # If using clast.pred, the integration is done twice at tlast: once with
      # clast.obs to end the observed data and once with clast.pred to start the
      # extrapolation.  That duplicate only changes the result when a later
      # point in the interval is integrated to from clast.pred.  Extrapolation
      # past the end of the interval is analytic from clast and tlast, so a
      # trailing duplicate would only add a zero-width interval that makes tlast
      # ambiguous in choose_interval_method().
      conc_clast <- clast
      time_clast <- tlast
    }
  }
  extrap_times <- numeric()
  if (length(missing_times) > 0) {
    if (!dose_aware) {
      missing_conc <-
        interp.extrap.conc(
          conc = data$conc, time = data$time,
          time.out = missing_times,
          method = method,
          auc.type = auc_type_calc,
          clast = clast,
          lambda.z = lambda.z,
          options = options,
          # The data are already cleaned as the caller asked
          check = FALSE,
          ...
        )
    } else {
      missing_conc <-
        interp.extrap.conc.dose(
          conc = data$conc, time = data$time,
          time.out = missing_times,
          method = method,
          auc.type = auc_type_calc,
          clast = clast, lambda.z = lambda.z,
          options = options,
          check = FALSE,
          # arguments specific to interp.extrap.conc.dose
          time.dose = time.dose,
          route.dose = route,
          duration.dose = duration.dose,
          out.after = FALSE,
          ...
        )
      mask_start <- missing_times == interval[1]
      if (auc.type %in% "AUCinf" && !extrapolates && any(mask_start) &&
          !is.na(abort_invalid_aucint_lambdaz(lambda.z, call))) {
        # The concentration at `start` may be extrapolated from the profile
        # before a dose (the trough before the dose that starts the interval).
        # That is past the Tlast of that profile, so it is extrapolated with the
        # half-life as it is when the interval ends after Tlast; otherwise the
        # start concentration would depend on where the interval ends.  The
        # AUClast estimate above gave any warnings for this time already.
        conc_start <-
          suppressWarnings(
            interp.extrap.conc.dose(
              conc = data$conc, time = data$time,
              time.out = interval[1],
              method = method,
              auc.type = "AUCinf",
              clast = clast, lambda.z = lambda.z,
              options = options,
              check = FALSE,
              time.dose = time.dose,
              route.dose = route,
              duration.dose = duration.dose,
              out.after = FALSE,
              ...
            )
          )
        if (!identical(as.numeric(conc_start), as.numeric(missing_conc[mask_start]))) {
          missing_conc[mask_start] <- conc_start
          lambda_z_used_start <- TRUE
        }
      }
    }
    new_data <- data.frame(conc=c(data$conc, conc_clast, missing_conc),
                           time=c(data$time, time_clast, missing_times))
    extrap_times <- missing_times[missing_times > tlast]
    new_data <- new_data[new_data$time >= interval[1] &
                           new_data$time <= interval[2],]
    new_data <- new_data[order(new_data$time),]
    conc_interp <- new_data$conc
    time_interp <- new_data$time
    if (any(mask_na_conc <- is.na(conc_interp))) {
      missing_times <- time_interp[mask_na_conc]
      warning_message <-
        if (any(is.na(lambda.z))) {
          paste("Some interpolated/extrapolated concentration values are missing",
                "(may be due to interpolating or extrapolating over a dose with lambda.z=NA).",
                "Time points with missing data are: ",
                paste(missing_times, collapse=", "))
        } else {
          paste("Some interpolated/extrapolated concentration values are missing",
                "Time points with missing data are: ",
                paste(missing_times, collapse=", "))
        }
      rlang::warn(warning_message, class = "pknca_warning_missing_interpolated_concentrations")
      return(NA_real_)
    }
  } else {
    mask_time <- data$time >= interval[1] & data$time <= interval[2]
    conc_interp <- data$conc[mask_time]
    time_interp <- data$time[mask_time]
  }

  tlast_integrate <-
    if (lambda_z_used) {
      # The extrapolated concentrations are the half-life's description of the
      # profile after Tlast, so they are integrated as though measured.
      max(time_interp)
    } else {
      pk.calc.tlast(conc = conc_interp, time = time_interp, check = FALSE)
    }
  if (is.na(tlast_integrate)) {
    # Every concentration within the interval is zero.  choose_interval_method()
    # integrates zero in that case, but it still wants a number.
    tlast_integrate <- max(time_interp)
  }
  interval_method <-
    choose_interval_method_profile(
      conc = conc_interp,
      time = time_interp,
      tlast = tlast_integrate,
      method = method,
      auc.type = auc_type_calc,
      options = options,
      profile_conc = data$conc,
      profile_time = data$time,
      time_dose = if (dose_aware) time.dose else numeric()
    )
  if (is.finite(interval[2])) {
    interval_method[length(interval_method)] <- "zero"
  }
  if (lambda_z_used && length(extrap_times) > 0 && length(conc_interp) > 1L) {
    # Extrapolated segments after tlast follow exponential decay, so integrate
    # them logarithmically whenever choose_interval_method() allows a log step.
    extrap_method <-
      choose_interval_method(
        conc = conc_interp, time = time_interp, tlast = tlast_integrate,
        method = "lin-log", auc.type = auc_type_calc, options = options,
        tmax = -Inf
      )
    idx_extrap <- which(time_interp %in% extrap_times) - 1L
    idx_extrap <- idx_extrap[idx_extrap >= 1L]
    interval_method[idx_extrap] <- extrap_method[idx_extrap]
  }
  inner_post_bolus_times <-
    data$time[post_bolus & data$time > interval[1] & data$time < interval[2]]
  if (length(inner_post_bolus_times) > 0L) {
    # A post-bolus sample inside the interval belongs only to the new dose, so
    # the segment ending at it must not rise to that sample.
    idx_before_pb <- match(inner_post_bolus_times, time_interp) - 1L
    idx_before_pb <- idx_before_pb[!is.na(idx_before_pb) & idx_before_pb >= 1L]
    interval_method[idx_before_pb] <- "zero"
  }
  # An interval to infinity that starts after Tlast integrates no measured
  # concentration:  its tail starts from the concentration extrapolated to the
  # start, not from Clast at Tlast.
  clast_tail <- clast
  tlast_tail <- tlast
  if (is.infinite(interval[2]) && isTRUE(max(time_interp) > tlast)) {
    clast_tail <- conc_interp[length(conc_interp)]
    tlast_tail <- max(time_interp)
  }
  # Times are measured from the start of the interval, which weights the AUMC
  # by the time since the start (the AUC does not depend on it)
  ret <-
    auc_integrate(
      conc = conc_interp, time = time_interp - interval[1],
      clast = clast_tail, tlast = tlast_tail - interval[1],
      lambda.z = lambda.z,
      interval_method = interval_method,
      fun_linear = fun_linear,
      fun_log = fun_log,
      fun_inf = fun_inf
    )
  extrap_method <-
    if (lambda_z_used || lambda_z_used_start) {
      pknca_extrap_method_halflife
    } else if (!extrapolates) {
      "none"
    } else if (auc.type %in% "AUCinf") {
      "AUCall (half-life not estimable)"
    } else {
      auc.type
    }
  # Add method details as an attribute
  attr(ret, "method") <-
    c(
      paste0("AUC: ", method),
      paste0(
        "Interpolation: ",
        if (dose_aware) "dose-aware" else "not dose-aware (no dosing data)"
      ),
      paste0(pknca_extrap_method_prefix, extrap_method)
    )
  if (auc.type %in% "AUCinf" && !lambda_z_used && !lambda_z_used_start) {
    # The half-life did not enter the result, so an exclusion of the half-life
    # (or of clast.pred, which comes from it) does not apply to it (#270).
    attr(ret, "exclude") <- "DO NOT EXCLUDE"
  }

  ret
}

# How pk.calc.auxcint() names, in the method (PPANMETH) column, the way it
# handled the interval after Tlast.  pk.calc.auxciv.int() shares these constants
# when replacing the half-life entry with "none" for an IV bolus whose start
# concentration came from C0 rather than the half-life.
pknca_extrap_method_prefix <- "Extrapolation: "
pknca_extrap_method_halflife <- "half-life"

# `lambda.z` where pk.calc.aucint() uses it (to extrapolate after Tlast, or
# to estimate the concentration at the start), refused with an error that names
# it in `call` when it is not a number or NA
abort_invalid_aucint_lambdaz <- function(lambda.z, call) {
  abort_invalid(
    !(is.numeric(lambda.z) || all(is.na(lambda.z))) || length(lambda.z) == 0,
    "lambda.z", "Must be numeric (or NA)",
    class = "pknca_error_lambdaz_invalid", call = call
  )
  lambda.z
}

#' @describeIn pk.calc.auxcint Calculate AUC over an interval
#' @export
pk.calc.aucint <- function(conc, time, ..., options=list()) {
  pk.calc.auxcint(
    conc = conc, time = time, ...,
    options = options,
    fun_linear = aucintegrate_linear,
    fun_log = aucintegrate_log,
    fun_inf = aucintegrate_inf
  )
}

#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUClast
#' @export
pk.calc.aucint.last <- function(conc, time, start=NULL, end=NULL, time.dose,
                                route="extravascular", duration.dose=0,
                                ..., options=list()) {
  if (missing(time.dose))
    time.dose <- NULL
  pk.calc.aucint(conc=conc, time=time,
                 start=start, end=end,
                 options=options,
                 time.dose=time.dose,
                 route=route, duration.dose=duration.dose,
                 ...,
                 auc.type="AUClast")
}

pknca_concept(pk.calc.aucint.last) <- "auc"
#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUCall
#' @export
pk.calc.aucint.all <- function(conc, time, start=NULL, end=NULL, time.dose,
                               route="extravascular", duration.dose=0,
                               ..., options=list()) {
  if (missing(time.dose))
    time.dose <- NULL
  pk.calc.aucint(conc=conc, time=time,
                 start=start, end=end,
                 options=options,
                 time.dose=time.dose,
                 route=route, duration.dose=duration.dose,
                 ...,
                 auc.type="AUCall")
}

pknca_concept(pk.calc.aucint.all) <- "auc"
#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUCinf.obs
#' @export
pk.calc.aucint.inf.obs <- function(conc, time, start=NULL, end=NULL, time.dose, lambda.z, clast.obs,
                                   route="extravascular", duration.dose=0,
                                   ..., options=list()) {
  if (missing(time.dose))
    time.dose <- NULL
  pk.calc.aucint(conc=conc, time=time,
                 start=start, end=end,
                 time.dose=time.dose,
                 route=route, duration.dose=duration.dose,
                 lambda.z=lambda.z, clast=clast.obs, .clast_name = "clast.obs",
                 options=options, ...,
                 auc.type="AUCinf")
}

pknca_concept(pk.calc.aucint.inf.obs) <- "auc"
#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUCinf.pred
#' @export
pk.calc.aucint.inf.pred <- function(conc, time, start=NULL, end=NULL, time.dose, lambda.z, clast.pred,
                                    route="extravascular", duration.dose=0,
                                    ..., options=list()) {
  if (missing(time.dose)) {
    time.dose <- NULL
  }
  pk.calc.aucint(conc=conc, time=time,
                 start=start, end=end,
                 time.dose=time.dose,
                 route=route, duration.dose=duration.dose,
                 lambda.z=lambda.z, clast=clast.pred, .clast_name = "clast.pred",
                 options=options, ...,
                 auc.type="AUCinf")
}

pknca_concept(pk.calc.aucint.inf.pred) <- "auc"

add.interval.col("aucint.last", historical_names = "aucint.last.dose",
                 FUN="pk.calc.aucint.last",
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUCint (based on AUClast extrapolation)",
                 desc="AUC from T1 to T2 (zero extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 pptestcd_cdisc="AUCINT",
                 pptest_cdisc="AUC from T1 to T2",
                 formula="$AUC_{\\text{int,last}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries")

add.interval.col("aucint.all", historical_names = "aucint.all.dose",
                 FUN="pk.calc.aucint.all",
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUCint (based on AUCall extrapolation)",
                 desc="AUC from T1 to T2 (AUCall extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 pptestcd_cdisc="AUCINTA",
                 pptest_cdisc="AUCint (based on AUCall extrapolation)",
                 formula="$AUC_{\\text{int,all}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries")

add.interval.col("aucint.inf.obs", historical_names = "aucint.inf.obs.dose",
                 FUN="pk.calc.aucint.inf.obs",
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUCint (based on AUCinf,obs extrapolation)",
                 desc="AUC from T1 to T2 (AUCinf,obs extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 depends=c("lambda.z", "clast.obs"),
                 # CDISC PKPARMCD has one code for "AUC from T1 to T2"
                 # regardless of the extrapolation basis used past Tlast;
                 # PPANMETH (set dynamically in pk.calc.auxcint()) records
                 # which basis a given row used.
                 pptestcd_cdisc="AUCINT",
                 pptest_cdisc="AUC from T1 to T2",
                 formula="$AUC_{\\text{int,}\\infty\\text{,obs}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries",
                 tier = "common")

add.interval.col("aucint.inf.pred", historical_names = "aucint.inf.pred.dose",
                 FUN="pk.calc.aucint.inf.pred",
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUCint (based on AUCinf,pred extrapolation)",
                 desc="AUC from T1 to T2 (AUCinf,pred extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 depends=c("lambda.z", "clast.pred"),
                 pptestcd_cdisc="AUCINTIP",
                 pptest_cdisc="AUCint (AUCinf,pred extrapolation)",
                 formula="$AUC_{\\text{int,}\\infty\\text{,pred}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries")

#' @describeIn pk.calc.auxcint Calculate AUMC over an interval
#' @export
pk.calc.aumcint <- function(conc, time, ..., options=list()) {
  pk.calc.auxcint(
    conc = conc, time = time, ...,
    options = options,
    fun_linear = aumcintegrate_linear,
    fun_log = aumcintegrate_log,
    fun_inf = aumcintegrate_inf
  )
}

#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUMClast
#' @export
pk.calc.aumcint.last <- function(conc, time, start=NULL, end=NULL, time.dose,
                                 route="extravascular", duration.dose=0,
                                 ..., options=list()) {
  if (missing(time.dose))
    time.dose <- NULL
  pk.calc.aumcint(conc=conc, time=time,
                  start=start, end=end,
                  options=options,
                  time.dose=time.dose,
                  route=route, duration.dose=duration.dose,
                  ...,
                  auc.type="AUClast")
}

pknca_concept(pk.calc.aumcint.last) <- "aumc"

#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUMCall
#' @export
pk.calc.aumcint.all <- function(conc, time, start=NULL, end=NULL, time.dose,
                                route="extravascular", duration.dose=0,
                                ..., options=list()) {
  if (missing(time.dose))
    time.dose <- NULL
  pk.calc.aumcint(conc=conc, time=time,
                  start=start, end=end,
                  options=options,
                  time.dose=time.dose,
                  route=route, duration.dose=duration.dose,
                  ...,
                  auc.type="AUCall")
}

pknca_concept(pk.calc.aumcint.all) <- "aumc"

#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUMCinf.obs
#' @export
pk.calc.aumcint.inf.obs <- function(conc, time, start=NULL, end=NULL, time.dose, lambda.z, clast.obs,
                                    route="extravascular", duration.dose=0,
                                    ..., options=list()) {
  if (missing(time.dose))
    time.dose <- NULL
  pk.calc.aumcint(conc=conc, time=time,
                  start=start, end=end,
                  time.dose=time.dose,
                  route=route, duration.dose=duration.dose,
                  lambda.z=lambda.z, clast=clast.obs, .clast_name = "clast.obs",
                  options=options, ...,
                  auc.type="AUCinf")
}

pknca_concept(pk.calc.aumcint.inf.obs) <- "aumc"

#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUMCinf.pred
#' @export
pk.calc.aumcint.inf.pred <- function(conc, time, start=NULL, end=NULL, time.dose, lambda.z, clast.pred,
                                     route="extravascular", duration.dose=0,
                                     ..., options=list()) {
  if (missing(time.dose))
    time.dose <- NULL
  pk.calc.aumcint(conc=conc, time=time,
                  start=start, end=end,
                  time.dose=time.dose,
                  route=route, duration.dose=duration.dose,
                  lambda.z=lambda.z, clast=clast.pred, .clast_name = "clast.pred",
                  options=options, ...,
                  auc.type="AUCinf")
}

pknca_concept(pk.calc.aumcint.inf.pred) <- "aumc"


add.interval.col("aumcint.last", historical_names = "aumcint.last.dose",
                 FUN="pk.calc.aumcint.last",
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMCint (based on AUMClast extrapolation)",
                 desc="AUMC from T1 to T2 (zero extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 formula="$AUMC_{\\text{int,last}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries",
                 pptestcd_cdisc="AUMCINTL",
                 pptest_cdisc="AUMCint (AUMClast extrapolation)")

add.interval.col("aumcint.all", historical_names = "aumcint.all.dose",
                 FUN="pk.calc.aumcint.all",
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMCint (based on AUMCall extrapolation)",
                 desc="AUMC from T1 to T2 (AUMCall extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 formula="$AUMC_{\\text{int,all}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries",
                 pptestcd_cdisc="AUMCINTA",
                 pptest_cdisc="AUMCint (AUMCall extrapolation)")

add.interval.col("aumcint.inf.obs", historical_names = "aumcint.inf.obs.dose",
                 FUN="pk.calc.aumcint.inf.obs",
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMCint (based on AUMCinf,obs extrapolation)",
                 desc="AUMC from T1 to T2 (AUMCinf,obs extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 depends=c("lambda.z", "clast.obs"),
                 formula="$AUMC_{\\text{int,}\\infty\\text{,obs}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries",
                 pptestcd_cdisc="AUMCINTS",
                 pptest_cdisc="AUMCint (AUMCinf,obs extrapolation)")

add.interval.col("aumcint.inf.pred", historical_names = "aumcint.inf.pred.dose",
                 FUN="pk.calc.aumcint.inf.pred",
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMCint (based on AUMCinf,pred extrapolation)",
                 desc="AUMC from T1 to T2 (AUMCinf,pred extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 depends=c("lambda.z", "clast.pred"),
                 formula="$AUMC_{\\text{int,}\\infty\\text{,pred}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries",
                 pptestcd_cdisc="AUMCINTP",
                 pptest_cdisc="AUMCint (AUMCinf,pred extrapolation)")

PKNCA.set.summary(
  name= c(
    # AUC related
    "aucint.last", "aucint.all", "aucint.inf.obs", "aucint.inf.pred",

    # AUMC related
    "aumcint.last", "aumcint.all", "aumcint.inf.obs", "aumcint.inf.pred"
  ), 
  description="geometric mean and geometric coefficient of variation",
  point=business.geomean,
  spread=business.geocv
)
